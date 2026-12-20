#requires -Version 7.4
param([string]$Playwright='playwright',[switch]$SoloVisual,[switch]$Interactivo)
$ErrorActionPreference='Stop'
$instance='AuraValidacion8'
$server="(localdb)\$instance"
$dir=Join-Path $env:LOCALAPPDATA 'AURA\EntregaFinal'
$web=Join-Path $dir ([guid]::NewGuid().ToString("N"))
$root=Join-Path $dir 'raiz'
New-Item -ItemType Directory -Force $dir,$web,$root | Out-Null
if([Net.NetworkInformation.IPGlobalProperties]::GetIPGlobalProperties().GetActiveTcpListeners().Port -contains 44364){throw 'Puerto ocupado'}
if((sqllocaldb info) -notcontains $instance){sqllocaldb create $instance}
sqllocaldb start $instance
if($LASTEXITCODE){throw 'No se pudo iniciar instancia de prueba'}
$id='AURA_DemoQA_'+[guid]::NewGuid().ToString('N')
$path=Join-Path $dir $id
New-Item -ItemType Directory $path | Out-Null
$s=$path.Replace("'","''")
Copy-Item "$PSScriptRoot\..\03-BASE-DE-DATOS\Demo012.bak" "$path\qa.bak"
if($LASTEXITCODE){throw 'Respaldo'}
sqlcmd -S $server -d master -E -b -Q "RESTORE DATABASE [$id] FROM DISK=N'$s\qa.bak' WITH MOVE 'AURA_Demo_d654e249' TO N'$s\qa.mdf', MOVE 'AURA_Demo_d654e249_log' TO N'$s\qa.ldf',CHECKSUM; DBCC CHECKDB([$id]) WITH NO_INFOMSGS"
if($LASTEXITCODE){throw 'Restauración'}
foreach($archivo in '010_Gestion.sql','011_Permisos.sql','012_Academia.sql','013_Control.sql'){
 sqlcmd -S $server -d $id -E -I -b -i "$PSScriptRoot\..\03-BASE-DE-DATOS\$archivo"
 if($LASTEXITCODE){throw "Migración $archivo"}
}
$pass=[guid]::NewGuid().ToString('N')+'!Az9'
$admin=[System.Data.SqlClient.SqlConnection]::new("Data Source=$server;Initial Catalog=$id;Integrated Security=True")
$admin.Open()
function ComandoQA([string]$sql){
 $cmd=$admin.CreateCommand()
 $cmd.CommandText=$sql
 try{$cmd.ExecuteScalar()}finally{$cmd.Dispose()}
}
try {
 if($Interactivo){$segura=Read-Host "Defina la contraseña temporal de admin@aura.test (mínimo 16 caracteres)" -AsSecureString}
 else{$claveQA=[guid]::NewGuid().ToString();$segura=ConvertTo-SecureString $claveQA -AsPlainText -Force}
 & "$PSScriptRoot\..\04-INSTALACION\PrimerAdministrador.ps1" -Servidor $server -Base $id -Correo admin@aura.test -Clave $segura
 ComandoQA "CREATE LOGIN [$id] WITH PASSWORD='$pass'; CREATE USER [$id] FOR LOGIN [$id]; ALTER ROLE AuraWeb ADD MEMBER [$id]"
 $cs="Data Source=$server;Initial Catalog=$id;User ID=$id;Password=$pass;Pooling=false"
 $db=[System.Data.SqlClient.SqlConnection]::new($cs)
 $db.Open()
 $cmd=$db.CreateCommand()
 $cmd.CommandText="SELECT CONCAT(USER_NAME(),':',IS_SRVROLEMEMBER('sysadmin'),':',IS_MEMBER('db_owner'),':',IS_MEMBER('AuraWeb'))"
 $who=$cmd.ExecuteScalar()
 $db.Dispose()
 if($who -ne "${id}:0:0:1"){throw 'Identidad incorrecta'}
 Write-Host 'OK conexión inicial sin sysadmin ni db_owner, miembro AuraWeb'
 robocopy "$PSScriptRoot\..\02-APLICACION-WEB" $web /E /IS /IT /NFL /NDL /NJH /NJS /NP | Out-Null
 if($LASTEXITCODE -ge 8){throw 'Copia fallida'}
 [xml]$xml=Get-Content "$web\Web.config" -Raw
 $xml.configuration.appSettings.add | Where-Object key -eq 'AuraProduccion' | ForEach-Object {$_.value='0'}
 $n=$xml.CreateElement('add')
 $n.SetAttribute('name','Aura')
 $n.SetAttribute('connectionString',$cs)
 $n.SetAttribute('providerName','System.Data.SqlClient')
 $null=$xml.configuration.connectionStrings.AppendChild($n)
 $xml.Save("$web\Web.config")
 $iis="$env:ProgramFiles\IIS Express"
 [xml]$cfg=Get-Content "$iis\config\templates\PersonalWebServer\applicationhost.config" -Raw
 $site=$cfg.configuration.'system.applicationHost'.sites.site
 $app=$site.application.CloneNode($true)
 $site.application.virtualDirectory.physicalPath=$root
 $app.path='/aura'
 $app.virtualDirectory.physicalPath=$web
 $null=$site.AppendChild($app)
 $site.bindings.binding.protocol='https'
 $site.bindings.binding.bindingInformation=':44364:localhost'
 $archivo=Join-Path $dir 'applicationhost.config'
 $cfg.Save($archivo)
 $proc=Start-Process "$iis\iisexpress.exe" -ArgumentList "/config:""$archivo"" /site:WebSite1 /systray:false" -PassThru -WindowStyle Hidden
 Start-Sleep -Seconds 3
 if($proc.HasExited){throw 'IIS Express'}

 if($Interactivo){
   Write-Host "Demo aislada en https://localhost:44364/aura/cuenta/login · admin@aura.test"
   Read-Host "Pulse Intro para detener la demo"
   return
 }
 $env:AURA_QA_DIR=$path
 $env:AURA_QA_LOGIN=$claveQA
 $env:AURA_QA_PERSONA=[guid]::NewGuid().ToString()
 $env:AURA_REINICIO="0"
 $env:AURA_QA_PW=$Playwright
 $env:AURA_QA_SOLO=[int]$SoloVisual.IsPresent
 Write-Host "Evidencia $path"
 node --use-system-ca "$PSScriptRoot\Preproduccion.cjs"
 if($LASTEXITCODE){throw 'Navegador'}
 if(!$SoloVisual){
  $result=ComandoQA "SELECT CONCAT((SELECT COUNT(*) FROM Asistencias WHERE GrupoId=881201 AND Estado IN ('A','T','FJ')),':',(SELECT COUNT(*) FROM AuditoriaAsistencias WHERE SesionId BETWEEN 881201 AND 881203),':',(SELECT COUNT(*) FROM ReportesAcademicos WHERE GrupoId=881201),':',(SELECT COUNT(*) FROM AuditoriaGestion))"
  Write-Host "Marcas, auditoría de asistencia, reportes, gestión = $result"
  if($result -notmatch '^3:4:1:[1-9][0-9]+$'){throw 'Verificar auditoría'}
  & "$PSScriptRoot\ValidarExcel8.ps1" -Archivo "$path\reporte.xlsx"
  $proc.Kill();$proc.WaitForExit()
  $saved=$env:AURA_QA_PERSONA
  $env:AURA_QA_PERSONA=$null
  $env:AURA_QA_LOGIN=$null
  $proc=Start-Process "$iis\iisexpress.exe" -ArgumentList "/config:""$archivo"" /site:WebSite1 /systray:false" -PassThru -WindowStyle Hidden
  Start-Sleep -Seconds 3
  if($proc.HasExited){throw 'Reinicio fallido'}
  $env:AURA_QA_LOGIN=$claveQA
  $env:AURA_QA_PERSONA=$saved
  $env:AURA_REINICIO='1'
  node --use-system-ca "$PSScriptRoot\Preproduccion.cjs"
  if($LASTEXITCODE){throw 'Persistencia'}
 }
} finally {
 $env:AURA_QA_LOGIN=$null
 $env:AURA_QA_PERSONA=$null
 $env:AURA_REINICIO=$null
 if($proc -and !$proc.HasExited){$proc.Kill();$proc.WaitForExit()}
 if(Test-Path "$web\Web.config"){Copy-Item "$PSScriptRoot\..\02-APLICACION-WEB\Web.config" "$web\Web.config" -Force}
 ComandoQA "IF SUSER_ID('$id') IS NOT NULL DROP LOGIN [$id]"
 $admin.Dispose()
}






