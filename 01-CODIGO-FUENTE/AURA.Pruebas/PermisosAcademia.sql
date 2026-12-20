SET XACT_ABORT ON;
IF DB_NAME()<>'AURA_AdminQA' THROW 51500,'Solo en QA',1;
BEGIN TRAN;
DECLARE @actor nvarchar(128),@rev bigint;
SELECT TOP 1 @actor=u.Id FROM dbo.AspNetUsers u JOIN dbo.AspNetUserRoles x ON x.UserId=u.Id JOIN dbo.AspNetRoles r ON r.Id=x.RoleId
WHERE r.Name='Administrador' AND u.Activo=1;
CREATE USER VerificacionAcademia WITHOUT LOGIN;
ALTER ROLE AuraWeb ADD MEMBER VerificacionAcademia;
EXECUTE AS USER='VerificacionAcademia';
IF HAS_PERMS_BY_NAME('dbo.Asistencias','OBJECT','DELETE')=1 OR HAS_PERMS_BY_NAME('dbo.AspNetUserRoles','OBJECT','INSERT')=1
 OR HAS_PERMS_BY_NAME('dbo.AccesoTemporal','OBJECT','SELECT')=1 OR HAS_PERMS_BY_NAME('dbo.Grupos','OBJECT','UPDATE')=1
 THROW 51501,'Acceso directo excesivo',1;
SELECT @rev=Revision FROM dbo.RevisionAcademica;
EXEC dbo.Administrar @actor,@rev,'periodos','crear',773311,@nombre='Verificacion de permisos',@fecha='20310101';
IF NOT EXISTS(SELECT 1 FROM dbo.ListadoAcademico WHERE Modulo='periodos' AND Codigo=773311 AND Activo=1)
 THROW 51502,'Falta el periodo',1;
REVERT;
ROLLBACK;
PRINT 'OK permisos de administración';
DBCC CHECKDB WITH NO_INFOMSGS;
IF EXISTS(SELECT 1 FROM sys.foreign_keys WHERE is_disabled=1 OR is_not_trusted=1) THROW 51503,'FK no confiable',1;
PRINT 'OK integridad';
