param([switch]$Alumno,[switch]$Fut)
$ErrorActionPreference='Stop'
$archivoSql=if ($Fut) { '009_Fut.sql' } elseif ($Alumno) { '008_Alumno.sql' } else { '007_Reportes.sql' }
$server='(localdb)\MSSQLLocalDB'
$dir=Join-Path $env:LOCALAPPDATA 'AURA\Respaldos'
New-Item -ItemType Directory -Force -Path $dir | Out-Null
$nombre='AuraVerificacion_'+[guid]::NewGuid().ToString('N')
$bak=Join-Path $dir ("BD_AURA_{0}.bak" -f (Get-Date -Format yyyyMMdd_HHmmss_fff))
$archivo=$bak.Replace("'","''")
$base=(Join-Path $dir $nombre).Replace("'","''")
sqlcmd -S $server -d master -E -b -Q "BACKUP DATABASE BD_AURA TO DISK=N'$archivo' WITH COPY_ONLY,CHECKSUM;
RESTORE VERIFYONLY FROM DISK=N'$archivo' WITH CHECKSUM;
RESTORE DATABASE [$nombre] FROM DISK=N'$archivo' WITH CHECKSUM, MOVE 'BD_AURA' TO N'$base.mdf', MOVE 'BD_AURA_log' TO N'$base.ldf';"
if ($LASTEXITCODE) { throw 'No se pudo recuperar el respaldo' }
try {
    sqlcmd -S $server -d $nombre -E -b -Q "DBCC CHECKDB WITH NO_INFOMSGS,ALL_ERRORMSGS;
    IF OBJECT_ID('dbo.Asistencias') IS NULL OR OBJECT_ID('dbo.Matriculas') IS NULL THROW 50400,'Esquema incompleto',1;
    SELECT COUNT(*) Tablas FROM sys.tables;
    SELECT (SELECT COUNT(*) FROM AspNetUsers) Cuentas,(SELECT COUNT(*) FROM Matriculas) Matriculas,(SELECT COUNT(*) FROM Sesiones) Sesiones"
    if ($LASTEXITCODE) { throw 'Fallo de integridad en la copia' }
    Write-Output "Restauracion y CHECKDB correctos: $bak"
} finally {
    sqlcmd -S $server -d master -E -b -Q "IF EXISTS(SELECT 1 FROM sys.master_files WHERE database_id=DB_ID('$nombre') AND physical_name=N'$base.mdf') DROP DATABASE [$nombre]"
    if ($LASTEXITCODE) { throw 'Revisar copia aislada' }
}
sqlcmd -S $server -d BD_AURA -E -b -I -f 65001 -i (Join-Path $PSScriptRoot $archivoSql)
if ($LASTEXITCODE) { throw 'Error en la migracion de $archivoSql' }


