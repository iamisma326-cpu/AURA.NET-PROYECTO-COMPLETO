SET XACT_ABORT ON;
SET QUOTED_IDENTIFIER ON;
BEGIN TRAN;
IF OBJECT_ID('dbo.PausaAcademica') IS NULL
BEGIN
 CREATE TABLE dbo.PausaAcademica(Modulo varchar(20),Codigo int,PRIMARY KEY(Modulo,Codigo));
 CREATE TABLE dbo.AccesoTemporal(Cuenta nvarchar(128) PRIMARY KEY REFERENCES dbo.AspNetUsers(Id),
 Huella binary(32) UNIQUE NOT NULL,Vence datetime2 NOT NULL,Sello nvarchar(128) NOT NULL);
END
GO
CREATE OR ALTER VIEW dbo.ListadoAcademico AS
WITH filas AS (
 SELECT 'periodos' Modulo,Id Codigo,0 Vinculo,CONCAT(Nombre,' · ',CONVERT(char(10),Inicio,23)) Detalle,1 Activo FROM dbo.PeriodosAcademicos
 UNION ALL SELECT 'horarios',Id,0,CONCAT(CONVERT(char(5),Inicio,108),' - ',CONVERT(char(5),Fin,108)),1 FROM dbo.Horarios
 UNION ALL SELECT 'grupos',Id,0,CONCAT(Nombre,' · Programa ',ProgramaId,' · Periodo ',PeriodoId,' · Docente ',DocenteId,' · Unidad ',UnidadId),1 FROM dbo.Grupos
 UNION ALL SELECT 'asignaciones',DocenteId,UnidadId,CONCAT('Docente ',DocenteId,' · Unidad ',UnidadId),Activa FROM dbo.AsignacionesDocentes
 UNION ALL SELECT 'matriculas',GrupoId,m.EstudianteId,CONCAT('Grupo ',GrupoId,' · ',p.Apellidos,', ',p.Nombres),Activa FROM dbo.Matriculas m JOIN dbo.PerfilesEstudiantes p ON p.EstudianteId=m.EstudianteId
 UNION ALL SELECT 'sesiones',s.Id,0,CONCAT(s.Tema,' · Grupo ',d.GrupoId,' · ',CONVERT(char(10),d.Fecha,23),' · Horario ',HorarioId,' · ',EstadoRegistro),1 FROM dbo.Sesiones s JOIN dbo.DiasClase d ON d.Id=s.DiaId
 UNION ALL SELECT 'docentes',d.Id,0,CONCAT(p.Nombre,' · ',ISNULL(u.Email,'Sin cuenta')),ISNULL(u.Activo,0) FROM dbo.Docentes d LEFT JOIN dbo.PerfilesDocentes p ON p.DocenteId=d.Id LEFT JOIN dbo.AspNetUsers u ON u.UsuarioId=d.UsuarioId
 UNION ALL SELECT 'estudiantes',p.EstudianteId,0,CONCAT(p.Apellidos,', ',p.Nombres,' · ',ISNULL(u.Email,'Sin cuenta')),ISNULL(u.Activo,0) FROM dbo.PerfilesEstudiantes p LEFT JOIN dbo.AspNetUsers u ON u.UsuarioId=p.EstudianteId
)
SELECT f.Modulo,f.Codigo,f.Vinculo,f.Detalle,CONVERT(bit,IIF(a.Codigo IS NULL,f.Activo,0)) Activo
FROM filas f LEFT JOIN dbo.PausaAcademica a ON a.Modulo=f.Modulo AND a.Codigo=f.Codigo;
GO
CREATE OR ALTER VIEW dbo.RevisionAcademica AS SELECT ISNULL(MAX(Id),0) Revision FROM dbo.AuditoriaGestion;
GO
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
 @usuario int,@cuenta nvarchar(128),@rol nvarchar(128),@alta bit=IIF(@op='crear',1,0),@on bit=IIF(@op='activar',1,0);
 IF NOT EXISTS(SELECT 1 FROM dbo.AspNetUsers u WITH(HOLDLOCK) JOIN dbo.AspNetUserRoles x ON x.UserId=u.Id
 JOIN dbo.AspNetRoles r ON x.RoleId=r.Id WHERE u.Id=@actor AND u.Activo=1 AND r.Name='Administrador') THROW 51200,'Acceso denegado.',1;
 SELECT @actual=ISNULL(MAX(Id),0) FROM dbo.AuditoriaGestion WITH(UPDLOCK,HOLDLOCK);
 IF @actual<>@revision THROW 51201,'Otro administrador guardó cambios. Actualice la lista.',1;
 IF @id<1 OR @op NOT IN ('crear','editar','activar','desactivar','recuperar','vincular') THROW 51202,'Revise el código y la operación.',1;
 IF @m NOT IN ('matriculas','asignaciones') SET @b=0;
 SELECT @activo=Activo,@antes=Detalle FROM dbo.ListadoAcademico WHERE Modulo=@m AND Codigo=@id AND Vinculo=@b;
 IF (@alta=1 AND @activo IS NOT NULL) OR (@alta=0 AND @activo IS NULL) OR (@op IN ('activar','desactivar') AND @activo=@on)
 THROW 51203,'El registro ya existe, no existe o ya tiene ese estado.',1;
 IF @op IN ('recuperar','vincular') AND @m NOT IN ('docentes','estudiantes') THROW 51204,'Operación inválida.',1;
 IF @op IN ('crear','editar') AND @m IN ('periodos','grupos','sesiones','docentes','estudiantes') AND
 (ISNULL(LEN(@nombre),0)=0 OR (@m IN ('periodos','grupos') AND LEN(@nombre)>40)) THROW 51205,'Revise el nombre o tema.',1;
 IF @m IN ('docentes','estudiantes')
 BEGIN
  SELECT @rol=Id FROM dbo.AspNetRoles WHERE Name=IIF(@m='docentes','Docente','Estudiante');
  IF @m='estudiantes' AND @op IN ('crear','editar') AND (LEN(@nombre)>100 OR ISNULL(LEN(@apellido),0)=0) THROW 51206,'Indique nombres y apellidos.',1;
  IF @m='docentes' AND LEN(@nombre)>120 THROW 51206,'Nombre demasiado largo.',1;
  IF @alta=1 OR @op='vincular'
  BEGIN
   IF @correo IS NULL OR @huella IS NULL THROW 51207,'Falta el correo institucional.',1;
   SET @cuenta=NEWID();
   SET @usuario=@id;
   IF @op='vincular'
   BEGIN
    IF @m='docentes' SELECT @usuario=UsuarioId FROM dbo.Docentes WHERE Id=@id;
    IF EXISTS(SELECT 1 FROM dbo.AspNetUsers WHERE UsuarioId=@usuario) THROW 51208,'El perfil ya tiene cuenta.',1;
   END
   ELSE
   BEGIN
   IF @m='docentes' SELECT @usuario=ISNULL(MAX(Id),0)+1 FROM dbo.Usuarios WITH(UPDLOCK,HOLDLOCK);
   INSERT dbo.Usuarios(Id,CuentaWindows,Activo) VALUES(@usuario,CONCAT('web-',@cuenta),1);
   IF @m='docentes' INSERT dbo.Docentes(Id,UsuarioId,Activo) VALUES(@id,@usuario,1);
   ELSE INSERT dbo.PerfilesEstudiantes(EstudianteId,Nombres,Apellidos) VALUES(@id,@nombre,@apellido);
   END
   INSERT dbo.AspNetUsers(Id,UserName,Email,EmailConfirmed,SecurityStamp,PhoneNumberConfirmed,TwoFactorEnabled,LockoutEnabled,AccessFailedCount,Activo,UsuarioId)
    VALUES(@cuenta,@correo,@correo,0,NEWID(),0,0,1,0,1,@usuario);
   INSERT dbo.AspNetUserRoles(UserId,RoleId) VALUES(@cuenta,@rol);
  END
  ELSE
  BEGIN
   SET @usuario=@id;
   IF @m='docentes' SELECT @usuario=UsuarioId FROM dbo.Docentes WHERE Id=@id;
   SELECT @cuenta=u.Id FROM dbo.AspNetUsers u WITH(UPDLOCK,HOLDLOCK) JOIN dbo.AspNetUserRoles x ON x.UserId=u.Id
    WHERE u.UsuarioId=@usuario AND x.RoleId=@rol AND u.Id<>@actor AND NOT EXISTS(SELECT 1 FROM dbo.AspNetUserRoles z WHERE z.UserId=u.Id AND z.RoleId<>@rol);
   IF @cuenta IS NULL AND (@op<>'editar' OR EXISTS(SELECT 1 FROM dbo.AspNetUsers WHERE UsuarioId=@usuario)) THROW 51208,'El perfil no tiene una cuenta compatible.',1;
  END
  IF @m='docentes' AND @op IN ('crear','editar')
  BEGIN
   UPDATE dbo.PerfilesDocentes SET Nombre=@nombre WHERE DocenteId=@id;
   IF @@ROWCOUNT=0 INSERT dbo.PerfilesDocentes(DocenteId,Nombre) VALUES(@id,@nombre);
  END
  IF @m='estudiantes' AND @op='editar' UPDATE dbo.PerfilesEstudiantes SET Nombres=@nombre,Apellidos=@apellido WHERE EstudianteId=@id;
  IF @op IN ('activar','desactivar') UPDATE dbo.AspNetUsers SET Activo=@on,SecurityStamp=NEWID() WHERE Id=@cuenta;
  IF @op IN ('crear','recuperar','vincular')
  BEGIN
   DELETE dbo.AccesoTemporal WHERE Cuenta=@cuenta;
   INSERT dbo.AccesoTemporal SELECT Id,@huella,DATEADD(minute,20,SYSUTCDATETIME()),SecurityStamp FROM dbo.AspNetUsers WHERE Id=@cuenta AND Activo=1;
   IF @@ROWCOUNT=0 THROW 51209,'Active primero la cuenta.',1;
  END
  SET @antes=NULL;
 END
 ELSE IF @m IN ('asignaciones','matriculas')
 BEGIN
  IF @op='editar' OR @b<1 THROW 51210,'Para cambiar un vínculo desactívelo y registre otro.',1;
  IF @m='asignaciones'
  BEGIN
   IF @alta=1 INSERT dbo.AsignacionesDocentes(DocenteId,UnidadId,Activa) VALUES(@id,@b,1);
   ELSE UPDATE dbo.AsignacionesDocentes SET Activa=@on WHERE DocenteId=@id AND UnidadId=@b;
  END
  ELSE
  BEGIN
   IF @alta=1 OR @on=1
   BEGIN
    IF NOT EXISTS(SELECT 1 FROM dbo.Grupos g JOIN dbo.AsignacionesDocentes a ON a.DocenteId=g.DocenteId AND a.UnidadId=g.UnidadId AND a.Activa=1
     JOIN dbo.Usuarios u ON u.Id=@b AND u.Activo=1 WHERE g.Id=@id AND NOT EXISTS(SELECT 1 FROM dbo.AspNetUsers au WHERE au.UsuarioId=@b AND au.Activo=0) AND NOT EXISTS(SELECT 1 FROM dbo.PausaAcademica WHERE Modulo='grupos' AND Codigo=@id))
     THROW 51211,'Grupo, asignación o estudiante inactivo.',1;
    IF EXISTS(SELECT 1 FROM dbo.Matriculas m JOIN dbo.Grupos g ON m.GrupoId=g.Id JOIN dbo.Grupos n ON n.Id=@id
     WHERE m.EstudianteId=@b AND m.Activa=1 AND n.PeriodoId=g.PeriodoId AND n.UnidadId=g.UnidadId)
     THROW 51212,'Ya existe matrícula en esa unidad y periodo.',1;
   END
   IF @alta=1 INSERT dbo.Matriculas(GrupoId,EstudianteId,Activa) VALUES(@id,@b,1);
   ELSE UPDATE dbo.Matriculas SET Activa=@on WHERE GrupoId=@id AND EstudianteId=@b;
   SET @antes=NULL;
  END
 END
 ELSE IF @m IN ('grupos','periodos','horarios','sesiones')
 BEGIN
  IF @op IN ('activar','desactivar')
  BEGIN
   IF @m='sesiones'
   BEGIN
    UPDATE dbo.Sesiones SET EstadoRegistro=IIF(@on=1,'Programada','Cerrada') WHERE Id=@id AND EstadoRegistro=IIF(@on=1,'Cerrada','Programada')
     AND NOT EXISTS(SELECT 1 FROM dbo.Asistencias WHERE SesionId=@id);
    IF @@ROWCOUNT=0 THROW 51213,'Sesión protegida.',1;
   END
   IF @on=1 DELETE dbo.PausaAcademica WHERE Modulo=@m AND Codigo=@id;
   ELSE
   BEGIN
    IF (@m='periodos' AND EXISTS(SELECT 1 FROM dbo.Grupos WHERE PeriodoId=@id))
     OR (@m='horarios' AND EXISTS(SELECT 1 FROM dbo.Sesiones WHERE HorarioId=@id))
     OR (@m='grupos' AND (EXISTS(SELECT 1 FROM dbo.Matriculas WHERE GrupoId=@id AND Activa=1) OR EXISTS(SELECT 1 FROM dbo.DiasClase WHERE GrupoId=@id)))
     THROW 51214,'Hay registros dependientes. No se puede desactivar.',1;
    INSERT dbo.PausaAcademica VALUES(@m,@id);
   END
  END
  ELSE IF @m='periodos'
  BEGIN
   IF @fecha IS NULL OR YEAR(@fecha) NOT BETWEEN 1900 AND 9998 THROW 51215,'Fecha inválida.',1;
   IF @alta=1 INSERT dbo.PeriodosAcademicos(Id,Nombre,Inicio) VALUES(@id,@nombre,@fecha);
   ELSE UPDATE dbo.PeriodosAcademicos SET Nombre=@nombre,Inicio=@fecha WHERE Id=@id;
  END
  ELSE IF @m='horarios'
  BEGIN
   IF @inicio IS NULL OR @fin IS NULL OR @inicio>=@fin OR EXISTS(SELECT 1 FROM dbo.Sesiones WHERE HorarioId=@id)
    THROW 51216,'Revise las horas o cree otro horario si ya está en uso.',1;
   IF @alta=1 INSERT dbo.Horarios(Id,Inicio,Fin) VALUES(@id,@inicio,@fin);
   ELSE UPDATE dbo.Horarios SET Inicio=@inicio,Fin=@fin WHERE Id=@id;
  END
  ELSE IF @m='grupos'
  BEGIN
   IF EXISTS(SELECT 1 FROM dbo.PausaAcademica WHERE Modulo='periodos' AND Codigo=@periodo)
    OR NOT EXISTS(SELECT 1 FROM dbo.AsignacionesDocentes WHERE DocenteId=@docente AND UnidadId=@unidad AND Activa=1)
    THROW 51217,'Periodo o asignación no disponible.',1;
   IF EXISTS(SELECT 1 FROM dbo.Grupos WHERE PeriodoId=@periodo AND UnidadId=@unidad AND Nombre=@nombre AND Id<>@id)
    THROW 51218,'Sección repetida.',1;
   IF @alta=1 INSERT dbo.Grupos(Id,Nombre,ProgramaId,PeriodoId,DocenteId,UnidadId) VALUES(@id,@nombre,@programa,@periodo,@docente,@unidad);
   ELSE
   BEGIN
    IF (EXISTS(SELECT 1 FROM dbo.Matriculas WHERE GrupoId=@id) OR EXISTS(SELECT 1 FROM dbo.DiasClase WHERE GrupoId=@id))
     AND EXISTS(SELECT 1 FROM dbo.Grupos WHERE Id=@id AND (PeriodoId<>@periodo OR ProgramaId<>@programa OR UnidadId<>@unidad OR DocenteId<>@docente))
     THROW 51219,'Solo puede renombrar este grupo.',1;
    UPDATE dbo.Grupos SET Nombre=@nombre,ProgramaId=@programa,PeriodoId=@periodo,DocenteId=@docente,UnidadId=@unidad WHERE Id=@id;
   END
  END
  ELSE IF @alta=0
  BEGIN
   UPDATE dbo.Sesiones SET Tema=@nombre WHERE Id=@id AND EstadoRegistro='Programada' AND NOT EXISTS(SELECT 1 FROM dbo.Asistencias WHERE SesionId=@id);
   IF @@ROWCOUNT=0 THROW 51213,'Sesión protegida.',1;
  END
  ELSE
  BEGIN
   SELECT @periodo=g.PeriodoId,@base=p.Inicio FROM dbo.Grupos g JOIN dbo.PeriodosAcademicos p ON p.Id=g.PeriodoId
    JOIN dbo.AsignacionesDocentes a ON a.DocenteId=g.DocenteId AND a.UnidadId=g.UnidadId AND a.Activa=1 WHERE g.Id=@grupo;
   IF @base IS NULL OR @fecha IS NULL OR DATEDIFF(day,@base,@fecha) NOT BETWEEN 0 AND 104 OR
    EXISTS(SELECT 1 FROM dbo.PausaAcademica WHERE (Modulo='grupos' AND Codigo=@grupo) OR (Modulo='horarios' AND Codigo=@horario))
    THROW 51220,'Grupo u horario inactivo o fecha fuera de las 15 semanas.',1;
   SET @semana=1+DATEDIFF(day,@base,@fecha)/7;
   SELECT @dia=Id FROM dbo.DiasClase WHERE GrupoId=@grupo AND Fecha=@fecha;
   IF @dia IS NULL
   BEGIN
    SELECT @pos=MIN(n) FROM (VALUES(1),(2),(3)) v(n) WHERE NOT EXISTS(SELECT 1 FROM dbo.DiasClase WHERE GrupoId=@grupo AND Semana=@semana AND Posicion=n);
    IF @pos IS NULL THROW 51221,'Máximo tres fechas por semana.',1;
    SELECT @dia=ISNULL(MAX(Id),0)+1 FROM dbo.DiasClase WITH(UPDLOCK,HOLDLOCK);
    INSERT dbo.DiasClase(Id,GrupoId,PeriodoId,InicioPeriodo,Fecha,Semana,Posicion) VALUES(@dia,@grupo,@periodo,@base,@fecha,@semana,@pos);
   END
   INSERT dbo.Sesiones(Id,DiaId,HorarioId,Tema) VALUES(@id,@dia,@horario,@nombre);
  END
 END
 ELSE THROW 51222,'Módulo inválido.',1;
 IF (@m='sesiones' OR @m='matriculas') AND (@alta=1 OR @on=1) AND EXISTS(
  SELECT 1 FROM dbo.Sesiones s JOIN dbo.DiasClase d ON s.DiaId=d.Id JOIN dbo.Grupos g ON g.Id=d.GrupoId JOIN dbo.Horarios h ON h.Id=s.HorarioId
  JOIN dbo.DiasClase e ON d.Fecha=e.Fecha JOIN dbo.Sesiones t ON t.DiaId=e.Id AND t.Id<>s.Id
  JOIN dbo.Horarios k ON k.Id=t.HorarioId AND k.Inicio<h.Fin AND h.Inicio<k.Fin JOIN dbo.Grupos f ON f.Id=e.GrupoId
  WHERE s.EstadoRegistro<>'Cerrada' AND t.EstadoRegistro<>'Cerrada' AND
   ((@m='sesiones' AND s.Id=@id) OR (@m='matriculas' AND g.Id=@id)) AND
   ((@m='sesiones' AND g.DocenteId=f.DocenteId) OR EXISTS(SELECT 1 FROM dbo.Matriculas x JOIN dbo.Matriculas y ON x.EstudianteId=y.EstudianteId
    WHERE x.GrupoId=g.Id AND y.GrupoId=f.Id AND x.Activa=1 AND y.Activa=1 AND (@m='sesiones' OR x.EstudianteId=@b))))
 THROW 51223,'Cruce de horario del docente o estudiante.',1;
 INSERT dbo.AuditoriaGestion(Actor,Modulo,Recurso,Antes,Despues) VALUES(@actor,@m,CONCAT(@id,'/',@b),@antes,@op);
 COMMIT;
