SET XACT_ABORT ON;
SET QUOTED_IDENTIFIER ON;
IF DB_NAME()<>N'BD_AURA_DEMO' THROW 50603,'Solo BD_AURA_DEMO',1;
GO
CREATE OR ALTER PROCEDURE dbo.CargarHistoriaDemo61
AS
BEGIN
 SET NOCOUNT ON;
 SET XACT_ABORT ON;
 IF DB_NAME()<>N'BD_AURA_DEMO' OR IS_MEMBER('db_owner')<>1 THROW 50604,'Solo propietario de demo',1;
 BEGIN TRAN;
 IF EXISTS(SELECT 1 FROM sys.extended_properties WHERE class=0 AND name='AURA61')
 BEGIN COMMIT; PRINT 'Demo existente conservada'; RETURN; END;
 DECLARE @hoy date=CONVERT(date,SYSDATETIMEOFFSET() AT TIME ZONE 'SA Pacific Standard Time');
 IF @hoy<'20261215' OR EXISTS(SELECT 1 FROM dbo.Asistencias WITH(UPDLOCK,HOLDLOCK))
 OR (SELECT COUNT(*) FROM dbo.Sesiones)<>7 OR (SELECT COUNT(*) FROM dbo.Matriculas WHERE Activa=1)<>6
 OR (SELECT COUNT(*) FROM dbo.AspNetUsers WHERE Activo=1 AND Email LIKE '%@aura.test')<>11
 THROW 50605,'Plantilla o fecha incompatible',1;

 -- Completar semanas intermedias del periodo original. Dos laboratorios adicionales de programacion.
 INSERT dbo.DiasClase(Id,GrupoId,PeriodoId,InicioPeriodo,Fecha,Semana,Posicion)
 SELECT 61000+100*g.Id+w.n,g.Id,p.Id,p.Inicio,DATEADD(day,(w.n-1)*7+g.Id-1,p.Inicio),w.n,1
 FROM dbo.Grupos g JOIN dbo.PeriodosAcademicos p ON p.Id=g.PeriodoId
 CROSS JOIN (VALUES(2),(3),(4),(5),(6),(7),(8),(9),(10),(11),(12),(13),(14)) w(n)
 WHERE g.Id IN(1,2) AND p.Id=1 AND p.Inicio='20260907';
 INSERT dbo.Sesiones(Id,DiaId,HorarioId,Tema)
 SELECT Id,Id,CASE GrupoId WHEN 1 THEN 1 ELSE 3 END,
 CONCAT(CASE GrupoId WHEN 1 THEN N'Programación · ' ELSE N'Bases de datos · ' END,
 CHOOSE(Semana-1,N'Fundamentos',N'Diseño',N'Estructuras',N'Validación',N'Práctica guiada',N'Análisis de casos',
 N'Proyecto parcial',N'Depuración',N'Taller de integración',N'Optimización',N'Pruebas',N'Proyecto aplicado',N'Sustentación'))
 FROM dbo.DiasClase WHERE Id BETWEEN 61102 AND 61214;
 INSERT dbo.Sesiones(Id,DiaId,HorarioId,Tema) VALUES(61310,61110,2,N'Laboratorio de integración'),(61312,61112,2,N'Laboratorio de pruebas');

 UPDATE s SET EstadoRegistro='Historica'
 FROM dbo.Sesiones s JOIN dbo.DiasClase d ON d.Id=s.DiaId
 WHERE d.Fecha<'20261215' AND d.Fecha<@hoy;
 IF @@ROWCOUNT<>34 THROW 50606,'Se esperaban 34 sesiones historicas',1;

 INSERT dbo.Asistencias(SesionId,EstudianteId,GrupoId,DiaId,Estado,Observacion)
 SELECT s.Id,m.EstudianteId,m.GrupoId,d.Id,v.estado,CASE WHEN v.estado='T' THEN N'Demo · demora de transporte' END
 FROM dbo.Sesiones s JOIN dbo.DiasClase d ON d.Id=s.DiaId
 JOIN dbo.Matriculas m ON m.GrupoId=d.GrupoId AND m.Activa=1
 JOIN dbo.Grupos g ON g.Id=m.GrupoId
 JOIN dbo.AsignacionesDocentes ad ON ad.DocenteId=g.DocenteId AND ad.UnidadId=g.UnidadId AND ad.Activa=1
 CROSS APPLY(SELECT CASE
 WHEN m.EstudianteId=9101 AND s.Id IN(111,61103,61105) THEN 'T'
 WHEN m.EstudianteId=9102 AND s.Id IN(112,61102,61105,61107,61109) THEN 'F'
 WHEN m.EstudianteId=9104 AND s.Id BETWEEN 61102 AND 61108 THEN 'F'
 WHEN m.EstudianteId=9202 AND d.Semana IN(2,4,6) THEN 'T'
 WHEN m.EstudianteId=9203 AND d.Semana IN(1,3,5,7,9) THEN 'F'
 ELSE 'A' END) v(estado)
 WHERE d.Fecha<@hoy AND s.EstadoRegistro='Historica';
 IF @@ROWCOUNT<>102 THROW 50607,'Carga incompleta',1;

 INSERT dbo.AuditoriaAsistencias(SesionId,EstudianteId,CuentaId,DocenteId,EstadoDespues,NotaDespues,VersionDespues)
 SELECT a.SesionId,a.EstudianteId,c.Id,g.DocenteId,a.Estado,a.Observacion,a.VersionFila
 FROM dbo.Asistencias a JOIN dbo.Grupos g ON g.Id=a.GrupoId
 JOIN dbo.Docentes d ON d.Id=g.DocenteId AND d.Activo=1
 JOIN dbo.AspNetUsers c ON c.UsuarioId=d.UsuarioId AND c.Activo=1;
 IF @@ROWCOUNT<>102 THROW 50608,'Auditoria incompleta',1;
 DECLARE @rastro nvarchar(200)=CONCAT('Carga ficticia 61, auditoria inicial hasta ',SCOPE_IDENTITY(),', UTC ',CONVERT(varchar(30),SYSUTCDATETIME(),126));
 EXEC sys.sp_addextendedproperty @name='AURA61',@value=@rastro;

 -- Todas las transiciones FUT pasan por el procedimiento institucional.
 DECLARE @alumno nvarchar(128)=(SELECT Id FROM dbo.AspNetUsers WHERE Email='estudiante4@aura.test'),
 @admin nvarchar(128)=(SELECT Id FROM dbo.AspNetUsers WHERE Email='admin@aura.test'),
 @d1 nvarchar(128)=(SELECT Id FROM dbo.AspNetUsers WHERE Email='docente1@aura.test'),
 @d2 nvarchar(128)=(SELECT Id FROM dbo.AspNetUsers WHERE Email='docente2@aura.test'),
 @s int=61102,@clave uniqueidentifier,@version binary(8),@fut int,@motivo nvarchar(200);
 WHILE @s<=61105
 BEGIN
  SET @clave=NEWID();
  SELECT @version=VersionFila FROM dbo.Asistencias WHERE SesionId=@s AND EstudianteId=9104 AND Estado='F';
  SET @motivo=CONCAT(N'Ejemplo ficticio · actividad académica externa, semana ',@s-61100);
  EXEC sys.sp_set_session_context N'AuraCuenta',@alumno;
  EXEC dbo.TramitarFUT 'Enviar',@s,@motivo,NULL,@clave,@version;
  SELECT @fut=Id FROM dbo.JustificacionesFUT WHERE Clave=@clave;
  EXEC sys.sp_set_session_context N'AuraCuenta',@admin;
  IF @s=61103 EXEC dbo.TramitarFUT 'Rechazar',@fut,N'Demo · falta constancia',NULL,NULL,NULL;
  IF @s>=61104 EXEC dbo.TramitarFUT 'Aprobar',@fut,N'Demo · participación confirmada',NULL,NULL,NULL;
  IF @s=61105
  BEGIN
   EXEC sys.sp_set_session_context N'AuraCuenta',@d1;
   EXEC dbo.TramitarFUT 'Aplicar',@fut,NULL,NULL,NULL,NULL;
  END;
  SET @s+=1;
 END;
 EXEC sys.sp_set_session_context N'AuraCuenta',NULL;
 SET @clave=NEWID();
 EXEC dbo.MandarReporte @d1,1,5,@clave;
 SET @clave=NEWID();
 EXEC dbo.MandarReporte @d2,2,7,@clave;
 IF (SELECT COUNT(DISTINCT Estado) FROM dbo.JustificacionesFUT)<>4 OR
 (SELECT COUNT(*) FROM dbo.ReportesAcademicos)<>2 THROW 50609,'Bandejas incompletas',1;
 COMMIT;
END;
GO
EXEC dbo.CargarHistoriaDemo61;
