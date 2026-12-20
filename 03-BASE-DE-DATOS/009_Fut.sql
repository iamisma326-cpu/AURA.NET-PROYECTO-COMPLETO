SET XACT_ABORT ON;
IF DB_NAME()<>'BD_AURA' OR OBJECT_ID('dbo.AlumnoSesiones') IS NULL THROW 50500,'Se requiere 4.2',1;
BEGIN TRAN;
IF OBJECT_ID('dbo.JustificacionesFUT') IS NULL
BEGIN
 CREATE TABLE dbo.JustificacionesFUT(
 Id int IDENTITY PRIMARY KEY, SesionId int NOT NULL, EstudianteId int NOT NULL,
 FOREIGN KEY(SesionId,EstudianteId) REFERENCES dbo.Asistencias(SesionId,EstudianteId),
 Clave uniqueidentifier NOT NULL UNIQUE, Solicitante nvarchar(128) NOT NULL REFERENCES dbo.AspNetUsers(Id),
 FechaUtc datetime2 NOT NULL DEFAULT SYSUTCDATETIME(),
 Motivo nvarchar(1000) NOT NULL CHECK(LEN(Motivo)>0),
 Marca binary(8) NOT NULL, Estado varchar(12) NOT NULL DEFAULT 'Pendiente',
 Administrador nvarchar(128) REFERENCES dbo.AspNetUsers(Id), Respuesta nvarchar(1000), DecisionUtc datetime2,
 Aplicacion bigint REFERENCES dbo.AuditoriaAsistencias(Id), VersionFila rowversion,
 CHECK((Estado='Pendiente' AND Administrador IS NULL AND DecisionUtc IS NULL AND Respuesta IS NULL)
 OR (Estado IN ('Aprobada','Rechazada','Aplicada') AND Administrador IS NOT NULL AND DecisionUtc IS NOT NULL AND Respuesta IS NOT NULL AND LEN(Respuesta)>0)),
 CHECK((Estado='Aplicada' AND Aplicacion IS NOT NULL) OR (Estado<>'Aplicada' AND Aplicacion IS NULL)));
 CREATE UNIQUE INDEX UX_FutActual ON dbo.JustificacionesFUT(SesionId,EstudianteId,Marca) WHERE Estado<>'Rechazada';
 CREATE UNIQUE INDEX UX_Aplicacion ON dbo.JustificacionesFUT(Aplicacion) WHERE Aplicacion IS NOT NULL;
 CREATE TABLE dbo.AdjuntosFUT(
 FutId int PRIMARY KEY REFERENCES dbo.JustificacionesFUT(Id),
 Nombre uniqueidentifier NOT NULL UNIQUE DEFAULT NEWID(),
 Tipo varchar(10) NOT NULL DEFAULT 'image/png' CHECK(Tipo='image/png'),
 Datos varbinary(max) NOT NULL CHECK(DATALENGTH(Datos) BETWEEN 24 AND 2097152 AND SUBSTRING(Datos,1,8)=0x89504E470D0A1A0A),
 Bytes AS DATALENGTH(Datos), Huella AS HASHBYTES('SHA2_256',Datos));
 CREATE TABLE dbo.NotificacionesDocentes(
 FutId int PRIMARY KEY REFERENCES dbo.JustificacionesFUT(Id),
 DocenteId int NOT NULL REFERENCES dbo.Docentes(Id),
 CreadaUtc datetime2 NOT NULL DEFAULT SYSUTCDATETIME(), AtendidaUtc datetime2,
 CHECK(AtendidaUtc IS NULL OR AtendidaUtc>=CreadaUtc));
 CREATE INDEX IX_Alertas ON dbo.NotificacionesDocentes(DocenteId,AtendidaUtc);
