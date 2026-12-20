[CmdletBinding(SupportsShouldProcess)]
param([Parameter(Mandatory)][string]$Destino,[Parameter(Mandatory)][string]$SqlFqdn,
 [Parameter(Mandatory)][string]$Base,[ValidateRange(1,65535)][int]$Puerto=1433)
. "$PSScriptRoot\Comun.ps1"
ExigirDestino $Base
if($SqlFqdn -notmatch '^[a-zA-Z0-9.-]+$' -or !$SqlFqdn.Contains('.')){throw 'Falta DNS completo de SQL'}
$dir=(Resolve-Path "$PSScriptRoot\..\02-APLICACION-WEB").Path
$destino=[IO.Path]::GetFullPath($Destino)
if(Test-Path -LiteralPath $destino){throw 'Use una carpeta nueva por versión'}
if($destino.StartsWith((Split-Path $dir),[StringComparison]::OrdinalIgnoreCase)){throw 'Instale fuera de la entrega privada'}
if(!$PSCmdlet.ShouldProcess($destino,'Preparar versión solo web y configuración integrada')){return}
& "$PSScriptRoot\VerificarEntrega.ps1"
$null=New-Item -ItemType Directory -Path $destino
Copy-Item -Path "$dir\*" -Destination $destino -Recurse
$cadena="Data Source=tcp:$SqlFqdn,$Puerto;Initial Catalog=$Base;Integrated Security=True;Encrypt=True;TrustServerCertificate=False;Persist Security Info=False"
$archivo="$destino.aura.json"
if(Test-Path $archivo){throw 'Existe el descriptor'}
@{Ruta=$destino;AURA_SQL=$cadena} | ConvertTo-Json | Set-Content -LiteralPath $archivo
Registrar "Sitio preparado en $destino. Descriptor externo $archivo"