END
GO
CREATE OR ALTER PROCEDURE dbo.Canjear @huella binary(32),@hash nvarchar(256)
AS
BEGIN
 SET XACT_ABORT ON;
 BEGIN TRAN;
 DECLARE @id nvarchar(128),@sello nvarchar(128);
 SELECT @id=Cuenta,@sello=Sello FROM dbo.AccesoTemporal WITH(UPDLOCK,HOLDLOCK) WHERE Huella=@huella AND Vence>SYSUTCDATETIME();
 UPDATE dbo.AspNetUsers SET PasswordHash=@hash,SecurityStamp=NEWID(),AccessFailedCount=0,LockoutEndDateUtc=NULL
 WHERE Id=@id AND Activo=1 AND SecurityStamp=@sello AND NOT EXISTS(SELECT 1 FROM dbo.AspNetUserRoles x JOIN dbo.AspNetRoles r ON r.Id=x.RoleId WHERE x.UserId=@id AND r.Name='Administrador');
 IF @@ROWCOUNT<>1 THROW 51224,'Código inválido o vencido.',1;
 DELETE dbo.AccesoTemporal WHERE Cuenta=@id;
 INSERT dbo.AuditoriaGestion(Actor,Modulo,Recurso,Despues) VALUES(@id,'cuentas',@id,'restablecer');
 COMMIT;
END
GO
CREATE OR ALTER PROCEDURE dbo.CodigoVigente @huella binary(32)
AS
 SELECT COUNT(*) FROM dbo.AccesoTemporal t JOIN dbo.AspNetUsers u ON u.Id=t.Cuenta
 WHERE t.Huella=@huella AND t.Vence>SYSUTCDATETIME() AND u.Activo=1 AND u.SecurityStamp=t.Sello;
GO
GRANT EXECUTE ON dbo.CodigoVigente TO AuraWeb;
GRANT SELECT ON dbo.ListadoAcademico TO AuraWeb;
GRANT SELECT ON dbo.RevisionAcademica TO AuraWeb;
GRANT EXECUTE ON dbo.Administrar TO AuraWeb;
GRANT EXECUTE ON dbo.Canjear TO AuraWeb;
COMMIT;



