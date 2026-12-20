#requires -Version 7.4
$ErrorActionPreference='Stop'
$server='(localdb)\MSSQLLocalDB'
$dir=Join-Path $env:LOCALAPPDATA 'AURA\Demo61'
New-Item -Type Directory -Path $dir -Force|Out-Null
$huella=sqlcmd -S $server -E -d BD_AURA -b -I -h -1 -W -i "$PSScriptRoot\Huella.sql"
if($LASTEXITCODE -or $huella.Count -ne 25){throw "No se pudo comprobar origen: $huella"}
$base=(Join-Path $dir ('origen_'+[guid]::NewGuid().ToString('N'))).Replace("'","''")
sqlcmd -S $server -E -d master -b -Q "IF DB_ID('BD_AURA_DEMO') IS NOT NULL THROW 50601,'La demo ya existe',1;
IF (SELECT COUNT(*) FROM BD_AURA.dbo.AspNetUsers)<>11 OR EXISTS(SELECT 1 FROM BD_AURA.dbo.AspNetUsers WHERE Email IS NULL OR Email NOT LIKE '%@aura.test') OR EXISTS(SELECT 1 FROM BD_AURA.dbo.Asistencias) THROW 50602,'Se requiere la plantilla ficticia original',1;
BACKUP DATABASE BD_AURA TO DISK=N'$base.bak' WITH COPY_ONLY,CHECKSUM;
RESTORE VERIFYONLY FROM DISK=N'$base.bak' WITH CHECKSUM;
RESTORE DATABASE BD_AURA_DEMO FROM DISK=N'$base.bak' WITH CHECKSUM,MOVE 'BD_AURA' TO N'$base.mdf',MOVE 'BD_AURA_log' TO N'$base.ldf';"
if($LASTEXITCODE){throw 'Fallo en respaldo o restauracion'}
sqlcmd -S $server -E -d BD_AURA_DEMO -b -Q "DBCC CHECKDB WITH NO_INFOMSGS,ALL_ERRORMSGS"
if($LASTEXITCODE){throw 'Error de integridad'}
$copia=sqlcmd -S $server -E -d BD_AURA_DEMO -b -I -h -1 -W -i "$PSScriptRoot\Huella.sql"
if($LASTEXITCODE -or (Compare-Object $huella $copia)){throw 'Las huellas de origen y copia difieren'}
$huella|Set-Content "$dir\origen.sha256"
Write-Host "Copia y 25 huellas verificadas: $base.bak"
