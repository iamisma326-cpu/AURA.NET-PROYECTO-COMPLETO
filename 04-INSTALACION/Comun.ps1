#requires -Version 7.4
$ErrorActionPreference='Stop'
function AbrirBase([string]$Servidor,[string]$Base){
 if(!$Servidor -or $Base -notmatch '\A(?:AURA_[A-Za-z0-9_]{2,60}|master)\z'){throw 'Use un catálogo AURA_ específico.'}
 $b=[Data.SqlClient.SqlConnectionStringBuilder]::new()
 $b['Data Source']=$Servidor
 $b['Initial Catalog']=$Base
 $b['Integrated Security']=$true
 $b['Encrypt']=!$Servidor.StartsWith('(localdb)\',[StringComparison]::OrdinalIgnoreCase)
 $b['TrustServerCertificate']=$false
 $b['Pooling']=$false
 $cn=[Data.SqlClient.SqlConnection]::new($b.ConnectionString)
 $cn.Open()
 if($cn.Database -ne $Base){$cn.Dispose();throw 'Catálogo incorrecto'}
 return $cn
}
function EjecutarSQL($cn,[string]$sql,[hashtable]$valores=@{}){
 $cmd=$cn.CreateCommand()
 try{
  $cmd.CommandTimeout=600
  $cmd.CommandText=$sql
  foreach($k in $valores.Keys){$null=$cmd.Parameters.AddWithValue("@$k",$valores[$k])}
  $cmd.ExecuteScalar()
 }finally{$cmd.Dispose()}
}
function ExigirDestino($Base){
 if($Base -notmatch '\AAURA_[a-zA-Z0-9_]{2,60}\z'){throw 'Catálogo de destino no admitido'}
}
function Registrar($mensaje){
 $dir=Join-Path $env:LOCALAPPDATA 'AURA\Instalacion'
 New-Item -ItemType Directory -Force $dir | Out-Null
 "$(Get-Date -Format o) $mensaje" | Tee-Object -FilePath "$dir\acciones.log" -Append
}
