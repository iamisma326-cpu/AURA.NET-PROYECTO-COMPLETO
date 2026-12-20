SET XACT_ABORT ON;
SET QUOTED_IDENTIFIER ON;
IF DB_NAME()<>'BD_AURA' OR OBJECT_ID('dbo.PerfilesEstudiantes') IS NULL THROW 50200,'Se requiere BD_AURA etapa 1.3',1;
BEGIN TRAN;
IF OBJECT_ID('dbo.Asistencias') IS NULL
BEGIN
 ALTER TABLE dbo.Sesiones ADD EstadoRegistro varchar(12) NOT NULL DEFAULT 'Programada'
   CHECK(EstadoRegistro IN ('Programada','Manual','Cerrada','Historica')), CONSTRAINT UQ_SesionDia UNIQUE(Id,DiaId);
 ALTER TABLE dbo.DiasClase ADD CONSTRAINT UQ_DiaGrupo UNIQUE(Id,GrupoId);
 CREATE TABLE dbo.Asistencias(
   SesionId int NOT NULL, EstudianteId int NOT NULL, GrupoId int NOT NULL, DiaId int NOT NULL,
   Estado varchar(2) COLLATE Latin1_General_100_BIN2 NOT NULL,
   Observacion nvarchar(300) NULL, VersionFila rowversion,
   PRIMARY KEY(SesionId,EstudianteId),
   FOREIGN KEY(SesionId,DiaId) REFERENCES dbo.Sesiones(Id,DiaId),
   FOREIGN KEY(DiaId,GrupoId) REFERENCES dbo.DiasClase(Id,GrupoId),
   FOREIGN KEY(GrupoId,EstudianteId) REFERENCES dbo.Matriculas(GrupoId,EstudianteId),
   CHECK(Estado IN ('A','P','F','T','FJ') AND DATALENGTH(Estado)=LEN(Estado)),
   CHECK(Observacion IS NULL OR (Estado='T' AND LEN(Observacion)>0)));
 CREATE TABLE dbo.AuditoriaAsistencias(
   Id bigint IDENTITY PRIMARY KEY, SesionId int NOT NULL, EstudianteId int NOT NULL,
   CuentaId nvarchar(128) NOT NULL REFERENCES dbo.AspNetUsers(Id),
   DocenteId int NOT NULL REFERENCES dbo.Docentes(Id), FechaUtc datetime2 NOT NULL DEFAULT SYSUTCDATETIME(),
   EstadoAntes varchar(2), EstadoDespues varchar(2) NOT NULL,
   NotaAntes nvarchar(300), NotaDespues nvarchar(300),
   VersionAntes binary(8), VersionDespues binary(8) NOT NULL,
   FOREIGN KEY(SesionId,EstudianteId) REFERENCES dbo.Asistencias(SesionId,EstudianteId));
 CREATE INDEX IX_AuditoriaSesion ON dbo.AuditoriaAsistencias(SesionId,EstudianteId,Id);
END;
IF TYPE_ID('dbo.MarcasAula') IS NULL EXEC('CREATE TYPE dbo.MarcasAula AS TABLE(
 EstudianteId int PRIMARY KEY, Estado varchar(2) COLLATE Latin1_General_100_BIN2 NOT NULL,
 Nota nvarchar(300), Esperada binary(8))');
GO
CREATE OR ALTER PROCEDURE dbo.GuardarAsistencias
 @Cuenta nvarchar(128), @Unidad int, @Grupo int, @Semana int, @Dia int, @Sesion int,
 @Marcas dbo.MarcasAula READONLY
