-- MonsterASP.NET: ejecutar en la base db89526 (vacía) desde el panel, por ejemplo Database -> Run T-SQL.
-- Ya tiene @destino = db89526; no lo cambies salvo que el catálogo se llame distinto.
DECLARE @destino sysname=N'db89526';
SET XACT_ABORT ON;
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
IF DB_NAME()<>@destino OR DB_NAME() IN ('master','model','tempdb','msdb','BD_AURA') OR EXISTS(SELECT 1 FROM sys.tables) OR @@TRANCOUNT<>0
 THROW 51901,'Seleccione un catalogo de demostracion vacio, sin transaccion previa.',1;
BEGIN TRY
BEGIN TRAN;
DECLARE @cmd nvarchar(max);
-- 000_Inicial.sql
SET @cmd=N'CREATE TABLE dbo.Usuarios (
    Id int NOT NULL PRIMARY KEY,
    CuentaWindows nvarchar(256) NOT NULL UNIQUE,
    Activo bit NOT NULL
);
CREATE TABLE dbo.Docentes (
    Id int NOT NULL PRIMARY KEY,
    UsuarioId int NOT NULL UNIQUE REFERENCES dbo.Usuarios(Id),
    Activo bit NOT NULL
);
CREATE TABLE dbo.UnidadesDidacticas (
    Id int NOT NULL PRIMARY KEY,
    Nombre nvarchar(150) NOT NULL
);
CREATE TABLE dbo.AsignacionesDocentes (
    DocenteId int NOT NULL REFERENCES dbo.Docentes(Id),
    UnidadId int NOT NULL REFERENCES dbo.UnidadesDidacticas(Id),
    PRIMARY KEY (DocenteId, UnidadId)
);



INSERT dbo.Usuarios VALUES(1,N''AURA-FICTICIO\docente1'',1),(2,N''AURA-FICTICIO\docente2'',1);
INSERT dbo.Docentes VALUES(1,1,1),(2,2,1);
INSERT dbo.UnidadesDidacticas VALUES(101,N''Programación I''),(202,N''Gestión de bases de datos'');
INSERT dbo.AsignacionesDocentes VALUES(1,101),(2,202);'; EXEC sys.sp_executesql @cmd;

-- 001_Identity.sql
SET @cmd=N'SET QUOTED_IDENTIFIER ON;
SET XACT_ABORT ON;
IF DB_NAME() <> @catalogoDemo THROW 50001, ''Base incorrecta'', 1;
BEGIN TRANSACTION;
IF OBJECT_ID(''dbo.AspNetUsers'') IS NULL
BEGIN
 CREATE TABLE dbo.AspNetUsers (
  Id nvarchar(128) PRIMARY KEY, UserName nvarchar(256) NOT NULL UNIQUE,
  Email nvarchar(256) NOT NULL UNIQUE, EmailConfirmed bit NOT NULL,
  PasswordHash nvarchar(max), SecurityStamp nvarchar(max), PhoneNumber nvarchar(max),
  PhoneNumberConfirmed bit NOT NULL, TwoFactorEnabled bit NOT NULL,
  LockoutEndDateUtc datetime, LockoutEnabled bit NOT NULL, AccessFailedCount int NOT NULL,
  Activo bit NOT NULL, UsuarioId int NULL REFERENCES dbo.Usuarios(Id)
 );
 CREATE UNIQUE INDEX UX_Perfil ON dbo.AspNetUsers(UsuarioId) WHERE UsuarioId IS NOT NULL;
 CREATE TABLE dbo.AspNetRoles (Id nvarchar(128) PRIMARY KEY, Name nvarchar(256) NOT NULL UNIQUE);
 CREATE TABLE dbo.AspNetUserRoles (
  UserId nvarchar(128) REFERENCES dbo.AspNetUsers(Id) ON DELETE CASCADE,
  RoleId nvarchar(128) REFERENCES dbo.AspNetRoles(Id) ON DELETE CASCADE,
  PRIMARY KEY(UserId,RoleId));
 CREATE TABLE dbo.AspNetUserClaims (
  Id int IDENTITY PRIMARY KEY, UserId nvarchar(128) NOT NULL REFERENCES dbo.AspNetUsers(Id) ON DELETE CASCADE,
  ClaimType nvarchar(max), ClaimValue nvarchar(max));
 CREATE TABLE dbo.AspNetUserLogins (
  LoginProvider nvarchar(128), ProviderKey nvarchar(128),
  UserId nvarchar(128) REFERENCES dbo.AspNetUsers(Id) ON DELETE CASCADE,
  PRIMARY KEY(LoginProvider,ProviderKey,UserId));
 INSERT dbo.AspNetRoles VALUES (NEWID(),''Administrador''),(NEWID(),''Docente''),(NEWID(),''Estudiante'');
END;
IF (SELECT COUNT(*) FROM dbo.AspNetRoles WHERE Name IN (''Administrador'',''Docente'',''Estudiante'')) <> 3
 OR COL_LENGTH(''dbo.AspNetUsers'',''UsuarioId'') IS NULL
 OR OBJECT_ID(''dbo.AspNetUserRoles'') IS NULL OR OBJECT_ID(''dbo.AspNetUserClaims'') IS NULL
 OR OBJECT_ID(''dbo.AspNetUserLogins'') IS NULL THROW 50002, ''Esquema Identity incompleto'', 1;
COMMIT;
SELECT name FROM sys.tables ORDER BY name;

'; EXEC sys.sp_executesql @cmd,N'@catalogoDemo sysname',@catalogoDemo=@destino;

-- 002_Calendario.sql
SET @cmd=N'SET XACT_ABORT ON;
IF DB_NAME()<>@catalogoDemo OR OBJECT_ID(''dbo.AspNetUsers'') IS NULL THROW 50100,''Se requiere Identity en BD_AURA'',1;
BEGIN TRAN;
IF OBJECT_ID(''dbo.PeriodosAcademicos'') IS NULL
BEGIN
 CREATE TABLE dbo.PerfilesDocentes(DocenteId int PRIMARY KEY REFERENCES dbo.Docentes(Id), Nombre nvarchar(120) NOT NULL);
 CREATE TABLE dbo.Programas(Id int PRIMARY KEY, Nombre nvarchar(150) NOT NULL UNIQUE);
 CREATE TABLE dbo.PeriodosAcademicos(Id int PRIMARY KEY, Nombre nvarchar(40) NOT NULL UNIQUE, Inicio date NOT NULL, UNIQUE(Id,Inicio));
 CREATE TABLE dbo.Grupos(
   Id int PRIMARY KEY, Nombre nvarchar(40) NOT NULL, ProgramaId int NOT NULL REFERENCES dbo.Programas(Id),
   PeriodoId int NOT NULL REFERENCES dbo.PeriodosAcademicos(Id), DocenteId int NOT NULL, UnidadId int NOT NULL,
   FOREIGN KEY(DocenteId,UnidadId) REFERENCES dbo.AsignacionesDocentes(DocenteId,UnidadId),
   UNIQUE(DocenteId,UnidadId,PeriodoId), UNIQUE(Id,PeriodoId));
 CREATE TABLE dbo.Horarios(Id int PRIMARY KEY, Inicio time(0) NOT NULL UNIQUE, Fin time(0) NOT NULL, CHECK(Inicio<Fin));
 -- Cada grupo representa un curso de un docente en un periodo.
 CREATE TABLE dbo.DiasClase(
   Id int PRIMARY KEY, GrupoId int NOT NULL, PeriodoId int NOT NULL, InicioPeriodo date NOT NULL,
   Fecha date NOT NULL, Semana int NOT NULL CHECK(Semana BETWEEN 1 AND 15),
   Posicion int NOT NULL CHECK(Posicion BETWEEN 1 AND 3),
   FOREIGN KEY(GrupoId,PeriodoId) REFERENCES dbo.Grupos(Id,PeriodoId),
   FOREIGN KEY(PeriodoId,InicioPeriodo) REFERENCES dbo.PeriodosAcademicos(Id,Inicio),
   CHECK(DATEDIFF(day,InicioPeriodo,Fecha) BETWEEN (Semana-1)*7 AND Semana*7-1),
   UNIQUE(GrupoId,Fecha), UNIQUE(GrupoId,Semana,Posicion));
 CREATE TABLE dbo.Sesiones(
   Id int PRIMARY KEY, DiaId int NOT NULL REFERENCES dbo.DiasClase(Id),
   HorarioId int NOT NULL REFERENCES dbo.Horarios(Id), Tema nvarchar(160) NOT NULL,
   UNIQUE(DiaId,HorarioId));
 CREATE TABLE dbo.Matriculas(GrupoId int REFERENCES dbo.Grupos(Id), EstudianteId int REFERENCES dbo.Usuarios(Id), PRIMARY KEY(GrupoId,EstudianteId));
 -- Solo totales observados, sin registro individual de asistencia.
 CREATE TABLE dbo.ResumenSesion(SesionId int PRIMARY KEY REFERENCES dbo.Sesiones(Id),
   Presentes int NOT NULL, Evaluados int NOT NULL, CHECK(Evaluados>0 AND Presentes BETWEEN 0 AND Evaluados));
END;
IF (SELECT COUNT(*) FROM sys.tables WHERE schema_id=SCHEMA_ID(''dbo'') AND name IN
 (''PerfilesDocentes'',''Programas'',''PeriodosAcademicos'',''Grupos'',''Horarios'',''DiasClase'',''Sesiones'',''Matriculas'',''ResumenSesion''))<>9
 THROW 50101,''Esquema incompleto'',1;
COMMIT;
'; EXEC sys.sp_executesql @cmd,N'@catalogoDemo sysname',@catalogoDemo=@destino;

-- 003_Demo.sql
SET @cmd=N'SET XACT_ABORT ON;
IF DB_NAME()<>@catalogoDemo THROW 50102,''Base incorrecta'',1;
BEGIN TRAN;
IF NOT EXISTS(SELECT 1 FROM dbo.AsignacionesDocentes WHERE DocenteId=1 AND UnidadId=101)
 OR NOT EXISTS(SELECT 1 FROM dbo.AsignacionesDocentes WHERE DocenteId=2 AND UnidadId=202)
 THROW 50103,''Se requieren las dos asignaciones ficticias'',1;
IF NOT EXISTS(SELECT 1 FROM dbo.Programas WHERE Id=1)
 INSERT dbo.Programas VALUES(1,N''Desarrollo de Sistemas de Información'');
IF NOT EXISTS(SELECT 1 FROM dbo.PeriodosAcademicos WHERE Id=1)
 INSERT dbo.PeriodosAcademicos VALUES(1,''2026-II'',''20260907'');
INSERT dbo.PerfilesDocentes SELECT * FROM (VALUES(1,N''Lucía Ramos''),(2,N''Mateo Vega'')) v(id,nombre)
 WHERE NOT EXISTS(SELECT 1 FROM dbo.PerfilesDocentes WHERE DocenteId=v.id);