END;
GO
CREATE OR ALTER VIEW dbo.ActorFUT AS
 SELECT c.Id Cuenta,c.UsuarioId,r.Name Rol FROM dbo.AspNetUsers c
 JOIN dbo.AspNetUserRoles cr ON c.Id=cr.UserId JOIN dbo.AspNetRoles r ON r.Id=cr.RoleId
 LEFT JOIN dbo.Usuarios u ON u.Id=c.UsuarioId
 WHERE c.Id=CONVERT(nvarchar(128),SESSION_CONTEXT(N'AuraCuenta')) AND c.Activo=1
 AND (c.UsuarioId IS NULL OR u.Activo=1) AND (c.LockoutEndDateUtc IS NULL OR c.LockoutEndDateUtc<=SYSUTCDATETIME());
GO
CREATE OR ALTER VIEW dbo.BandejaFUT AS
 SELECT f.Id,f.SesionId,f.FechaUtc,f.Estado,a.Estado Actual,f.Marca,a.VersionFila Vigente,
 p.Nombres+' '+p.Apellidos Estudiante,g.Nombre Grupo,g.Id GrupoId,g.UnidadId,ud.Nombre Unidad,
 dc.Fecha,dc.Semana,dc.Id DiaId,h.Inicio,h.Fin,x.Rol,
 CASE WHEN x.Rol<>'Docente' THEN f.Motivo END Motivo,
 CASE WHEN x.Rol<>'Docente' THEN f.Respuesta END Respuesta,
 CASE WHEN x.Rol<>'Docente' THEN b.Nombre END Archivo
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
 WHERE x.Rol='Administrador' OR (m.Activa=1 AND (
 (x.Rol='Estudiante' AND x.UsuarioId=p.EstudianteId AND x.Cuenta=f.Solicitante)
 OR (x.Rol='Docente' AND d.UsuarioId=x.UsuarioId AND d.Activo=1 AND ad.Activa=1 AND n.DocenteId=d.Id)));
GO
CREATE OR ALTER VIEW dbo.DocumentosFUT AS
 SELECT b.Nombre,b.Datos FROM dbo.AdjuntosFUT b JOIN dbo.BandejaFUT v ON v.Archivo=b.Nombre;
GO
CREATE OR ALTER VIEW dbo.FaltasFUT AS
 SELECT c.Unidad,s.SesionId,s.Fecha,s.Inicio,s.Fin,a.VersionFila Marca
 FROM dbo.AlumnoCursos c JOIN dbo.AlumnoSesiones s ON c.GrupoId=s.GrupoId
 JOIN dbo.Asistencias a ON a.SesionId=s.SesionId AND a.EstudianteId=c.EstudianteId
 WHERE a.Estado='F' AND NOT EXISTS(SELECT 1 FROM dbo.JustificacionesFUT f
 WHERE f.SesionId=a.SesionId AND f.EstudianteId=a.EstudianteId AND f.Marca=a.VersionFila AND f.Estado<>'Rechazada');
