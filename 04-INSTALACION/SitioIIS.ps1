[CmdletBinding(SupportsShouldProcess,ConfirmImpact='High')]
param([Parameter(Mandatory)][string]$Descriptor,[Parameter(Mandatory)][string]$Dominio,
 [Parameter(Mandatory)][string]$Huella,[switch]$Autorizar,[switch]$Actualizar,[switch]$Institucional)
. "$PSScriptRoot\Comun.ps1"
if($Dominio -notmatch '^[a-zA-Z0-9.-]+$' -or !$Dominio.Contains('.') -or $Huella -notmatch '^[0-9a-fA-F]{40}$'){throw 'DNS o huella inválidos'}
$d=Get-Content -LiteralPath $Descriptor -Raw | ConvertFrom-Json
$ruta=(Resolve-Path $d.Ruta).Path
if(!(Test-Path "$ruta\bin\AURA.Presentacion.dll") -or (Test-Path "$ruta\03-BASE-DE-DATOS")){throw 'Directorio incorrecto'}
$b=[Data.SqlClient.SqlConnectionStringBuilder]::new($d.AURA_SQL)
if(!$b.IntegratedSecurity -or !$b.Encrypt -or $b.TrustServerCertificate -or !$b.DataSource.StartsWith('tcp:')){throw 'SQL integrado cifrado requerido'}
ExigirDestino $b.InitialCatalog
Registrar "IIS AURA-Net en https://$Dominio/ con $ruta"
if(!$Autorizar){Registrar 'Simulación. Faltó Autorizar.';return}
if(!$PSCmdlet.ShouldProcess('AURA-Net','Configurar pool y sitio HTTPS de IIS')){return}
$cert=Get-Item "Cert:\LocalMachine\My\$Huella"
if(!$cert.HasPrivateKey -or $cert.NotAfter -le (Get-Date) -or $cert.NotBefore -gt (Get-Date)){throw 'Certificado no válido'}
if($cert.DnsNameList.Unicode -notcontains $Dominio){throw 'El certificado debe incluir el DNS exacto'}
Add-Type -Path "$env:windir\System32\inetsrv\Microsoft.Web.Administration.dll"
$sm=[Microsoft.Web.Administration.ServerManager]::new()
try{
 $nombre='AURA-Net'
 $sitio=$sm.Sites[$nombre]
 $pool=$sm.ApplicationPools[$nombre]
 $binding="*:443:$Dominio"
 if($sitio){
  if(!$Actualizar -or !$pool -or $sitio.Applications.Count -ne 1 -or $sitio.Applications['/'].ApplicationPoolName -ne $nombre -or
    $sitio.Bindings.Count -ne 1 -or $sitio.Bindings[0].Protocol -ne 'https' -or $sitio.Bindings[0].BindingInformation -ne $binding){throw 'Sitio existente no autorizado o incompatible'}
  $sitio.Applications['/'].VirtualDirectories['/'].PhysicalPath=$ruta
 }else{
  if($pool -or $Actualizar){throw 'No se reutiliza un pool ajeno'}
  $pool=$sm.ApplicationPools.Add($nombre)
  $sitio=$sm.Sites.Add($nombre,'https',$binding,$ruta)
  $sitio.Applications['/'].ApplicationPoolName=$nombre
  $sitio.ServerAutoStart=$false
 }
 $pool.ManagedRuntimeVersion='v4.0'
 $pool.ManagedPipelineMode='Integrated'
 $pool.ProcessModel.LoadUserProfile=$true
 $sitio.Bindings[0].CertificateHash=$cert.GetCertHash()
 $sitio.Bindings[0].CertificateStoreName='My'
 $sitio.Bindings[0].SslFlags=1
 $vars=$pool.GetCollection('environmentVariables')
 foreach($item in @{AURA_SQL=$b.ConnectionString;AURA_DATOS_REALES=([int]$Institucional.IsPresent).ToString()}.GetEnumerator()){
  $v=$vars | Where-Object {$_['name'] -eq $item.Key}
  if(!$v){$v=$vars.CreateElement('add');$v['name']=$item.Key;$vars.Add($v)}
  $v['value']=$item.Value
 }
 $sm.CommitChanges()
 Registrar 'Configuración aplicada. Compruebe identidad, ACL y HTTPS antes de iniciar o reciclar el sitio.'
}finally{$sm.Dispose()}
