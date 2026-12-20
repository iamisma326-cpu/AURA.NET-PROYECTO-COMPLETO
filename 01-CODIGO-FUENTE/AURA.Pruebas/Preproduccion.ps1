#requires -Version 7.4
param([string]$Playwright='playwright',[switch]$SoloVisual)
$ErrorActionPreference='Stop'
$instance='AuraValidacion8'
$server="(localdb)\$instance"
$dir=Join-Path $env:LOCALAPPDATA 'AURA\Validacion8'
$web=Join-Path $dir 'web'
$root=Join-Path $dir 'raiz'
New-Item -ItemType Directory -Force $dir,$web,$root | Out-Null
if([Net.NetworkInformation.IPGlobalProperties]::GetIPGlobalProperties().GetActiveTcpListeners().Port -contains 44364){throw 'Puerto ocupado'}
if((sqllocaldb info) -notcontains $instance){sqllocaldb create $instance}
sqllocaldb start $instance
if($LASTEXITCODE){throw 'No se pudo iniciar instancia de prueba'}
$id='QA_'+[guid]::NewGuid().ToString('N')
$path=Join-Path $dir $id
New-Item -ItemType Directory $path | Out-Null
$s=$path.Replace("'","''")
sqlcmd -S '(localdb)\MSSQLLocalDB' -d master -E -b -Q "BACKUP DATABASE BD_AURA TO DISK=N'$s\qa.bak' WITH COPY_ONLY,CHECKSUM"
if($LASTEXITCODE){throw 'Respaldo'}
sqlcmd -S $server -d master -E -b -Q "RESTORE DATABASE [$id] FROM DISK=N'$s\qa.bak' WITH MOVE 'BD_AURA' TO N'$s\qa.mdf', MOVE 'BD_AURA_log' TO N'$s\qa.ldf',CHECKSUM; DBCC CHECKDB([$id]) WITH NO_INFOMSGS"
if($LASTEXITCODE){throw 'Restauración'}
foreach($archivo in '010_Gestion.sql','011_Permisos.sql','012_Academia.sql'){
 sqlcmd -S $server -d $id -E -I -b -i "$PSScriptRoot\..\BaseDatos\$archivo"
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
 robocopy "$PSScriptRoot\..\Publicacion8" $web /E /IS /IT /NFL /NDL /NJH /NJS /NP | Out-Null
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
 $cuenta=Import-Clixml "$env:LOCALAPPDATA\AURA\Demo\admin.xml"
 $env:AURA_QA_DIR=$path
 $env:AURA_QA_LOGIN=$cuenta.GetNetworkCredential().Password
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
 }
} finally {
 $env:AURA_QA_LOGIN=$null
 if($proc -and !$proc.HasExited){$proc.Kill();$proc.WaitForExit()}
 if(Test-Path "$web\Web.config"){Copy-Item "$PSScriptRoot\..\Publicacion8\Web.config" "$web\Web.config" -Force}
 ComandoQA "IF SUSER_ID('$id') IS NOT NULL DROP LOGIN [$id]"
 $admin.Dispose()
}