AS
BEGIN
 SET NOCOUNT ON;
 SET XACT_ABORT ON;
 BEGIN TRY
  BEGIN TRAN;
  DECLARE @Docente int, @Fecha date, @Modo varchar(12);
  SELECT @Docente=d.Id,@Fecha=dc.Fecha,@Modo=s.EstadoRegistro
  FROM dbo.Sesiones s WITH(UPDLOCK,HOLDLOCK)
  JOIN dbo.DiasClase dc WITH(HOLDLOCK) ON dc.Id=s.DiaId
  JOIN dbo.Grupos g WITH(HOLDLOCK) ON g.Id=dc.GrupoId
  JOIN dbo.AsignacionesDocentes a WITH(HOLDLOCK) ON a.DocenteId=g.DocenteId AND a.UnidadId=g.UnidadId
  JOIN dbo.Docentes d WITH(HOLDLOCK) ON d.Id=a.DocenteId
  JOIN dbo.Usuarios u WITH(HOLDLOCK) ON u.Id=d.UsuarioId
  JOIN dbo.AspNetUsers c WITH(HOLDLOCK) ON c.UsuarioId=u.Id
  JOIN dbo.AspNetUserRoles ur WITH(HOLDLOCK) ON ur.UserId=c.Id
  JOIN dbo.AspNetRoles r WITH(HOLDLOCK) ON r.Id=ur.RoleId
  WHERE c.Id=@Cuenta AND r.Name='Docente' AND c.Activo=1 AND u.Activo=1 AND d.Activo=1 AND a.Activa=1
    AND (c.LockoutEndDateUtc IS NULL OR c.LockoutEndDateUtc<=SYSUTCDATETIME())
    AND g.Id=@Grupo AND g.UnidadId=@Unidad AND dc.Semana=@Semana AND dc.Id=@Dia AND s.Id=@Sesion;
  IF @Docente IS NULL THROW 50201,'Sin acceso',1;
  IF @Modo NOT IN ('Programada','Manual') OR @Fecha<>CONVERT(date,SYSDATETIMEOFFSET() AT TIME ZONE 'SA Pacific Standard Time')
    THROW 50202,'Solo consulta',1;
  IF NOT EXISTS(SELECT 1 FROM @Marcas) OR EXISTS(SELECT 1 FROM @Marcas WHERE Estado NOT IN ('A','F','T')
    OR DATALENGTH(Estado)<>1 OR (Nota IS NOT NULL AND (Estado<>'T' OR LEN(Nota)=0)))
    THROW 50203,'Marca invalida',1;
  DECLARE @Activos TABLE(Id int PRIMARY KEY);
  INSERT @Activos SELECT m.EstudianteId FROM dbo.Matriculas m WITH(HOLDLOCK)
    LEFT JOIN dbo.Asistencias x WITH(UPDLOCK,HOLDLOCK) ON x.SesionId=@Sesion AND x.EstudianteId=m.EstudianteId
    WHERE m.GrupoId=@Grupo AND m.Activa=1 AND ISNULL(x.Estado,'')<>'FJ';
  IF EXISTS(SELECT Id FROM @Activos EXCEPT SELECT EstudianteId FROM @Marcas)
    OR EXISTS(SELECT EstudianteId FROM @Marcas EXCEPT SELECT Id FROM @Activos)
    THROW 50204,'Nomina incorrecta o incompleta',1;
  IF EXISTS(SELECT 1 FROM @Marcas m LEFT JOIN dbo.Asistencias x ON x.SesionId=@Sesion AND x.EstudianteId=m.EstudianteId
    WHERE (x.VersionFila IS NULL AND m.Esperada IS NOT NULL) OR
      (x.VersionFila IS NOT NULL AND (m.Esperada IS NULL OR x.VersionFila<>m.Esperada)
       AND NOT EXISTS(SELECT 1 FROM dbo.AuditoriaAsistencias h WHERE h.SesionId=@Sesion AND h.EstudianteId=m.EstudianteId
        AND h.CuentaId=@Cuenta AND h.VersionDespues=x.VersionFila AND (h.VersionAntes=m.Esperada OR (h.VersionAntes IS NULL AND m.Esperada IS NULL))
        AND x.Estado=m.Estado AND ISNULL(x.Observacion,'') COLLATE Latin1_General_100_BIN2=ISNULL(m.Nota,''))))
    THROW 50205,'Conflicto de version',1;
  DECLARE @Cambios TABLE(Id int, Antes varchar(2), Despues varchar(2), NotaAntes nvarchar(300), NotaDespues nvarchar(300), V1 binary(8), V2 binary(8));
  UPDATE x SET Estado=m.Estado,Observacion=m.Nota
    OUTPUT inserted.EstudianteId,deleted.Estado,inserted.Estado,deleted.Observacion,inserted.Observacion,deleted.VersionFila,inserted.VersionFila INTO @Cambios
    FROM dbo.Asistencias x JOIN @Marcas m ON x.EstudianteId=m.EstudianteId
    WHERE x.SesionId=@Sesion AND x.Estado<>'FJ' AND x.VersionFila=m.Esperada AND
     (x.Estado<>m.Estado OR ISNULL(x.Observacion,'') COLLATE Latin1_General_100_BIN2<>ISNULL(m.Nota,''));
  INSERT dbo.Asistencias(SesionId,EstudianteId,GrupoId,DiaId,Estado,Observacion)
    OUTPUT inserted.EstudianteId,NULL,inserted.Estado,NULL,inserted.Observacion,NULL,inserted.VersionFila INTO @Cambios
    SELECT @Sesion,m.EstudianteId,@Grupo,@Dia,m.Estado,m.Nota FROM @Marcas m
    WHERE NOT EXISTS(SELECT 1 FROM dbo.Asistencias WHERE SesionId=@Sesion AND EstudianteId=m.EstudianteId);
  INSERT dbo.AuditoriaAsistencias(SesionId,EstudianteId,CuentaId,DocenteId,EstadoAntes,EstadoDespues,NotaAntes,NotaDespues,VersionAntes,VersionDespues)
    SELECT @Sesion,Id,@Cuenta,@Docente,Antes,Despues,NotaAntes,NotaDespues,V1,V2 FROM @Cambios;
  IF EXISTS(SELECT 1 FROM @Cambios)
  BEGIN
    UPDATE dbo.Sesiones SET EstadoRegistro='Manual' WHERE Id=@Sesion;
    DECLARE @A int,@N int;
    SELECT @A=SUM(CASE WHEN Estado='A' THEN 1 ELSE 0 END),@N=COUNT(*) FROM @Marcas;
    UPDATE dbo.ResumenSesion SET Presentes=@A,Evaluados=@N WHERE SesionId=@Sesion;
    IF @@ROWCOUNT=0 INSERT dbo.ResumenSesion(SesionId,Presentes,Evaluados) VALUES(@Sesion,@A,@N);
  END;
  COMMIT;
 END TRY
 BEGIN CATCH
  IF XACT_STATE()<>0 ROLLBACK;
  THROW;
 END CATCH
