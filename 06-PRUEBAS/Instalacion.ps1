#requires -Version 7.4
$ErrorActionPreference='Stop'
$inst=Join-Path $PSScriptRoot '..\04-INSTALACION'
$dir=Join-Path $PSScriptRoot '..\03-BASE-DE-DATOS'
$server='(localdb)\AuraValidacion8'
$base='AURA_Limpia_'+[guid]::NewGuid().ToString('N').Substring(0,10)
if((sqllocaldb info) -notcontains 'AuraValidacion8'){sqllocaldb create AuraValidacion8}
sqllocaldb start AuraValidacion8
& "$inst\Requisitos.ps1" -Servidor $server -SinIIS
& "$inst\ValidarWeb.ps1"
foreach($modo in 'Nueva','Actualizar','Actualizar','Verificar'){
 & "$inst\Base.ps1" -Servidor $server -Base $base -Modo $modo
}
. "$inst\Comun.ps1"
$c=AbrirBase $server $base
try{
 if((EjecutarSQL $c 'SELECT COUNT(*) FROM dbo.AspNetUsers') -ne 0){throw 'Cuentas inesperadas'}
 'OK instalación vacía y doble actualización'
 & "$inst\PrimerAdministrador.ps1" -Servidor $server -Base $base -Correo inicial@aura.test -Clave (ConvertTo-SecureString ([guid]::NewGuid().ToString()) -AsPlainText -Force)
 if((EjecutarSQL $c "SELECT COUNT(*) FROM dbo.AspNetUserRoles x JOIN dbo.AspNetRoles r ON r.Id=x.RoleId WHERE r.Name='Administrador'") -ne 1){throw 'Falta rol inicial'}
 'OK administrador inicial'
 $rechazo=$false
 try{ & "$inst\PrimerAdministrador.ps1" -Servidor $server -Base $base -Correo segundo@aura.test -Clave (ConvertTo-SecureString ([guid]::NewGuid().ToString()) -AsPlainText -Force) }
 catch{if($_.Exception.GetBaseException().Number -ne 51720){throw};$rechazo=$true}
 if(!$rechazo){throw 'Se aceptó segunda alta'}
 'OK rechaza segunda alta'
 $loginQA='svc'+[guid]::NewGuid().ToString('N')
 $pass=[guid]::NewGuid().ToString('N')+'Nz!8'
 EjecutarSQL $c "CREATE LOGIN [$loginQA] WITH PASSWORD='$pass'"
 try{
  & "$inst\ServicioSQL.ps1" -Servidor $server -Base $base -Login $loginQA -Conceder
  & "$inst\ServicioSQL.ps1" -Servidor $server -Base $base -Login $loginQA
  'OK concesión y verificación del servicio restringido'
 }finally{
  EjecutarSQL $c "IF USER_ID('$loginQA') IS NOT NULL DROP USER [$loginQA]; DROP LOGIN [$loginQA]"
 }
}finally{$c.Dispose()}
$dest=Join-Path $env:LOCALAPPDATA "AURA\$base"
New-Item -ItemType Directory $dest | Out-Null
$demo='AURA_Demo_'+[guid]::NewGuid().ToString('N').Substring(0,10)
& "$inst\Restaurar.ps1" -Servidor $server -Base $demo -Bak (Resolve-Path "$dir\Demo012.bak").Path -Directorio $dest -Datos AURA_Demo_d654e249 -Log AURA_Demo_d654e249_log
& "$inst\Base.ps1" -Servidor $server -Base $demo -Modo Actualizar
sqlcmd -E -S $server -b -d $demo -W -i "$dir\Verificar.sql"
if($LASTEXITCODE){throw 'Verificación'}
'OK restauración independiente y esquema 013'