INSERT dbo.Grupos SELECT * FROM (VALUES(1,''I-A'',1,1,1,101),(2,''III-B'',1,1,2,202)) v(id,n,p,t,d,u)
 WHERE NOT EXISTS(SELECT 1 FROM dbo.Grupos WHERE Id=v.id);
INSERT dbo.Horarios SELECT * FROM (VALUES(1,''08:00'',''09:30''),(2,''10:00'',''11:30''),(3,''14:00'',''15:30'')) v(id,i,f)
 WHERE NOT EXISTS(SELECT 1 FROM dbo.Horarios WHERE Id=v.id);
INSERT dbo.DiasClase SELECT id,g,1,''20260907'',f,s,p FROM (VALUES
 (11,1,''20260907'',1,1),(12,1,''20260909'',1,2),(13,1,''20260911'',1,3),(14,1,''20261214'',15,1),
 (21,2,''20260908'',1,1),(22,2,''20261215'',15,1)) v(id,g,f,s,p)
 WHERE NOT EXISTS(SELECT 1 FROM dbo.DiasClase WHERE Id=v.id);
INSERT dbo.Sesiones(Id,DiaId,HorarioId,Tema) SELECT * FROM (VALUES
 (111,11,1,N''Algoritmos y secuencias''),(112,11,2,N''Laboratorio de algoritmos''),
 (113,12,1,N''Variables y tipos''),(114,13,1,N''Operadores''),(115,14,2,N''Proyecto final''),
 (211,21,3,N''Modelo relacional''),(212,22,3,N''Consultas SQL'')) v(id,d,h,t)
 WHERE NOT EXISTS(SELECT 1 FROM dbo.Sesiones WHERE Id=v.id);
COMMIT;
SELECT COUNT(*) AS Sesiones FROM dbo.Sesiones;

'; EXEC sys.sp_executesql @cmd,N'@catalogoDemo sysname',@catalogoDemo=@destino;

-- 004_Matriculas.sql
SET @cmd=N'SET XACT_ABORT ON;
SET QUOTED_IDENTIFIER ON;
IF DB_NAME()<>@catalogoDemo OR OBJECT_ID(''dbo.Matriculas'') IS NULL THROW 50104,''Se requiere calendario AURA'',1;
BEGIN TRAN;
IF OBJECT_ID(''dbo.PerfilesEstudiantes'') IS NULL
BEGIN
    CREATE TABLE dbo.PerfilesEstudiantes (
        EstudianteId int PRIMARY KEY REFERENCES dbo.Usuarios(Id),
        Nombres nvarchar(100) NOT NULL CHECK(LEN(LTRIM(Nombres))>0),
        Apellidos nvarchar(120) NOT NULL CHECK(LEN(LTRIM(Apellidos))>0),
        DNI varchar(8) NULL,
        RegistradoUtc datetime2(0) NOT NULL DEFAULT SYSUTCDATETIME(),
        CONSTRAINT CK_Perfil_DNI CHECK(DNI IS NULL OR
            (DATALENGTH(DNI)=8 AND DNI COLLATE Latin1_General_100_BIN2 NOT LIKE ''%[^0-9]%''))
    );
    CREATE UNIQUE INDEX UX_Perfil_DNI ON dbo.PerfilesEstudiantes(DNI) WHERE DNI IS NOT NULL;
END;
IF COL_LENGTH(''dbo.AsignacionesDocentes'',''Activa'') IS NULL
    ALTER TABLE dbo.AsignacionesDocentes ADD Activa bit NOT NULL DEFAULT 1 WITH VALUES;
IF COL_LENGTH(''dbo.Matriculas'',''Activa'') IS NULL
    ALTER TABLE dbo.Matriculas ADD Activa bit NOT NULL DEFAULT 1 WITH VALUES;
IF COL_LENGTH(''dbo.Matriculas'',''RegistradoUtc'') IS NULL
    ALTER TABLE dbo.Matriculas ADD RegistradoUtc datetime2(0) NOT NULL DEFAULT SYSUTCDATETIME() WITH VALUES;
IF OBJECT_ID(''dbo.FK_Matriculas_Perfil'') IS NULL
    ALTER TABLE dbo.Matriculas WITH CHECK ADD CONSTRAINT FK_Matriculas_Perfil
        FOREIGN KEY(EstudianteId) REFERENCES dbo.PerfilesEstudiantes(EstudianteId);
COMMIT;
'; EXEC sys.sp_executesql @cmd,N'@catalogoDemo sysname',@catalogoDemo=@destino;

-- 005_DemoMatriculas.sql
SET @cmd=N'SET XACT_ABORT ON;
SET QUOTED_IDENTIFIER ON;
IF DB_NAME()<>@catalogoDemo THROW 50105,''Base incorrecta'',1;
BEGIN TRAN;
IF NOT EXISTS(SELECT 1 FROM dbo.Grupos WHERE Id=1 AND DocenteId=1 AND UnidadId=101 AND Nombre=''I-A'')
 OR NOT EXISTS(SELECT 1 FROM dbo.Grupos WHERE Id=2 AND DocenteId=2 AND UnidadId=202 AND Nombre=''III-B'')
 THROW 50106,''Se requieren los grupos de prueba de la etapa 1.2'',1;
DECLARE @demo TABLE(id int PRIMARY KEY, nombres nvarchar(100), apellidos nvarchar(120), dni varchar(8), grupo int, activa bit);
INSERT @demo VALUES
(9101,N''Alma'',N''Campos Rojas'',''00123456'',1,1),
(9102,N''Bruno'',N''Vega Silva'',NULL,1,1),
(9103,N''Celia'',N''Ortiz Prado'',''00003103'',1,0),
(9104,N''Diego'',N''Salas Luna'',''00003104'',1,1),
(9201,N''Elena'',N''Torres Vidal'',''00234567'',2,1),
(9202,N''Fabio'',N''Paz Flores'',NULL,2,1),
(9203,N''Gloria'',N''León Soto'',''00003203'',2,1),
(9204,N''Hugo'',N''Ríos Cruz'',''00003204'',2,0);
IF EXISTS(SELECT 1 FROM @demo d JOIN dbo.Usuarios u ON u.Id=d.id
          WHERE u.CuentaWindows<>CONCAT(''AURA-FICTICIO\alumno'',d.id))
 THROW 50107,''Identificador de usuario ya ocupado'',1;
-- La FK original requiere Usuarios. Ninguna fila habilita acceso ni crea cuentas Identity.
INSERT dbo.Usuarios(Id,CuentaWindows,Activo)
 SELECT id,CONCAT(''AURA-FICTICIO\alumno'',id),0 FROM @demo d
 WHERE NOT EXISTS(SELECT 1 FROM dbo.Usuarios WHERE Id=d.id);
INSERT dbo.PerfilesEstudiantes(EstudianteId,Nombres,Apellidos,DNI)
 SELECT id,nombres,apellidos,dni FROM @demo d
 WHERE NOT EXISTS(SELECT 1 FROM dbo.PerfilesEstudiantes WHERE EstudianteId=d.id);
IF EXISTS(SELECT id,nombres,apellidos,dni FROM @demo EXCEPT SELECT EstudianteId,Nombres,Apellidos,DNI FROM dbo.PerfilesEstudiantes)
 THROW 50108,''Conflicto con perfiles existentes'',1;
INSERT dbo.Matriculas(GrupoId,EstudianteId,Activa)
 SELECT grupo,id,activa FROM @demo d
 WHERE NOT EXISTS(SELECT 1 FROM dbo.Matriculas WHERE GrupoId=d.grupo AND EstudianteId=d.id);
COMMIT;
SELECT GrupoId,Activa,COUNT(*) AS Cantidad FROM dbo.Matriculas GROUP BY GrupoId,Activa;

'; EXEC sys.sp_executesql @cmd,N'@catalogoDemo sysname',@catalogoDemo=@destino;

-- 006_Asistencias.sql
SET @cmd=N'SET XACT_ABORT ON;
SET QUOTED_IDENTIFIER ON;
IF DB_NAME()<>@catalogoDemo OR OBJECT_ID(''dbo.PerfilesEstudiantes'') IS NULL THROW 50200,''Se requiere BD_AURA etapa 1.3'',1;

IF OBJECT_ID(''dbo.Asistencias'') IS NULL
BEGIN
 ALTER TABLE dbo.Sesiones ADD EstadoRegistro varchar(12) NOT NULL DEFAULT ''Programada''
   CHECK(EstadoRegistro IN (''Programada'',''Manual'',''Cerrada'',''Historica'')), CONSTRAINT UQ_SesionDia UNIQUE(Id,DiaId);
 ALTER TABLE dbo.DiasClase ADD CONSTRAINT UQ_DiaGrupo UNIQUE(Id,GrupoId);
 CREATE TABLE dbo.Asistencias(
   SesionId int NOT NULL, EstudianteId int NOT NULL, GrupoId int NOT NULL, DiaId int NOT NULL,
   Estado varchar(2) COLLATE Latin1_General_100_BIN2 NOT NULL,
   Observacion nvarchar(300) NULL, VersionFila rowversion,
   PRIMARY KEY(SesionId,EstudianteId),
   FOREIGN KEY(SesionId,DiaId) REFERENCES dbo.Sesiones(Id,DiaId),
   FOREIGN KEY(DiaId,GrupoId) REFERENCES dbo.DiasClase(Id,GrupoId),
   FOREIGN KEY(GrupoId,EstudianteId) REFERENCES dbo.Matriculas(GrupoId,EstudianteId),
   CHECK(Estado IN (''A'',''P'',''F'',''T'',''FJ'') AND DATALENGTH(Estado)=LEN(Estado)),
   CHECK(Observacion IS NULL OR (Estado=''T'' AND LEN(Observacion)>0)));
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
IF TYPE_ID(''dbo.MarcasAula'') IS NULL EXEC(''CREATE TYPE dbo.MarcasAula AS TABLE(
 EstudianteId int PRIMARY KEY, Estado varchar(2) COLLATE Latin1_General_100_BIN2 NOT NULL,
 Nota nvarchar(300), Esperada binary(8))'');