END;
GO
IF USER_ID('AuraRegistro') IS NULL CREATE USER AuraRegistro WITHOUT LOGIN;
GRANT EXECUTE ON dbo.GuardarAsistencias TO AuraRegistro;
GRANT EXECUTE,REFERENCES ON TYPE::dbo.MarcasAula TO AuraRegistro;

-- Contexto separado para las lecturas LINQ. Sin hashes, auditoría ni permisos de escritura.
IF USER_ID('AuraLectura') IS NULL CREATE USER AuraLectura WITHOUT LOGIN;
GRANT SELECT (Id,Activo,UsuarioId) ON dbo.AspNetUsers TO AuraLectura;
GRANT SELECT (Id,Activo) ON dbo.Usuarios TO AuraLectura;
GRANT SELECT (Id,UsuarioId,Activo) ON dbo.Docentes TO AuraLectura;
GRANT SELECT (Id,Nombre) ON dbo.UnidadesDidacticas TO AuraLectura;
GRANT SELECT (DocenteId,UnidadId,Activa) ON dbo.AsignacionesDocentes TO AuraLectura;
GRANT SELECT (DocenteId,Nombre) ON dbo.PerfilesDocentes TO AuraLectura;
GRANT SELECT (Id,Nombre) ON dbo.Programas TO AuraLectura;
GRANT SELECT (Id,Inicio,Nombre) ON dbo.PeriodosAcademicos TO AuraLectura;
GRANT SELECT (Id,Nombre,PeriodoId,ProgramaId,DocenteId,UnidadId) ON dbo.Grupos TO AuraLectura;
GRANT SELECT (Id,Inicio,Fin) ON dbo.Horarios TO AuraLectura;
GRANT SELECT (Id,Fecha,GrupoId,Semana) ON dbo.DiasClase TO AuraLectura;
GRANT SELECT (Id,DiaId,HorarioId,Tema,EstadoRegistro) ON dbo.Sesiones TO AuraLectura;
GRANT SELECT (GrupoId,EstudianteId,Activa) ON dbo.Matriculas TO AuraLectura;
GRANT SELECT (SesionId,Presentes,Evaluados) ON dbo.ResumenSesion TO AuraLectura;
GRANT SELECT (EstudianteId,Nombres,Apellidos,DNI) ON dbo.PerfilesEstudiantes TO AuraLectura;
GRANT SELECT (SesionId,EstudianteId,Estado,Observacion,VersionFila) ON dbo.Asistencias TO AuraLectura;
COMMIT;

