#requires -Version 7.4
$ErrorActionPreference='Stop'
$server='(localdb)\MSSQLLocalDB'
$antes=Get-Content "$env:LOCALAPPDATA\AURA\Demo61\origen.sha256"
$despues=sqlcmd -S $server -E -d BD_AURA -I -b -W -h -1 -i "$PSScriptRoot\Huella.sql"
if($LASTEXITCODE -or $antes.Count -ne 25 -or (Compare-Object $antes $despues)){throw 'Revisar diferencias en BD_AURA respecto al respaldo'}
Write-Host 'OK BD_AURA conserva las huellas de las 25 tablas originales'
sqlcmd -S $server -E -d BD_AURA_DEMO -b -I -W -Q "SET NOCOUNT ON;
DBCC CHECKDB WITH NO_INFOMSGS,ALL_ERRORMSGS;
IF EXISTS(SELECT 1 FROM sys.foreign_keys WHERE is_disabled=1 OR is_not_trusted=1) THROW 50611,'Integridad',1;
IF EXISTS(SELECT 1 FROM dbo.DiasClase GROUP BY GrupoId,Semana HAVING COUNT(DISTINCT Fecha)>3) THROW 50612,'Calendario',1;
IF EXISTS(SELECT 1 FROM dbo.Sesiones GROUP BY DiaId,HorarioId HAVING COUNT(*)>1) THROW 50613,'Duplicado',1;
IF EXISTS(SELECT 1 FROM dbo.Asistencias WHERE Estado<>'T' AND Observacion IS NOT NULL) THROW 50614,'Nota',1;
IF NOT EXISTS(SELECT 1 FROM sys.extended_properties WHERE class=0 AND name='AURA61') THROW 50615,'Carga no realizada',1;
SELECT DB_NAME() Base, (SELECT COUNT(*) FROM Sesiones) Sesiones,(SELECT COUNT(*) FROM AuditoriaAsistencias) Auditoria,(SELECT COUNT(*) FROM ReportesAcademicos) Reportes;
SELECT Estado,COUNT(*) Marcas FROM Asistencias GROUP BY Estado;
SELECT Estado,COUNT(*) Solicitudes FROM JustificacionesFUT GROUP BY Estado;
SELECT GrupoId,EstudianteId,COUNT(*) Evaluadas,CAST(100.0*(SUM(IIF(Estado='F',1,0))+SUM(IIF(Estado='T',1,0))/3)/COUNT(*) AS decimal(6,2)) Porcentaje FROM Asistencias WHERE Estado<>'P' GROUP BY GrupoId,EstudianteId ORDER BY GrupoId,EstudianteId;"
if($LASTEXITCODE){throw 'Error en la demo'}
Write-Host 'OK integridad, maximo tres fechas, sesiones unicas y observaciones'