GO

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
 WHEN 'Enviar' THEN 'Estudiante' WHEN 'Aprobar' THEN 'Administrador' WHEN 'Rechazar' THEN 'Administrador' WHEN 'Aplicar' THEN 'Docente' END;
 IF @cuenta IS NULL THROW 50501,'Sin permiso',1;
 IF @Accion='Enviar'
 BEGIN
  IF EXISTS(SELECT 1 FROM dbo.JustificacionesFUT WITH(UPDLOCK) WHERE Clave=@Clave AND Solicitante=@cuenta AND SesionId=@Id)
  BEGIN COMMIT; RETURN; END;
  IF NOT EXISTS(SELECT 1 FROM dbo.FaltasFUT WITH(UPDLOCK) WHERE SesionId=@Id AND Marca=@Marca)
   THROW 50502,'Falta no disponible',1;
  INSERT dbo.JustificacionesFUT(Clave,SesionId,EstudianteId,Solicitante,Motivo,Marca)
  VALUES(@Clave,@Id,@usuario,@cuenta,@Texto,@Marca);
  IF @Datos IS NOT NULL INSERT dbo.AdjuntosFUT(FutId,Datos) VALUES(SCOPE_IDENTITY(),@Datos);
 END
 ELSE
 BEGIN
  SELECT @estado=Estado,@sesion=SesionId,@alumno=EstudianteId,@antes=Marca
  FROM dbo.JustificacionesFUT WITH(UPDLOCK) WHERE Id=@Id;
  IF @estado IS NULL THROW 50501,'Sin permiso',1;
  SELECT @docente=d.Id FROM dbo.Asistencias a WITH(UPDLOCK)
  JOIN dbo.Matriculas m ON m.GrupoId=a.GrupoId AND m.EstudianteId=a.EstudianteId AND m.Activa=1
  JOIN dbo.Grupos g ON g.Id=m.GrupoId
  JOIN dbo.AsignacionesDocentes ad ON ad.DocenteId=g.DocenteId AND ad.UnidadId=g.UnidadId AND ad.Activa=1
  JOIN dbo.Docentes d ON d.Id=g.DocenteId AND d.Activo=1
  JOIN dbo.Usuarios u ON u.Id=d.UsuarioId AND u.Activo=1
  WHERE a.SesionId=@sesion AND a.EstudianteId=@alumno AND a.Estado='F' AND a.VersionFila=@antes
    AND (@Accion<>'Aplicar' OR d.UsuarioId=@usuario);
  IF @Accion='Aplicar'
  BEGIN
   IF NOT EXISTS(SELECT 1 FROM dbo.BandejaFUT WHERE Id=@Id AND Rol='Docente') THROW 50501,'Sin permiso',1;
   IF @estado='Aplicada' BEGIN COMMIT; RETURN; END;
   IF @estado<>'Aprobada' OR @docente IS NULL THROW 50502,'Solicitud no aplicable',1;
   UPDATE dbo.Asistencias SET Estado='FJ' WHERE SesionId=@sesion AND EstudianteId=@alumno AND Estado='F' AND VersionFila=@antes;
   IF @@ROWCOUNT<>1 THROW 50502,'Conflicto',1;
   INSERT dbo.AuditoriaAsistencias(SesionId,EstudianteId,CuentaId,DocenteId,EstadoAntes,EstadoDespues,VersionAntes,VersionDespues)
   SELECT @sesion,@alumno,@cuenta,@docente,'F','FJ',@antes,VersionFila FROM dbo.Asistencias WHERE SesionId=@sesion AND EstudianteId=@alumno;
   UPDATE dbo.JustificacionesFUT SET Estado='Aplicada',Aplicacion=SCOPE_IDENTITY() WHERE Id=@Id;
   UPDATE dbo.NotificacionesDocentes SET AtendidaUtc=SYSUTCDATETIME() WHERE FutId=@Id AND DocenteId=@docente AND AtendidaUtc IS NULL;
   IF @@ROWCOUNT<>1 THROW 50502,'Alerta no disponible',1;
  END
  ELSE
  BEGIN
   IF @estado<>'Pendiente' OR (@Accion='Aprobar' AND @docente IS NULL) THROW 50502,'Decision incompatible',1;
   UPDATE dbo.JustificacionesFUT SET Estado=CASE WHEN @Accion='Aprobar' THEN 'Aprobada' ELSE 'Rechazada' END,
    Administrador=@cuenta,DecisionUtc=SYSUTCDATETIME(),Respuesta=@Texto WHERE Id=@Id;
   IF @Accion='Aprobar' INSERT dbo.NotificacionesDocentes(FutId,DocenteId) VALUES(@Id,@docente);
  END;
 END;
 COMMIT;
END;
GO
IF USER_ID('AuraFut') IS NULL CREATE USER AuraFut WITHOUT LOGIN;
GRANT SELECT ON dbo.BandejaFUT TO AuraFut;
GRANT SELECT ON dbo.DocumentosFUT TO AuraFut;
GRANT SELECT ON dbo.FaltasFUT TO AuraFut;
GRANT EXECUTE ON dbo.TramitarFUT TO AuraFut;
COMMIT;
