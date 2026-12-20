SET XACT_ABORT ON;
IF DB_NAME()<>'BD_AURA' OR OBJECT_ID('dbo.Asistencias') IS NULL THROW 50400,'Se requiere BD_AURA etapa 3',1;
BEGIN TRAN;
IF OBJECT_ID('dbo.ReportesAcademicos') IS NULL
BEGIN
 CREATE TABLE dbo.ReportesAcademicos(
   Id int IDENTITY PRIMARY KEY, Solicitud uniqueidentifier NOT NULL UNIQUE,
   CuentaId nvarchar(128) NOT NULL REFERENCES dbo.AspNetUsers(Id),
   DocenteId int NOT NULL REFERENCES dbo.Docentes(Id), GrupoId int NOT NULL REFERENCES dbo.Grupos(Id),
   UnidadId int NOT NULL REFERENCES dbo.UnidadesDidacticas(Id),
   Semana int NOT NULL CHECK(Semana BETWEEN 1 AND 15),
   Destino varchar(20) NOT NULL DEFAULT 'Administrador' CHECK(Destino='Administrador'),
   FechaUtc datetime2(3) NOT NULL DEFAULT SYSUTCDATETIME(),
   Docente nvarchar(256) NOT NULL, Unidad nvarchar(150) NOT NULL, Grupo nvarchar(40) NOT NULL,
   Periodo nvarchar(40) NOT NULL, Captura nvarchar(max) NOT NULL CHECK(ISJSON(Captura)=1),
   Huella binary(32) NOT NULL UNIQUE,
   CHECK(Huella=HASHBYTES('SHA2_256',Captura)));
 CREATE INDEX IX_Bandeja ON dbo.ReportesAcademicos(FechaUtc DESC,Id DESC);
END;
GO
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
  SELECT @d=d.Id,@u=g.UnidadId,@nombre=COALESCE(p.Nombre,N'Docente'),@unidad=ud.Nombre,@g=g.Nombre,@periodo=t.Nombre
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
    AND r.Name='Docente' AND (c.LockoutEndDateUtc IS NULL OR c.LockoutEndDateUtc<=SYSUTCDATETIME());
  IF @d IS NULL OR @Semana NOT BETWEEN 1 AND 15 OR @Semana IS NULL OR @Solicitud IS NULL THROW 50401,'Solicitud no autorizada',1;
  SELECT @id=Id FROM dbo.ReportesAcademicos WITH(UPDLOCK,HOLDLOCK) WHERE Solicitud=@Solicitud;
  IF @id IS NOT NULL AND NOT EXISTS(SELECT 1 FROM dbo.ReportesAcademicos WHERE Id=@id AND CuentaId=@Cuenta AND GrupoId=@Grupo AND Semana=@Semana)
    THROW 50402,'Solicitud incompatible',1;
  IF @id IS NULL
  BEGIN
    DECLARE @clases TABLE(Id int PRIMARY KEY);
    INSERT @clases SELECT s.Id FROM dbo.DiasClase dc WITH(HOLDLOCK) JOIN dbo.Sesiones s WITH(HOLDLOCK) ON s.DiaId=dc.Id
      WHERE dc.GrupoId=@Grupo AND dc.Semana=@Semana;
    SET @sesiones=@@ROWCOUNT;
    DECLARE @alumnos TABLE(Id int PRIMARY KEY,Nombre nvarchar(230),A int,F int,T int,FJ int,P int);
    INSERT @alumnos
    SELECT m.EstudianteId,pe.Apellidos+N', '+pe.Nombres,
      COUNT(CASE WHEN x.Estado='A' THEN 1 END),COUNT(CASE WHEN x.Estado='F' THEN 1 END),
      COUNT(CASE WHEN x.Estado='T' THEN 1 END),COUNT(CASE WHEN x.Estado='FJ' THEN 1 END),COUNT(CASE WHEN x.Estado='P' THEN 1 END)
    FROM dbo.Matriculas m WITH(HOLDLOCK)
    JOIN dbo.PerfilesEstudiantes pe WITH(HOLDLOCK) ON pe.EstudianteId=m.EstudianteId
    LEFT JOIN (SELECT aa.EstudianteId,aa.Estado FROM dbo.Asistencias aa WITH(HOLDLOCK) JOIN @clases cl ON cl.Id=aa.SesionId) x ON x.EstudianteId=m.EstudianteId
    WHERE m.GrupoId=@Grupo AND m.Activa=1 GROUP BY m.EstudianteId,pe.Apellidos,pe.Nombres;
    SELECT @json=(SELECT 1 AS Formato,@Cuenta Cuenta,@d DocenteId,@nombre Docente,@Grupo GrupoId,@g Grupo,@periodo Periodo,
        @u UnidadId,@unidad Unidad,@Semana Semana,'Administrador' Destino,@sesiones Sesiones,
        COUNT(*) Estudiantes,COALESCE(SUM(A),0) A,COALESCE(SUM(F),0) F,COALESCE(SUM(T),0) T,
        COALESCE(SUM(FJ),0) FJ,COALESCE(SUM(P),0) P,COALESCE(SUM(@sesiones-A-F-T-FJ-P),0) SinRegistrar,
        JSON_QUERY((SELECT Id,Nombre,A,F,T,FJ,P FROM @alumnos WHERE A+F+T+FJ>0
          AND 100*(F+T/3)>=25*(A+F+T+FJ) ORDER BY Id FOR JSON PATH)) AS Riesgos
        FROM @alumnos FOR JSON PATH,WITHOUT_ARRAY_WRAPPER);
    SET @hash=HASHBYTES('SHA2_256',@json);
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
GO
IF USER_ID('AuraEnvio') IS NULL CREATE USER AuraEnvio WITHOUT LOGIN;
IF USER_ID('AuraBandeja') IS NULL CREATE USER AuraBandeja WITHOUT LOGIN;
GRANT EXECUTE ON dbo.MandarReporte TO AuraEnvio;
GRANT SELECT (Id,Docente,Grupo,Unidad,Periodo,Semana,FechaUtc,Captura,Huella,Destino) ON dbo.ReportesAcademicos TO AuraBandeja;
COMMIT;
