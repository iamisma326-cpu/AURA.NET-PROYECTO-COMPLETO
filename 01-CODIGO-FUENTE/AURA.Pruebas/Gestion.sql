IF DB_NAME() NOT LIKE 'AuraEnsayo[_]%' AND DB_NAME()<>'AURA_QA1712' THROW 51110,'Solo QA',1;
SET XACT_ABORT ON;
BEGIN TRAN;
DECLARE @a nvarchar(128),@u nvarchar(256),@stamp nvarchar(max),@n bigint=(SELECT COUNT_BIG(*) FROM dbo.AuditoriaGestion);
SELECT TOP 1 @a=u.Id FROM dbo.AspNetUsers u JOIN dbo.AspNetUserRoles x ON x.UserId=u.Id JOIN dbo.AspNetRoles r ON r.Id=x.RoleId WHERE r.Name='Administrador' AND u.Activo=1;
SELECT TOP 1 @u=u.UserName,@stamp=u.SecurityStamp FROM dbo.AspNetUsers u JOIN dbo.AspNetUserRoles x ON x.UserId=u.Id JOIN dbo.AspNetRoles r ON r.Id=x.RoleId WHERE r.Name='Docente' AND u.Activo=1;
CREATE USER QAWeb WITHOUT LOGIN;
ALTER ROLE AuraWeb ADD MEMBER QAWeb;
EXECUTE AS USER='QAWeb';
IF HAS_PERMS_BY_NAME('dbo.Asistencias','OBJECT','DELETE')=1 THROW 51111,'Permisos excesivos',1;
EXEC dbo.GuardarGestion @a,'cuentas',0,@u,0;
IF NOT EXISTS(SELECT 1 FROM dbo.AspNetUsers WHERE UserName=@u AND Activo=0 AND SecurityStamp<>@stamp) THROW 51112,'Sesion',1;
EXEC dbo.GuardarGestion @a,'cuentas',0,@u,1;
EXEC dbo.GuardarGestion @a,'unidades',999999,'Unidad QA',0;
EXEC dbo.GuardarGestion @a,'unidades',999999,'Unidad QA editada',1;
REVERT;
IF (SELECT COUNT_BIG(*) FROM dbo.AuditoriaGestion)<>@n+4 THROW 51113,'Auditoria',1;
ROLLBACK;
PRINT 'OK cuenta, sello, unidad, auditoria y permisos';
GO
BEGIN TRY
 BEGIN TRAN;
 DECLARE @actor nvarchar(128),@nombre nvarchar(256);
 SELECT TOP 1 @actor=u.Id,@nombre=u.UserName FROM dbo.AspNetUsers u JOIN dbo.AspNetUserRoles x ON x.UserId=u.Id JOIN dbo.AspNetRoles r ON r.Id=x.RoleId WHERE r.Name='Administrador' AND u.Activo=1;
 EXEC dbo.GuardarGestion @actor,'cuentas',0,@nombre,0;
 THROW 51114,'Permitio autodesactivacion',1;
END TRY
BEGIN CATCH
 IF @@TRANCOUNT>0 ROLLBACK;
 IF ERROR_NUMBER()<>51002 THROW;
 PRINT 'OK administrador protegido';
END CATCH