'; EXEC sys.sp_executesql @cmd,N'@catalogoDemo sysname',@catalogoDemo=@destino;
SET @cmd=N'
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
  WHERE c.Id=@Cuenta AND r.Name=''Docente'' AND c.Activo=1 AND u.Activo=1 AND d.Activo=1 AND a.Activa=1
    AND (c.LockoutEndDateUtc IS NULL OR c.LockoutEndDateUtc<=SYSUTCDATETIME())
    AND g.Id=@Grupo AND g.UnidadId=@Unidad AND dc.Semana=@Semana AND dc.Id=@Dia AND s.Id=@Sesion;
  IF @Docente IS NULL THROW 50201,''Sin acceso'',1;
  IF @Modo NOT IN (''Programada'',''Manual'') OR @Fecha<>CONVERT(date,SYSDATETIMEOFFSET() AT TIME ZONE ''SA Pacific Standard Time'')
    THROW 50202,''Solo consulta'',1;
  IF NOT EXISTS(SELECT 1 FROM @Marcas) OR EXISTS(SELECT 1 FROM @Marcas WHERE Estado NOT IN (''A'',''F'',''T'')
    OR DATALENGTH(Estado)<>1 OR (Nota IS NOT NULL AND (Estado<>''T'' OR LEN(Nota)=0)))
    THROW 50203,''Marca invalida'',1;
  DECLARE @Activos TABLE(Id int PRIMARY KEY);
  INSERT @Activos SELECT m.EstudianteId FROM dbo.Matriculas m WITH(HOLDLOCK)
    LEFT JOIN dbo.Asistencias x WITH(UPDLOCK,HOLDLOCK) ON x.SesionId=@Sesion AND x.EstudianteId=m.EstudianteId
    WHERE m.GrupoId=@Grupo AND m.Activa=1 AND ISNULL(x.Estado,'''')<>''FJ'';
  IF EXISTS(SELECT Id FROM @Activos EXCEPT SELECT EstudianteId FROM @Marcas)
    OR EXISTS(SELECT EstudianteId FROM @Marcas EXCEPT SELECT Id FROM @Activos)
    THROW 50204,''Nomina incorrecta o incompleta'',1;
  IF EXISTS(SELECT 1 FROM @Marcas m LEFT JOIN dbo.Asistencias x ON x.SesionId=@Sesion AND x.EstudianteId=m.EstudianteId
    WHERE (x.VersionFila IS NULL AND m.Esperada IS NOT NULL) OR
      (x.VersionFila IS NOT NULL AND (m.Esperada IS NULL OR x.VersionFila<>m.Esperada)
       AND NOT EXISTS(SELECT 1 FROM dbo.AuditoriaAsistencias h WHERE h.SesionId=@Sesion AND h.EstudianteId=m.EstudianteId
        AND h.CuentaId=@Cuenta AND h.VersionDespues=x.VersionFila AND (h.VersionAntes=m.Esperada OR (h.VersionAntes IS NULL AND m.Esperada IS NULL))
        AND x.Estado=m.Estado AND ISNULL(x.Observacion,'''') COLLATE Latin1_General_100_BIN2=ISNULL(m.Nota,''''))))
    THROW 50205,''Conflicto de version'',1;
  DECLARE @Cambios TABLE(Id int, Antes varchar(2), Despues varchar(2), NotaAntes nvarchar(300), NotaDespues nvarchar(300), V1 binary(8), V2 binary(8));
  UPDATE x SET Estado=m.Estado,Observacion=m.Nota
    OUTPUT inserted.EstudianteId,deleted.Estado,inserted.Estado,deleted.Observacion,inserted.Observacion,deleted.VersionFila,inserted.VersionFila INTO @Cambios
    FROM dbo.Asistencias x JOIN @Marcas m ON x.EstudianteId=m.EstudianteId
    WHERE x.SesionId=@Sesion AND x.Estado<>''FJ'' AND x.VersionFila=m.Esperada AND
     (x.Estado<>m.Estado OR ISNULL(x.Observacion,'''') COLLATE Latin1_General_100_BIN2<>ISNULL(m.Nota,''''));
  INSERT dbo.Asistencias(SesionId,EstudianteId,GrupoId,DiaId,Estado,Observacion)
    OUTPUT inserted.EstudianteId,NULL,inserted.Estado,NULL,inserted.Observacion,NULL,inserted.VersionFila INTO @Cambios
    SELECT @Sesion,m.EstudianteId,@Grupo,@Dia,m.Estado,m.Nota FROM @Marcas m
    WHERE NOT EXISTS(SELECT 1 FROM dbo.Asistencias WHERE SesionId=@Sesion AND EstudianteId=m.EstudianteId);
  INSERT dbo.AuditoriaAsistencias(SesionId,EstudianteId,CuentaId,DocenteId,EstadoAntes,EstadoDespues,NotaAntes,NotaDespues,VersionAntes,VersionDespues)
    SELECT @Sesion,Id,@Cuenta,@Docente,Antes,Despues,NotaAntes,NotaDespues,V1,V2 FROM @Cambios;
  IF EXISTS(SELECT 1 FROM @Cambios)
  BEGIN
    UPDATE dbo.Sesiones SET EstadoRegistro=''Manual'' WHERE Id=@Sesion;
    DECLARE @A int,@N int;
    SELECT @A=SUM(CASE WHEN Estado=''A'' THEN 1 ELSE 0 END),@N=COUNT(*) FROM @Marcas;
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
'; EXEC sys.sp_executesql @cmd;
SET @cmd=N'
IF USER_ID(''AuraRegistro'') IS NULL CREATE USER AuraRegistro WITHOUT LOGIN;
GRANT EXECUTE ON dbo.GuardarAsistencias TO AuraRegistro;
GRANT EXECUTE,REFERENCES ON TYPE::dbo.MarcasAula TO AuraRegistro;

-- Contexto separado para las lecturas LINQ. Sin hashes, auditoría ni permisos de escritura.
IF USER_ID(''AuraLectura'') IS NULL CREATE USER AuraLectura WITHOUT LOGIN;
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


'; EXEC sys.sp_executesql @cmd;

-- 007_Reportes.sql
SET @cmd=N'SET XACT_ABORT ON;
IF DB_NAME()<>@catalogoDemo OR OBJECT_ID(''dbo.Asistencias'') IS NULL THROW 50400,''Se requiere BD_AURA etapa 3'',1;

IF OBJECT_ID(''dbo.ReportesAcademicos'') IS NULL
BEGIN
 CREATE TABLE dbo.ReportesAcademicos(
   Id int IDENTITY PRIMARY KEY, Solicitud uniqueidentifier NOT NULL UNIQUE,
   CuentaId nvarchar(128) NOT NULL REFERENCES dbo.AspNetUsers(Id),
   DocenteId int NOT NULL REFERENCES dbo.Docentes(Id), GrupoId int NOT NULL REFERENCES dbo.Grupos(Id),
   UnidadId int NOT NULL REFERENCES dbo.UnidadesDidacticas(Id),
   Semana int NOT NULL CHECK(Semana BETWEEN 1 AND 15),
   Destino varchar(20) NOT NULL DEFAULT ''Administrador'' CHECK(Destino=''Administrador''),
   FechaUtc datetime2(3) NOT NULL DEFAULT SYSUTCDATETIME(),
   Docente nvarchar(256) NOT NULL, Unidad nvarchar(150) NOT NULL, Grupo nvarchar(40) NOT NULL,
   Periodo nvarchar(40) NOT NULL, Captura nvarchar(max) NOT NULL CHECK(ISJSON(Captura)=1),
   Huella binary(32) NOT NULL UNIQUE,
   CHECK(Huella=HASHBYTES(''SHA2_256'',Captura)));
 CREATE INDEX IX_Bandeja ON dbo.ReportesAcademicos(FechaUtc DESC,Id DESC);
END;
'; EXEC sys.sp_executesql @cmd,N'@catalogoDemo sysname',@catalogoDemo=@destino;
SET @cmd=N'
CREATE OR ALTER PROCEDURE dbo.MandarReporte
 @Cuenta nvarchar(128), @Grupo int, @Semana int, @Solicitud uniqueidentifier
AS
BEGIN
 SET NOCOUNT ON;
 SET XACT_ABORT ON;
 BEGIN TRY
  BEGIN TRAN;
  DECLARE @d int,@u int,@nombre nvarchar(256),@unidad nvarchar(150),@g nvarchar(40),@periodo nvarchar(40),
          @id int,@json nvarchar(max),@hash binary(32),@sesiones int;
  SELECT @d=d.Id,@u=g.UnidadId,@nombre=COALESCE(p.Nombre,N''Docente''),@unidad=ud.Nombre,@g=g.Nombre,@periodo=t.Nombre
  FROM dbo.Grupos g WITH(UPDLOCK,HOLDLOCK)
  JOIN dbo.AsignacionesDocentes a WITH(HOLDLOCK) ON g.DocenteId=a.DocenteId AND g.UnidadId=a.UnidadId
  JOIN dbo.Docentes d WITH(HOLDLOCK) ON d.Id=a.DocenteId
  JOIN dbo.Usuarios u WITH(HOLDLOCK) ON u.Id=d.UsuarioId
  JOIN dbo.AspNetUsers c WITH(HOLDLOCK) ON c.UsuarioId=u.Id
  JOIN dbo.AspNetUserRoles ur WITH(HOLDLOCK) ON ur.UserId=c.Id
  JOIN dbo.AspNetRoles r WITH(HOLDLOCK) ON r.Id=ur.RoleId
  JOIN dbo.UnidadesDidacticas ud WITH(HOLDLOCK) ON ud.Id=g.UnidadId
  JOIN dbo.PeriodosAcademicos t WITH(HOLDLOCK) ON t.Id=g.PeriodoId
  LEFT JOIN dbo.PerfilesDocentes p WITH(HOLDLOCK) ON p.DocenteId=d.Id
  WHERE g.Id=@Grupo AND c.Id=@Cuenta AND c.Activo=1 AND u.Activo=1 AND d.Activo=1 AND a.Activa=1
    AND r.Name=''Docente'' AND (c.LockoutEndDateUtc IS NULL OR c.LockoutEndDateUtc<=SYSUTCDATETIME());
  IF @d IS NULL OR @Semana NOT BETWEEN 1 AND 15 OR @Semana IS NULL OR @Solicitud IS NULL THROW 50401,''Solicitud no autorizada'',1;
  SELECT @id=Id FROM dbo.ReportesAcademicos WITH(UPDLOCK,HOLDLOCK) WHERE Solicitud=@Solicitud;
  IF @id IS NOT NULL AND NOT EXISTS(SELECT 1 FROM dbo.ReportesAcademicos WHERE Id=@id AND CuentaId=@Cuenta AND GrupoId=@Grupo AND Semana=@Semana)
    THROW 50402,''Solicitud incompatible'',1;
  IF @id IS NULL
  BEGIN
    DECLARE @clases TABLE(Id int PRIMARY KEY);
    INSERT @clases SELECT s.Id FROM dbo.DiasClase dc WITH(HOLDLOCK) JOIN dbo.Sesiones s WITH(HOLDLOCK) ON s.DiaId=dc.Id
      WHERE dc.GrupoId=@Grupo AND dc.Semana=@Semana;
    SET @sesiones=@@ROWCOUNT;
    DECLARE @alumnos TABLE(Id int PRIMARY KEY,Nombre nvarchar(230),A int,F int,T int,FJ int,P int);
    INSERT @alumnos
    SELECT m.EstudianteId,pe.Apellidos+N'', ''+pe.Nombres,
      COUNT(CASE WHEN x.Estado=''A'' THEN 1 END),COUNT(CASE WHEN x.Estado=''F'' THEN 1 END),
      COUNT(CASE WHEN x.Estado=''T'' THEN 1 END),COUNT(CASE WHEN x.Estado=''FJ'' THEN 1 END),COUNT(CASE WHEN x.Estado=''P'' THEN 1 END)
    FROM dbo.Matriculas m WITH(HOLDLOCK)
    JOIN dbo.PerfilesEstudiantes pe WITH(HOLDLOCK) ON pe.EstudianteId=m.EstudianteId
    LEFT JOIN (SELECT aa.EstudianteId,aa.Estado FROM dbo.Asistencias aa WITH(HOLDLOCK) JOIN @clases cl ON cl.Id=aa.SesionId) x ON x.EstudianteId=m.EstudianteId
    WHERE m.GrupoId=@Grupo AND m.Activa=1 GROUP BY m.EstudianteId,pe.Apellidos,pe.Nombres;
    SELECT @json=(SELECT 1 AS Formato,@Cuenta Cuenta,@d DocenteId,@nombre Docente,@Grupo GrupoId,@g Grupo,@periodo Periodo,
        @u UnidadId,@unidad Unidad,@Semana Semana,''Administrador'' Destino,@sesiones Sesiones,
        COUNT(*) Estudiantes,COALESCE(SUM(A),0) A,COALESCE(SUM(F),0) F,COALESCE(SUM(T),0) T,
        COALESCE(SUM(FJ),0) FJ,COALESCE(SUM(P),0) P,COALESCE(SUM(@sesiones-A-F-T-FJ-P),0) SinRegistrar,
        JSON_QUERY((SELECT Id,Nombre,A,F,T,FJ,P FROM @alumnos WHERE A+F+T+FJ>0
          AND 100*(F+T/3)>=25*(A+F+T+FJ) ORDER BY Id FOR JSON PATH)) AS Riesgos
        FROM @alumnos FOR JSON PATH,WITHOUT_ARRAY_WRAPPER);
    SET @hash=HASHBYTES(''SHA2_256'',@json);
    SELECT @id=Id FROM dbo.ReportesAcademicos WITH(UPDLOCK,HOLDLOCK) WHERE Huella=@hash;
    IF @id IS NULL
    BEGIN
      INSERT dbo.ReportesAcademicos(Solicitud,CuentaId,DocenteId,GrupoId,UnidadId,Semana,Docente,Unidad,Grupo,Periodo,Captura,Huella)
        VALUES(@Solicitud,@Cuenta,@d,@Grupo,@u,@Semana,@nombre,@unidad,@g,@periodo,@json,@hash);
      SET @id=CONVERT(int,SCOPE_IDENTITY());
    END;
  END;
  COMMIT;
  SELECT @id;
 END TRY
 BEGIN CATCH
  IF XACT_STATE()<>0 ROLLBACK;
  THROW;
 END CATCH
END;
'; EXEC sys.sp_executesql @cmd;
SET @cmd=N'
IF USER_ID(''AuraEnvio'') IS NULL CREATE USER AuraEnvio WITHOUT LOGIN;
IF USER_ID(''AuraBandeja'') IS NULL CREATE USER AuraBandeja WITHOUT LOGIN;
GRANT EXECUTE ON dbo.MandarReporte TO AuraEnvio;
GRANT SELECT (Id,Docente,Grupo,Unidad,Periodo,Semana,FechaUtc,Captura,Huella,Destino) ON dbo.ReportesAcademicos TO AuraBandeja;

'; EXEC sys.sp_executesql @cmd;

-- 008_Alumno.sql
SET @cmd=N'SET XACT_ABORT ON;
IF DB_NAME()<>@catalogoDemo OR OBJECT_ID(''dbo.ReportesAcademicos'') IS NULL THROW 50420,''Se requiere BD_AURA 4.1'',1;
'; EXEC sys.sp_executesql @cmd,N'@catalogoDemo sysname',@catalogoDemo=@destino;
SET @cmd=N'
-- La clave de sesión se fija desde la identidad autenticada antes de reducir permisos.
CREATE OR ALTER VIEW dbo.AlumnoTitular AS
 SELECT p.EstudianteId,p.Nombres,p.Apellidos
 FROM dbo.AspNetUsers c
 JOIN dbo.AspNetUserRoles ur ON ur.UserId=c.Id
 JOIN dbo.AspNetRoles r ON r.Id=ur.RoleId AND r.Name=''Estudiante''
 JOIN dbo.Usuarios u ON u.Id=c.UsuarioId AND u.Activo=1
 JOIN dbo.PerfilesEstudiantes p ON p.EstudianteId=u.Id
 WHERE c.Id=CONVERT(nvarchar(128),SESSION_CONTEXT(N''AuraCuenta''))
   AND c.Activo=1 AND (c.LockoutEndDateUtc IS NULL OR c.LockoutEndDateUtc<=SYSUTCDATETIME());
'; EXEC sys.sp_executesql @cmd;
SET @cmd=N'
CREATE OR ALTER VIEW dbo.AlumnoCursos AS
 SELECT p.EstudianteId,g.Id GrupoId,g.Nombre Grupo,pr.Nombre Programa,t.Nombre Periodo,t.Inicio,
        ud.Nombre Unidad,ud.Id UnidadId,COALESCE(pd.Nombre,N''Docente asignado'') Docente
 FROM dbo.AlumnoTitular p
 JOIN dbo.Matriculas m ON m.EstudianteId=p.EstudianteId AND m.Activa=1
 JOIN dbo.Grupos g ON g.Id=m.GrupoId
 JOIN dbo.Programas pr ON pr.Id=g.ProgramaId
 JOIN dbo.PeriodosAcademicos t ON t.Id=g.PeriodoId
 JOIN dbo.UnidadesDidacticas ud ON ud.Id=g.UnidadId
 JOIN dbo.AsignacionesDocentes ad ON ad.DocenteId=g.DocenteId AND ad.UnidadId=g.UnidadId AND ad.Activa=1
 JOIN dbo.Docentes d ON d.Id=g.DocenteId AND d.Activo=1
 JOIN dbo.Usuarios u ON u.Id=d.UsuarioId AND u.Activo=1
 LEFT JOIN dbo.PerfilesDocentes pd ON pd.DocenteId=d.Id;
'; EXEC sys.sp_executesql @cmd;
SET @cmd=N'
CREATE OR ALTER VIEW dbo.AlumnoSesiones AS
 SELECT c.GrupoId,s.Id SesionId,d.Semana,d.Fecha,h.Inicio,h.Fin,s.Tema,a.Estado
 FROM dbo.AlumnoCursos c
 JOIN dbo.DiasClase d ON d.GrupoId=c.GrupoId
 JOIN dbo.Sesiones s ON s.DiaId=d.Id
 JOIN dbo.Horarios h ON h.Id=s.HorarioId
 LEFT JOIN dbo.Asistencias a ON a.SesionId=s.Id AND a.GrupoId=c.GrupoId AND a.EstudianteId=c.EstudianteId;
'; EXEC sys.sp_executesql @cmd;
SET @cmd=N'
IF USER_ID(''AuraAlumno'') IS NULL CREATE USER AuraAlumno WITHOUT LOGIN;
GRANT SELECT (Nombres,Apellidos) ON dbo.AlumnoTitular TO AuraAlumno;
GRANT SELECT (GrupoId,Grupo,Programa,Periodo,Inicio,Unidad,UnidadId,Docente) ON dbo.AlumnoCursos TO AuraAlumno;
GRANT SELECT ON dbo.AlumnoSesiones TO AuraAlumno;

'; EXEC sys.sp_executesql @cmd;

-- 009_Fut.sql
SET @cmd=N'SET XACT_ABORT ON;
IF DB_NAME()<>@catalogoDemo OR OBJECT_ID(''dbo.AlumnoSesiones'') IS NULL THROW 50500,''Se requiere 4.2'',1;

IF OBJECT_ID(''dbo.JustificacionesFUT'') IS NULL
BEGIN
 CREATE TABLE dbo.JustificacionesFUT(
 Id int IDENTITY PRIMARY KEY, SesionId int NOT NULL, EstudianteId int NOT NULL,
 FOREIGN KEY(SesionId,EstudianteId) REFERENCES dbo.Asistencias(SesionId,EstudianteId),
 Clave uniqueidentifier NOT NULL UNIQUE, Solicitante nvarchar(128) NOT NULL REFERENCES dbo.AspNetUsers(Id),
 FechaUtc datetime2 NOT NULL DEFAULT SYSUTCDATETIME(),
 Motivo nvarchar(1000) NOT NULL CHECK(LEN(Motivo)>0),
 Marca binary(8) NOT NULL, Estado varchar(12) NOT NULL DEFAULT ''Pendiente'',
 Administrador nvarchar(128) REFERENCES dbo.AspNetUsers(Id), Respuesta nvarchar(1000), DecisionUtc datetime2,
 Aplicacion bigint REFERENCES dbo.AuditoriaAsistencias(Id), VersionFila rowversion,
 CHECK((Estado=''Pendiente'' AND Administrador IS NULL AND DecisionUtc IS NULL AND Respuesta IS NULL)
 OR (Estado IN (''Aprobada'',''Rechazada'',''Aplicada'') AND Administrador IS NOT NULL AND DecisionUtc IS NOT NULL AND Respuesta IS NOT NULL AND LEN(Respuesta)>0)),
 CHECK((Estado=''Aplicada'' AND Aplicacion IS NOT NULL) OR (Estado<>''Aplicada'' AND Aplicacion IS NULL)));
 CREATE UNIQUE INDEX UX_FutActual ON dbo.JustificacionesFUT(SesionId,EstudianteId,Marca) WHERE Estado<>''Rechazada'';
 CREATE UNIQUE INDEX UX_Aplicacion ON dbo.JustificacionesFUT(Aplicacion) WHERE Aplicacion IS NOT NULL;
 CREATE TABLE dbo.AdjuntosFUT(
 FutId int PRIMARY KEY REFERENCES dbo.JustificacionesFUT(Id),
 Nombre uniqueidentifier NOT NULL UNIQUE DEFAULT NEWID(),
 Tipo varchar(10) NOT NULL DEFAULT ''image/png'' CHECK(Tipo=''image/png''),
 Datos varbinary(max) NOT NULL CHECK(DATALENGTH(Datos) BETWEEN 24 AND 2097152 AND SUBSTRING(Datos,1,8)=0x89504E470D0A1A0A),
 Bytes AS DATALENGTH(Datos), Huella AS HASHBYTES(''SHA2_256'',Datos));
 CREATE TABLE dbo.NotificacionesDocentes(
 FutId int PRIMARY KEY REFERENCES dbo.JustificacionesFUT(Id),
 DocenteId int NOT NULL REFERENCES dbo.Docentes(Id),
 CreadaUtc datetime2 NOT NULL DEFAULT SYSUTCDATETIME(), AtendidaUtc datetime2,
 CHECK(AtendidaUtc IS NULL OR AtendidaUtc>=CreadaUtc));
 CREATE INDEX IX_Alertas ON dbo.NotificacionesDocentes(DocenteId,AtendidaUtc);
END;
'; EXEC sys.sp_executesql @cmd,N'@catalogoDemo sysname',@catalogoDemo=@destino;
SET @cmd=N'
CREATE OR ALTER VIEW dbo.ActorFUT AS
 SELECT c.Id Cuenta,c.UsuarioId,r.Name Rol FROM dbo.AspNetUsers c
 JOIN dbo.AspNetUserRoles cr ON c.Id=cr.UserId JOIN dbo.AspNetRoles r ON r.Id=cr.RoleId
 LEFT JOIN dbo.Usuarios u ON u.Id=c.UsuarioId
 WHERE c.Id=CONVERT(nvarchar(128),SESSION_CONTEXT(N''AuraCuenta'')) AND c.Activo=1
 AND (c.UsuarioId IS NULL OR u.Activo=1) AND (c.LockoutEndDateUtc IS NULL OR c.LockoutEndDateUtc<=SYSUTCDATETIME());
'; EXEC sys.sp_executesql @cmd;
SET @cmd=N'
CREATE OR ALTER VIEW dbo.BandejaFUT AS
 SELECT f.Id,f.SesionId,f.FechaUtc,f.Estado,a.Estado Actual,f.Marca,a.VersionFila Vigente,
 p.Nombres+'' ''+p.Apellidos Estudiante,g.Nombre Grupo,g.Id GrupoId,g.UnidadId,ud.Nombre Unidad,
 dc.Fecha,dc.Semana,dc.Id DiaId,h.Inicio,h.Fin,x.Rol,
 CASE WHEN x.Rol<>''Docente'' THEN f.Motivo END Motivo,
 CASE WHEN x.Rol<>''Docente'' THEN f.Respuesta END Respuesta,
 CASE WHEN x.Rol<>''Docente'' THEN b.Nombre END Archivo
 FROM dbo.JustificacionesFUT f
 JOIN dbo.Asistencias a ON a.SesionId=f.SesionId AND a.EstudianteId=f.EstudianteId
 JOIN dbo.PerfilesEstudiantes p ON p.EstudianteId=f.EstudianteId
 JOIN dbo.Matriculas m ON m.EstudianteId=p.EstudianteId AND m.GrupoId=a.GrupoId
 JOIN dbo.Sesiones s ON s.Id=a.SesionId JOIN dbo.Horarios h ON s.HorarioId=h.Id
 JOIN dbo.DiasClase dc ON dc.Id=s.DiaId JOIN dbo.Grupos g ON g.Id=a.GrupoId
 JOIN dbo.UnidadesDidacticas ud ON ud.Id=g.UnidadId
 JOIN dbo.Docentes d ON d.Id=g.DocenteId
 JOIN dbo.AsignacionesDocentes ad ON ad.DocenteId=d.Id AND ad.UnidadId=g.UnidadId
 LEFT JOIN dbo.NotificacionesDocentes n ON n.FutId=f.Id
 LEFT JOIN dbo.AdjuntosFUT b ON b.FutId=f.Id
 CROSS JOIN dbo.ActorFUT x
 WHERE x.Rol=''Administrador'' OR (m.Activa=1 AND (
 (x.Rol=''Estudiante'' AND x.UsuarioId=p.EstudianteId AND x.Cuenta=f.Solicitante)
 OR (x.Rol=''Docente'' AND d.UsuarioId=x.UsuarioId AND d.Activo=1 AND ad.Activa=1 AND n.DocenteId=d.Id)));
'; EXEC sys.sp_executesql @cmd;
SET @cmd=N'
CREATE OR ALTER VIEW dbo.DocumentosFUT AS
 SELECT b.Nombre,b.Datos FROM dbo.AdjuntosFUT b JOIN dbo.BandejaFUT v ON v.Archivo=b.Nombre;
'; EXEC sys.sp_executesql @cmd;
SET @cmd=N'
CREATE OR ALTER VIEW dbo.FaltasFUT AS
 SELECT c.Unidad,s.SesionId,s.Fecha,s.Inicio,s.Fin,a.VersionFila Marca
 FROM dbo.AlumnoCursos c JOIN dbo.AlumnoSesiones s ON c.GrupoId=s.GrupoId
 JOIN dbo.Asistencias a ON a.SesionId=s.SesionId AND a.EstudianteId=c.EstudianteId
 WHERE a.Estado=''F'' AND NOT EXISTS(SELECT 1 FROM dbo.JustificacionesFUT f
 WHERE f.SesionId=a.SesionId AND f.EstudianteId=a.EstudianteId AND f.Marca=a.VersionFila AND f.Estado<>''Rechazada'');
'; EXEC sys.sp_executesql @cmd;
SET @cmd=N'
CREATE OR ALTER PROCEDURE dbo.TramitarFUT
 @Accion varchar(12),@Id int,@Texto nvarchar(1000),@Datos varbinary(max),@Clave uniqueidentifier,@Marca binary(8)
AS
BEGIN
 SET NOCOUNT ON;
 SET XACT_ABORT ON;
 SET TRANSACTION ISOLATION LEVEL SERIALIZABLE;
 BEGIN TRAN;
 DECLARE @cuenta nvarchar(128),@usuario int,@docente int,@estado varchar(12),@sesion int,@alumno int,@antes binary(8);
 SELECT @cuenta=Cuenta,@usuario=UsuarioId FROM dbo.ActorFUT WHERE Rol=CASE @Accion
 WHEN ''Enviar'' THEN ''Estudiante'' WHEN ''Aprobar'' THEN ''Administrador'' WHEN ''Rechazar'' THEN ''Administrador'' WHEN ''Aplicar'' THEN ''Docente'' END;
 IF @cuenta IS NULL THROW 50501,''Sin permiso'',1;
 IF @Accion=''Enviar''
 BEGIN
  IF EXISTS(SELECT 1 FROM dbo.JustificacionesFUT WITH(UPDLOCK) WHERE Clave=@Clave AND Solicitante=@cuenta AND SesionId=@Id)
  BEGIN COMMIT; RETURN; END;
  IF NOT EXISTS(SELECT 1 FROM dbo.FaltasFUT WITH(UPDLOCK) WHERE SesionId=@Id AND Marca=@Marca)
   THROW 50502,''Falta no disponible'',1;
  INSERT dbo.JustificacionesFUT(Clave,SesionId,EstudianteId,Solicitante,Motivo,Marca)
  VALUES(@Clave,@Id,@usuario,@cuenta,@Texto,@Marca);
  IF @Datos IS NOT NULL INSERT dbo.AdjuntosFUT(FutId,Datos) VALUES(SCOPE_IDENTITY(),@Datos);
 END
 ELSE
 BEGIN
  SELECT @estado=Estado,@sesion=SesionId,@alumno=EstudianteId,@antes=Marca
  FROM dbo.JustificacionesFUT WITH(UPDLOCK) WHERE Id=@Id;
  IF @estado IS NULL THROW 50501,''Sin permiso'',1;
  SELECT @docente=d.Id FROM dbo.Asistencias a WITH(UPDLOCK)
  JOIN dbo.Matriculas m ON m.GrupoId=a.GrupoId AND m.EstudianteId=a.EstudianteId AND m.Activa=1
  JOIN dbo.Grupos g ON g.Id=m.GrupoId
  JOIN dbo.AsignacionesDocentes ad ON ad.DocenteId=g.DocenteId AND ad.UnidadId=g.UnidadId AND ad.Activa=1
  JOIN dbo.Docentes d ON d.Id=g.DocenteId AND d.Activo=1
  JOIN dbo.Usuarios u ON u.Id=d.UsuarioId AND u.Activo=1
  WHERE a.SesionId=@sesion AND a.EstudianteId=@alumno AND a.Estado=''F'' AND a.VersionFila=@antes
    AND (@Accion<>''Aplicar'' OR d.UsuarioId=@usuario);
  IF @Accion=''Aplicar''
  BEGIN
   IF NOT EXISTS(SELECT 1 FROM dbo.BandejaFUT WHERE Id=@Id AND Rol=''Docente'') THROW 50501,''Sin permiso'',1;
   IF @estado=''Aplicada'' BEGIN COMMIT; RETURN; END;
   IF @estado<>''Aprobada'' OR @docente IS NULL THROW 50502,''Solicitud no aplicable'',1;
   UPDATE dbo.Asistencias SET Estado=''FJ'' WHERE SesionId=@sesion AND EstudianteId=@alumno AND Estado=''F'' AND VersionFila=@antes;
   IF @@ROWCOUNT<>1 THROW 50502,''Conflicto'',1;
   INSERT dbo.AuditoriaAsistencias(SesionId,EstudianteId,CuentaId,DocenteId,EstadoAntes,EstadoDespues,VersionAntes,VersionDespues)
   SELECT @sesion,@alumno,@cuenta,@docente,''F'',''FJ'',@antes,VersionFila FROM dbo.Asistencias WHERE SesionId=@sesion AND EstudianteId=@alumno;
   UPDATE dbo.JustificacionesFUT SET Estado=''Aplicada'',Aplicacion=SCOPE_IDENTITY() WHERE Id=@Id;
   UPDATE dbo.NotificacionesDocentes SET AtendidaUtc=SYSUTCDATETIME() WHERE FutId=@Id AND DocenteId=@docente AND AtendidaUtc IS NULL;
   IF @@ROWCOUNT<>1 THROW 50502,''Alerta no disponible'',1;
  END
  ELSE
  BEGIN
   IF @estado<>''Pendiente'' OR (@Accion=''Aprobar'' AND @docente IS NULL) THROW 50502,''Decision incompatible'',1;
   UPDATE dbo.JustificacionesFUT SET Estado=CASE WHEN @Accion=''Aprobar'' THEN ''Aprobada'' ELSE ''Rechazada'' END,
    Administrador=@cuenta,DecisionUtc=SYSUTCDATETIME(),Respuesta=@Texto WHERE Id=@Id;
   IF @Accion=''Aprobar'' INSERT dbo.NotificacionesDocentes(FutId,DocenteId) VALUES(@Id,@docente);
  END;
 END;
 COMMIT;
END;
'; EXEC sys.sp_executesql @cmd;
SET @cmd=N'
IF USER_ID(''AuraFut'') IS NULL CREATE USER AuraFut WITHOUT LOGIN;
GRANT SELECT ON dbo.BandejaFUT TO AuraFut;
GRANT SELECT ON dbo.DocumentosFUT TO AuraFut;
GRANT SELECT ON dbo.FaltasFUT TO AuraFut;
GRANT EXECUTE ON dbo.TramitarFUT TO AuraFut;

'; EXEC sys.sp_executesql @cmd;

-- 010_Gestion.sql
SET @cmd=N'SET XACT_ABORT ON;

IF OBJECT_ID(''dbo.AuditoriaGestion'') IS NULL
 CREATE TABLE dbo.AuditoriaGestion(Id bigint IDENTITY PRIMARY KEY, Fecha datetime2 DEFAULT SYSUTCDATETIME(),
 Actor nvarchar(128) NOT NULL, Modulo varchar(12) NOT NULL, Recurso nvarchar(256) NOT NULL,
 Antes nvarchar(150), Despues nvarchar(150) NOT NULL);
'; EXEC sys.sp_executesql @cmd;
SET @cmd=N'
CREATE OR ALTER PROCEDURE dbo.GuardarGestion
 @actor nvarchar(128), @modulo varchar(12), @id int, @valor nvarchar(256), @estado bit
AS
BEGIN
 SET NOCOUNT ON;
 SET XACT_ABORT ON;
 BEGIN TRAN;
 IF NOT EXISTS(SELECT 1 FROM dbo.AspNetUsers u WITH(HOLDLOCK)
 JOIN dbo.AspNetUserRoles x ON x.UserId=u.Id JOIN dbo.AspNetRoles r ON r.Id=x.RoleId
 WHERE u.Id=@actor AND u.Activo=1 AND r.Name=''Administrador'') THROW 51000,''Acceso denegado'',1;
 DECLARE @antes nvarchar(150), @clave nvarchar(256)=CONVERT(nvarchar(12),@id), @nuevo nvarchar(150)=@valor;
 IF @valor IS NULL OR LEN(LTRIM(@valor))=0 THROW 51001,''Valor requerido'',1;
 IF @modulo=''cuentas''
 BEGIN
  SET @clave=NULL;
  SELECT @clave=Id,@antes=CONVERT(char(1),Activo) FROM dbo.AspNetUsers WITH(UPDLOCK,HOLDLOCK)
   WHERE UserName=@valor AND Id<>@actor AND Activo<>@estado;
  IF @clave IS NULL OR EXISTS(SELECT 1 FROM dbo.AspNetUserRoles x JOIN dbo.AspNetRoles r ON r.Id=x.RoleId
    WHERE x.UserId=@clave AND r.Name=''Administrador'') THROW 51002,''Cuenta no modificable'',1;
  UPDATE dbo.AspNetUsers SET Activo=@estado,SecurityStamp=CONVERT(nvarchar(36),NEWID()) WHERE Id=@clave;
  SET @nuevo=CONVERT(char(1),@estado);
 END
 ELSE
 BEGIN
  IF @id IS NULL OR @id<1 OR DATALENGTH(@valor)>300 THROW 51003,''Datos invalidos'',1;
  IF @modulo=''programas''
  BEGIN
   SELECT @antes=Nombre FROM dbo.Programas WITH(UPDLOCK,HOLDLOCK) WHERE Id=@id;
   IF (@antes IS NULL AND @estado=1) OR (@antes IS NOT NULL AND @estado=0) THROW 51005,''Revise el codigo y la operacion'',1;
   IF @antes IS NULL INSERT dbo.Programas(Id,Nombre) VALUES(@id,@valor);
   ELSE UPDATE dbo.Programas SET Nombre=@valor WHERE Id=@id;
  END
  ELSE IF @modulo=''unidades''
  BEGIN
   SELECT @antes=Nombre FROM dbo.UnidadesDidacticas WITH(UPDLOCK,HOLDLOCK) WHERE Id=@id;
   IF (@antes IS NULL AND @estado=1) OR (@antes IS NOT NULL AND @estado=0) THROW 51005,''Revise el codigo y la operacion'',1;
   IF @antes IS NULL INSERT dbo.UnidadesDidacticas(Id,Nombre) VALUES(@id,@valor);
   ELSE UPDATE dbo.UnidadesDidacticas SET Nombre=@valor WHERE Id=@id;
  END
  ELSE THROW 51004,''Modulo invalido'',1;
 END
 INSERT dbo.AuditoriaGestion(Actor,Modulo,Recurso,Antes,Despues) VALUES(@actor,@modulo,@clave,@antes,@nuevo);
 COMMIT;
END
'; EXEC sys.sp_executesql @cmd;
SET @cmd=N'
IF DATABASE_PRINCIPAL_ID(''AuraWeb'') IS NULL CREATE ROLE AuraWeb;
GRANT EXECUTE ON dbo.GuardarGestion TO AuraWeb;


'; EXEC sys.sp_executesql @cmd;

-- 011_Permisos.sql
SET @cmd=N'SET XACT_ABORT ON;

GRANT SELECT ON dbo.AspNetUsers TO AuraWeb;
GRANT UPDATE ON dbo.AspNetUsers TO AuraWeb;
GRANT SELECT ON dbo.AspNetRoles TO AuraWeb;
GRANT SELECT ON dbo.AspNetUserRoles TO AuraWeb;
GRANT SELECT ON dbo.AspNetUserClaims TO AuraWeb;
GRANT SELECT ON dbo.AspNetUserLogins TO AuraWeb;
GRANT IMPERSONATE ON USER::AuraLectura TO AuraWeb;
GRANT IMPERSONATE ON USER::AuraRegistro TO AuraWeb;
GRANT IMPERSONATE ON USER::AuraBandeja TO AuraWeb;
GRANT IMPERSONATE ON USER::AuraEnvio TO AuraWeb;
GRANT IMPERSONATE ON USER::AuraAlumno TO AuraWeb;
GRANT IMPERSONATE ON USER::AuraFut TO AuraWeb;

'; EXEC sys.sp_executesql @cmd;

-- 012_Academia.sql
SET @cmd=N'SET XACT_ABORT ON;
SET QUOTED_IDENTIFIER ON;

IF OBJECT_ID(''dbo.PausaAcademica'') IS NULL
BEGIN
 CREATE TABLE dbo.PausaAcademica(Modulo varchar(20),Codigo int,PRIMARY KEY(Modulo,Codigo));
 CREATE TABLE dbo.AccesoTemporal(Cuenta nvarchar(128) PRIMARY KEY REFERENCES dbo.AspNetUsers(Id),
 Huella binary(32) UNIQUE NOT NULL,Vence datetime2 NOT NULL,Sello nvarchar(128) NOT NULL);
END
'; EXEC sys.sp_executesql @cmd;
SET @cmd=N'
CREATE OR ALTER VIEW dbo.ListadoAcademico AS
WITH filas AS (
 SELECT ''periodos'' Modulo,Id Codigo,0 Vinculo,CONCAT(Nombre,'' · '',CONVERT(char(10),Inicio,23)) Detalle,1 Activo FROM dbo.PeriodosAcademicos
 UNION ALL SELECT ''horarios'',Id,0,CONCAT(CONVERT(char(5),Inicio,108),'' - '',CONVERT(char(5),Fin,108)),1 FROM dbo.Horarios
 UNION ALL SELECT ''grupos'',Id,0,CONCAT(Nombre,'' · Programa '',ProgramaId,'' · Periodo '',PeriodoId,'' · Docente '',DocenteId,'' · Unidad '',UnidadId),1 FROM dbo.Grupos
 UNION ALL SELECT ''asignaciones'',DocenteId,UnidadId,CONCAT(''Docente '',DocenteId,'' · Unidad '',UnidadId),Activa FROM dbo.AsignacionesDocentes
 UNION ALL SELECT ''matriculas'',GrupoId,m.EstudianteId,CONCAT(''Grupo '',GrupoId,'' · '',p.Apellidos,'', '',p.Nombres),Activa FROM dbo.Matriculas m JOIN dbo.PerfilesEstudiantes p ON p.EstudianteId=m.EstudianteId
 UNION ALL SELECT ''sesiones'',s.Id,0,CONCAT(s.Tema,'' · Grupo '',d.GrupoId,'' · '',CONVERT(char(10),d.Fecha,23),'' · Horario '',HorarioId,'' · '',EstadoRegistro),1 FROM dbo.Sesiones s JOIN dbo.DiasClase d ON d.Id=s.DiaId
 UNION ALL SELECT ''docentes'',d.Id,0,CONCAT(p.Nombre,'' · '',ISNULL(u.Email,''Sin cuenta'')),ISNULL(u.Activo,0) FROM dbo.Docentes d LEFT JOIN dbo.PerfilesDocentes p ON p.DocenteId=d.Id LEFT JOIN dbo.AspNetUsers u ON u.UsuarioId=d.UsuarioId
 UNION ALL SELECT ''estudiantes'',p.EstudianteId,0,CONCAT(p.Apellidos,'', '',p.Nombres,'' · '',ISNULL(u.Email,''Sin cuenta'')),ISNULL(u.Activo,0) FROM dbo.PerfilesEstudiantes p LEFT JOIN dbo.AspNetUsers u ON u.UsuarioId=p.EstudianteId
)
SELECT f.Modulo,f.Codigo,f.Vinculo,f.Detalle,CONVERT(bit,IIF(a.Codigo IS NULL,f.Activo,0)) Activo
FROM filas f LEFT JOIN dbo.PausaAcademica a ON a.Modulo=f.Modulo AND a.Codigo=f.Codigo;
'; EXEC sys.sp_executesql @cmd;
SET @cmd=N'
CREATE OR ALTER VIEW dbo.RevisionAcademica AS SELECT ISNULL(MAX(Id),0) Revision FROM dbo.AuditoriaGestion;
'; EXEC sys.sp_executesql @cmd;
SET @cmd=N'
CREATE OR ALTER PROCEDURE dbo.Administrar
 @actor nvarchar(128),@revision bigint,@m varchar(20),@op varchar(12),@id int,
 @b int=0,@nombre nvarchar(150)=NULL,@fecha date=NULL,@inicio time(0)=NULL,@fin time(0)=NULL,
 @programa int=0,@periodo int=0,@docente int=0,@unidad int=0,@correo nvarchar(256)=NULL,
 @grupo int=0,@horario int=0,@apellido nvarchar(120)=NULL,@huella binary(32)=NULL
AS
BEGIN
 SET XACT_ABORT ON;
 SET NOCOUNT ON;
 BEGIN TRAN;
 DECLARE @actual bigint,@activo bit,@antes nvarchar(150),@dia int,@semana int,@base date,@pos int,
 @usuario int,@cuenta nvarchar(128),@rol nvarchar(128),@alta bit=IIF(@op=''crear'',1,0),@on bit=IIF(@op=''activar'',1,0);
 IF NOT EXISTS(SELECT 1 FROM dbo.AspNetUsers u WITH(HOLDLOCK) JOIN dbo.AspNetUserRoles x ON x.UserId=u.Id
 JOIN dbo.AspNetRoles r ON x.RoleId=r.Id WHERE u.Id=@actor AND u.Activo=1 AND r.Name=''Administrador'') THROW 51200,''Acceso denegado.'',1;
 SELECT @actual=ISNULL(MAX(Id),0) FROM dbo.AuditoriaGestion WITH(UPDLOCK,HOLDLOCK);
 IF @actual<>@revision THROW 51201,''Otro administrador guardó cambios. Actualice la lista.'',1;
 IF @id<1 OR @op NOT IN (''crear'',''editar'',''activar'',''desactivar'',''recuperar'',''vincular'') THROW 51202,''Revise el código y la operación.'',1;
 IF @m NOT IN (''matriculas'',''asignaciones'') SET @b=0;
 SELECT @activo=Activo,@antes=Detalle FROM dbo.ListadoAcademico WHERE Modulo=@m AND Codigo=@id AND Vinculo=@b;
 IF (@alta=1 AND @activo IS NOT NULL) OR (@alta=0 AND @activo IS NULL) OR (@op IN (''activar'',''desactivar'') AND @activo=@on)
 THROW 51203,''El registro ya existe, no existe o ya tiene ese estado.'',1;
 IF @op IN (''recuperar'',''vincular'') AND @m NOT IN (''docentes'',''estudiantes'') THROW 51204,''Operación inválida.'',1;
 IF @op IN (''crear'',''editar'') AND @m IN (''periodos'',''grupos'',''sesiones'',''docentes'',''estudiantes'') AND
 (ISNULL(LEN(@nombre),0)=0 OR (@m IN (''periodos'',''grupos'') AND LEN(@nombre)>40)) THROW 51205,''Revise el nombre o tema.'',1;
 IF @m IN (''docentes'',''estudiantes'')
 BEGIN
  SELECT @rol=Id FROM dbo.AspNetRoles WHERE Name=IIF(@m=''docentes'',''Docente'',''Estudiante'');
  IF @m=''estudiantes'' AND @op IN (''crear'',''editar'') AND (LEN(@nombre)>100 OR ISNULL(LEN(@apellido),0)=0) THROW 51206,''Indique nombres y apellidos.'',1;
  IF @m=''docentes'' AND LEN(@nombre)>120 THROW 51206,''Nombre demasiado largo.'',1;
  IF @alta=1 OR @op=''vincular''
  BEGIN
   IF @correo IS NULL OR @huella IS NULL THROW 51207,''Falta el correo institucional.'',1;
   SET @cuenta=NEWID();
   SET @usuario=@id;
   IF @op=''vincular''
   BEGIN
    IF @m=''docentes'' SELECT @usuario=UsuarioId FROM dbo.Docentes WHERE Id=@id;
    IF EXISTS(SELECT 1 FROM dbo.AspNetUsers WHERE UsuarioId=@usuario) THROW 51208,''El perfil ya tiene cuenta.'',1;
   END
   ELSE
   BEGIN
   IF @m=''docentes'' SELECT @usuario=ISNULL(MAX(Id),0)+1 FROM dbo.Usuarios WITH(UPDLOCK,HOLDLOCK);
   INSERT dbo.Usuarios(Id,CuentaWindows,Activo) VALUES(@usuario,CONCAT(''web-'',@cuenta),1);
   IF @m=''docentes'' INSERT dbo.Docentes(Id,UsuarioId,Activo) VALUES(@id,@usuario,1);
   ELSE INSERT dbo.PerfilesEstudiantes(EstudianteId,Nombres,Apellidos) VALUES(@id,@nombre,@apellido);
   END
   INSERT dbo.AspNetUsers(Id,UserName,Email,EmailConfirmed,SecurityStamp,PhoneNumberConfirmed,TwoFactorEnabled,LockoutEnabled,AccessFailedCount,Activo,UsuarioId)
    VALUES(@cuenta,@correo,@correo,0,NEWID(),0,0,1,0,1,@usuario);
   INSERT dbo.AspNetUserRoles(UserId,RoleId) VALUES(@cuenta,@rol);
  END
  ELSE
  BEGIN
   SET @usuario=@id;
   IF @m=''docentes'' SELECT @usuario=UsuarioId FROM dbo.Docentes WHERE Id=@id;
   SELECT @cuenta=u.Id FROM dbo.AspNetUsers u WITH(UPDLOCK,HOLDLOCK) JOIN dbo.AspNetUserRoles x ON x.UserId=u.Id
    WHERE u.UsuarioId=@usuario AND x.RoleId=@rol AND u.Id<>@actor AND NOT EXISTS(SELECT 1 FROM dbo.AspNetUserRoles z WHERE z.UserId=u.Id AND z.RoleId<>@rol);
   IF @cuenta IS NULL AND (@op<>''editar'' OR EXISTS(SELECT 1 FROM dbo.AspNetUsers WHERE UsuarioId=@usuario)) THROW 51208,''El perfil no tiene una cuenta compatible.'',1;
  END
  IF @m=''docentes'' AND @op IN (''crear'',''editar'')
  BEGIN
   UPDATE dbo.PerfilesDocentes SET Nombre=@nombre WHERE DocenteId=@id;
   IF @@ROWCOUNT=0 INSERT dbo.PerfilesDocentes(DocenteId,Nombre) VALUES(@id,@nombre);
  END
  IF @m=''estudiantes'' AND @op=''editar'' UPDATE dbo.PerfilesEstudiantes SET Nombres=@nombre,Apellidos=@apellido WHERE EstudianteId=@id;
  IF @op IN (''activar'',''desactivar'') UPDATE dbo.AspNetUsers SET Activo=@on,SecurityStamp=NEWID() WHERE Id=@cuenta;
  IF @op IN (''crear'',''recuperar'',''vincular'')
  BEGIN
   DELETE dbo.AccesoTemporal WHERE Cuenta=@cuenta;
   INSERT dbo.AccesoTemporal SELECT Id,@huella,DATEADD(minute,20,SYSUTCDATETIME()),SecurityStamp FROM dbo.AspNetUsers WHERE Id=@cuenta AND Activo=1;
   IF @@ROWCOUNT=0 THROW 51209,''Active primero la cuenta.'',1;
  END
  SET @antes=NULL;
 END
 ELSE IF @m IN (''asignaciones'',''matriculas'')
 BEGIN
  IF @op=''editar'' OR @b<1 THROW 51210,''Para cambiar un vínculo desactívelo y registre otro.'',1;
  IF @m=''asignaciones''
  BEGIN
   IF @alta=1 INSERT dbo.AsignacionesDocentes(DocenteId,UnidadId,Activa) VALUES(@id,@b,1);
   ELSE UPDATE dbo.AsignacionesDocentes SET Activa=@on WHERE DocenteId=@id AND UnidadId=@b;
  END
  ELSE
  BEGIN
   IF @alta=1 OR @on=1
   BEGIN
    IF NOT EXISTS(SELECT 1 FROM dbo.Grupos g JOIN dbo.AsignacionesDocentes a ON a.DocenteId=g.DocenteId AND a.UnidadId=g.UnidadId AND a.Activa=1
     JOIN dbo.Usuarios u ON u.Id=@b AND u.Activo=1 WHERE g.Id=@id AND NOT EXISTS(SELECT 1 FROM dbo.AspNetUsers au WHERE au.UsuarioId=@b AND au.Activo=0) AND NOT EXISTS(SELECT 1 FROM dbo.PausaAcademica WHERE Modulo=''grupos'' AND Codigo=@id))
     THROW 51211,''Grupo, asignación o estudiante inactivo.'',1;
    IF EXISTS(SELECT 1 FROM dbo.Matriculas m JOIN dbo.Grupos g ON m.GrupoId=g.Id JOIN dbo.Grupos n ON n.Id=@id
     WHERE m.EstudianteId=@b AND m.Activa=1 AND n.PeriodoId=g.PeriodoId AND n.UnidadId=g.UnidadId)
     THROW 51212,''Ya existe matrícula en esa unidad y periodo.'',1;
   END
   IF @alta=1 INSERT dbo.Matriculas(GrupoId,EstudianteId,Activa) VALUES(@id,@b,1);
   ELSE UPDATE dbo.Matriculas SET Activa=@on WHERE GrupoId=@id AND EstudianteId=@b;
   SET @antes=NULL;
  END
 END
 ELSE IF @m IN (''grupos'',''periodos'',''horarios'',''sesiones'')
 BEGIN
  IF @op IN (''activar'',''desactivar'')
  BEGIN
   IF @m=''sesiones''
   BEGIN
    UPDATE dbo.Sesiones SET EstadoRegistro=IIF(@on=1,''Programada'',''Cerrada'') WHERE Id=@id AND EstadoRegistro=IIF(@on=1,''Cerrada'',''Programada'')
     AND NOT EXISTS(SELECT 1 FROM dbo.Asistencias WHERE SesionId=@id);
    IF @@ROWCOUNT=0 THROW 51213,''Sesión protegida.'',1;
   END
   IF @on=1 DELETE dbo.PausaAcademica WHERE Modulo=@m AND Codigo=@id;
   ELSE
   BEGIN
    IF (@m=''periodos'' AND EXISTS(SELECT 1 FROM dbo.Grupos WHERE PeriodoId=@id))
     OR (@m=''horarios'' AND EXISTS(SELECT 1 FROM dbo.Sesiones WHERE HorarioId=@id))
     OR (@m=''grupos'' AND (EXISTS(SELECT 1 FROM dbo.Matriculas WHERE GrupoId=@id AND Activa=1) OR EXISTS(SELECT 1 FROM dbo.DiasClase WHERE GrupoId=@id)))
     THROW 51214,''Hay registros dependientes. No se puede desactivar.'',1;
    INSERT dbo.PausaAcademica VALUES(@m,@id);
   END
  END
  ELSE IF @m=''periodos''
  BEGIN
   IF @fecha IS NULL OR YEAR(@fecha) NOT BETWEEN 1900 AND 9998 THROW 51215,''Fecha inválida.'',1;
   IF @alta=1 INSERT dbo.PeriodosAcademicos(Id,Nombre,Inicio) VALUES(@id,@nombre,@fecha);
   ELSE UPDATE dbo.PeriodosAcademicos SET Nombre=@nombre,Inicio=@fecha WHERE Id=@id;
  END
  ELSE IF @m=''horarios''
  BEGIN
   IF @inicio IS NULL OR @fin IS NULL OR @inicio>=@fin OR EXISTS(SELECT 1 FROM dbo.Sesiones WHERE HorarioId=@id)
    THROW 51216,''Revise las horas o cree otro horario si ya está en uso.'',1;
   IF @alta=1 INSERT dbo.Horarios(Id,Inicio,Fin) VALUES(@id,@inicio,@fin);
   ELSE UPDATE dbo.Horarios SET Inicio=@inicio,Fin=@fin WHERE Id=@id;
  END
  ELSE IF @m=''grupos''
  BEGIN
   IF EXISTS(SELECT 1 FROM dbo.PausaAcademica WHERE Modulo=''periodos'' AND Codigo=@periodo)
    OR NOT EXISTS(SELECT 1 FROM dbo.AsignacionesDocentes WHERE DocenteId=@docente AND UnidadId=@unidad AND Activa=1)
    THROW 51217,''Periodo o asignación no disponible.'',1;
   IF EXISTS(SELECT 1 FROM dbo.Grupos WHERE PeriodoId=@periodo AND UnidadId=@unidad AND Nombre=@nombre AND Id<>@id)
    THROW 51218,''Sección repetida.'',1;
   IF @alta=1 INSERT dbo.Grupos(Id,Nombre,ProgramaId,PeriodoId,DocenteId,UnidadId) VALUES(@id,@nombre,@programa,@periodo,@docente,@unidad);
   ELSE
   BEGIN
    IF (EXISTS(SELECT 1 FROM dbo.Matriculas WHERE GrupoId=@id) OR EXISTS(SELECT 1 FROM dbo.DiasClase WHERE GrupoId=@id))
     AND EXISTS(SELECT 1 FROM dbo.Grupos WHERE Id=@id AND (PeriodoId<>@periodo OR ProgramaId<>@programa OR UnidadId<>@unidad OR DocenteId<>@docente))
     THROW 51219,''Solo puede renombrar este grupo.'',1;
    UPDATE dbo.Grupos SET Nombre=@nombre,ProgramaId=@programa,PeriodoId=@periodo,DocenteId=@docente,UnidadId=@unidad WHERE Id=@id;
   END
  END
  ELSE IF @alta=0
  BEGIN
   UPDATE dbo.Sesiones SET Tema=@nombre WHERE Id=@id AND EstadoRegistro=''Programada'' AND NOT EXISTS(SELECT 1 FROM dbo.Asistencias WHERE SesionId=@id);
   IF @@ROWCOUNT=0 THROW 51213,''Sesión protegida.'',1;
  END
  ELSE
  BEGIN
   SELECT @periodo=g.PeriodoId,@base=p.Inicio FROM dbo.Grupos g JOIN dbo.PeriodosAcademicos p ON p.Id=g.PeriodoId
    JOIN dbo.AsignacionesDocentes a ON a.DocenteId=g.DocenteId AND a.UnidadId=g.UnidadId AND a.Activa=1 WHERE g.Id=@grupo;
   IF @base IS NULL OR @fecha IS NULL OR DATEDIFF(day,@base,@fecha) NOT BETWEEN 0 AND 104 OR
    EXISTS(SELECT 1 FROM dbo.PausaAcademica WHERE (Modulo=''grupos'' AND Codigo=@grupo) OR (Modulo=''horarios'' AND Codigo=@horario))
    THROW 51220,''Grupo u horario inactivo o fecha fuera de las 15 semanas.'',1;
   SET @semana=1+DATEDIFF(day,@base,@fecha)/7;
   SELECT @dia=Id FROM dbo.DiasClase WHERE GrupoId=@grupo AND Fecha=@fecha;
   IF @dia IS NULL
   BEGIN
    SELECT @pos=MIN(n) FROM (VALUES(1),(2),(3)) v(n) WHERE NOT EXISTS(SELECT 1 FROM dbo.DiasClase WHERE GrupoId=@grupo AND Semana=@semana AND Posicion=n);
    IF @pos IS NULL THROW 51221,''Máximo tres fechas por semana.'',1;
    SELECT @dia=ISNULL(MAX(Id),0)+1 FROM dbo.DiasClase WITH(UPDLOCK,HOLDLOCK);
    INSERT dbo.DiasClase(Id,GrupoId,PeriodoId,InicioPeriodo,Fecha,Semana,Posicion) VALUES(@dia,@grupo,@periodo,@base,@fecha,@semana,@pos);
   END
   INSERT dbo.Sesiones(Id,DiaId,HorarioId,Tema) VALUES(@id,@dia,@horario,@nombre);
  END
 END
 ELSE THROW 51222,''Módulo inválido.'',1;
 IF (@m=''sesiones'' OR @m=''matriculas'') AND (@alta=1 OR @on=1) AND EXISTS(
  SELECT 1 FROM dbo.Sesiones s JOIN dbo.DiasClase d ON s.DiaId=d.Id JOIN dbo.Grupos g ON g.Id=d.GrupoId JOIN dbo.Horarios h ON h.Id=s.HorarioId
  JOIN dbo.DiasClase e ON d.Fecha=e.Fecha JOIN dbo.Sesiones t ON t.DiaId=e.Id AND t.Id<>s.Id
  JOIN dbo.Horarios k ON k.Id=t.HorarioId AND k.Inicio<h.Fin AND h.Inicio<k.Fin JOIN dbo.Grupos f ON f.Id=e.GrupoId
  WHERE s.EstadoRegistro<>''Cerrada'' AND t.EstadoRegistro<>''Cerrada'' AND
   ((@m=''sesiones'' AND s.Id=@id) OR (@m=''matriculas'' AND g.Id=@id)) AND
   ((@m=''sesiones'' AND g.DocenteId=f.DocenteId) OR EXISTS(SELECT 1 FROM dbo.Matriculas x JOIN dbo.Matriculas y ON x.EstudianteId=y.EstudianteId
    WHERE x.GrupoId=g.Id AND y.GrupoId=f.Id AND x.Activa=1 AND y.Activa=1 AND (@m=''sesiones'' OR x.EstudianteId=@b))))
 THROW 51223,''Cruce de horario del docente o estudiante.'',1;
 INSERT dbo.AuditoriaGestion(Actor,Modulo,Recurso,Antes,Despues) VALUES(@actor,@m,CONCAT(@id,''/'',@b),@antes,@op);
 COMMIT;
END
'; EXEC sys.sp_executesql @cmd;
SET @cmd=N'
CREATE OR ALTER PROCEDURE dbo.Canjear @huella binary(32),@hash nvarchar(256)
AS
BEGIN
 SET XACT_ABORT ON;
 BEGIN TRAN;
 DECLARE @id nvarchar(128),@sello nvarchar(128);
 SELECT @id=Cuenta,@sello=Sello FROM dbo.AccesoTemporal WITH(UPDLOCK,HOLDLOCK) WHERE Huella=@huella AND Vence>SYSUTCDATETIME();
 UPDATE dbo.AspNetUsers SET PasswordHash=@hash,SecurityStamp=NEWID(),AccessFailedCount=0,LockoutEndDateUtc=NULL
 WHERE Id=@id AND Activo=1 AND SecurityStamp=@sello AND NOT EXISTS(SELECT 1 FROM dbo.AspNetUserRoles x JOIN dbo.AspNetRoles r ON r.Id=x.RoleId WHERE x.UserId=@id AND r.Name=''Administrador'');
 IF @@ROWCOUNT<>1 THROW 51224,''Código inválido o vencido.'',1;
 DELETE dbo.AccesoTemporal WHERE Cuenta=@id;
 INSERT dbo.AuditoriaGestion(Actor,Modulo,Recurso,Despues) VALUES(@id,''cuentas'',@id,''restablecer'');
 COMMIT;
END
'; EXEC sys.sp_executesql @cmd;
SET @cmd=N'
CREATE OR ALTER PROCEDURE dbo.CodigoVigente @huella binary(32)
AS
 SELECT COUNT(*) FROM dbo.AccesoTemporal t JOIN dbo.AspNetUsers u ON u.Id=t.Cuenta
 WHERE t.Huella=@huella AND t.Vence>SYSUTCDATETIME() AND u.Activo=1 AND u.SecurityStamp=t.Sello;
'; EXEC sys.sp_executesql @cmd;
SET @cmd=N'
GRANT EXECUTE ON dbo.CodigoVigente TO AuraWeb;
GRANT SELECT ON dbo.ListadoAcademico TO AuraWeb;
GRANT SELECT ON dbo.RevisionAcademica TO AuraWeb;
GRANT EXECUTE ON dbo.Administrar TO AuraWeb;
GRANT EXECUTE ON dbo.Canjear TO AuraWeb;




'; EXEC sys.sp_executesql @cmd;

-- 013_Control.sql
SET @cmd=N'SET XACT_ABORT ON;
'; EXEC sys.sp_executesql @cmd;
SET @cmd=N'
CREATE OR ALTER VIEW dbo.PanelGestion AS
 SELECT Modulo,CONVERT(bigint,Codigo) Codigo,Vinculo,Detalle,Activo FROM dbo.ListadoAcademico
 UNION ALL
 SELECT ''roles'',CONVERT(bigint,ISNULL(u.UsuarioId,0)),0,
 CONCAT(ISNULL(r.Name,N''Sin rol''),N'' · '',u.UserName),u.Activo
 FROM dbo.AspNetUsers u LEFT JOIN dbo.AspNetUserRoles x ON x.UserId=u.Id LEFT JOIN dbo.AspNetRoles r ON r.Id=x.RoleId
 UNION ALL
 SELECT ''auditoria'',a.Id,1,CONCAT(CONVERT(char(19),a.Fecha,120),N'' UTC · '',u.UserName,N'' · '',a.Modulo,N'' · '',a.Recurso,N'' · '',
 CASE WHEN a.Modulo IN (''programas'',''unidades'') THEN N''Actualización de catálogo'' ELSE a.Despues END),CONVERT(bit,1)
 FROM dbo.AuditoriaGestion a LEFT JOIN dbo.AspNetUsers u ON u.Id=a.Actor
 UNION ALL
 SELECT ''auditoria'',a.Id,2,CONCAT(CONVERT(char(19),a.FechaUtc,120),N'' UTC · '',u.UserName,N'' · Sesión '',a.SesionId,N'' · Estudiante '',a.EstudianteId,N'' · '',ISNULL(a.EstadoAntes,''-''),N'' → '',a.EstadoDespues),CONVERT(bit,1)
 FROM dbo.AuditoriaAsistencias a JOIN dbo.AspNetUsers u ON u.Id=a.CuentaId;
'; EXEC sys.sp_executesql @cmd;
SET @cmd=N'
GRANT SELECT ON dbo.PanelGestion TO AuraWeb;

'; EXEC sys.sp_executesql @cmd;
UPDATE dbo.Usuarios SET Activo=1 WHERE Id IN (SELECT EstudianteId FROM dbo.PerfilesEstudiantes);
IF @@TRANCOUNT<>1 OR EXISTS(SELECT 1 FROM dbo.AspNetUsers) OR (SELECT COUNT(*) FROM dbo.Matriculas)<>8 THROW 51902,'Demo inesperada',1;
COMMIT;
END TRY
BEGIN CATCH
 IF @@TRANCOUNT>0 ROLLBACK;
 THROW;
END CATCH;
