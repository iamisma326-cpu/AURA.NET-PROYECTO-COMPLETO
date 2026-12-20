SET XACT_ABORT ON;
BEGIN TRAN;
IF OBJECT_ID('dbo.AuditoriaGestion') IS NULL
 CREATE TABLE dbo.AuditoriaGestion(Id bigint IDENTITY PRIMARY KEY, Fecha datetime2 DEFAULT SYSUTCDATETIME(),
 Actor nvarchar(128) NOT NULL, Modulo varchar(12) NOT NULL, Recurso nvarchar(256) NOT NULL,
 Antes nvarchar(150), Despues nvarchar(150) NOT NULL);
GO
CREATE OR ALTER PROCEDURE dbo.GuardarGestion
 @actor nvarchar(128), @modulo varchar(12), @id int, @valor nvarchar(256), @estado bit
AS
BEGIN
 SET NOCOUNT ON;
 SET XACT_ABORT ON;
 BEGIN TRAN;
 IF NOT EXISTS(SELECT 1 FROM dbo.AspNetUsers u WITH(HOLDLOCK)
 JOIN dbo.AspNetUserRoles x ON x.UserId=u.Id JOIN dbo.AspNetRoles r ON r.Id=x.RoleId
 WHERE u.Id=@actor AND u.Activo=1 AND r.Name='Administrador') THROW 51000,'Acceso denegado',1;
 DECLARE @antes nvarchar(150), @clave nvarchar(256)=CONVERT(nvarchar(12),@id), @nuevo nvarchar(150)=@valor;
 IF @valor IS NULL OR LEN(LTRIM(@valor))=0 THROW 51001,'Valor requerido',1;
 IF @modulo='cuentas'
 BEGIN
  SET @clave=NULL;
  SELECT @clave=Id,@antes=CONVERT(char(1),Activo) FROM dbo.AspNetUsers WITH(UPDLOCK,HOLDLOCK)
   WHERE UserName=@valor AND Id<>@actor AND Activo<>@estado;
  IF @clave IS NULL OR EXISTS(SELECT 1 FROM dbo.AspNetUserRoles x JOIN dbo.AspNetRoles r ON r.Id=x.RoleId
    WHERE x.UserId=@clave AND r.Name='Administrador') THROW 51002,'Cuenta no modificable',1;
  UPDATE dbo.AspNetUsers SET Activo=@estado,SecurityStamp=CONVERT(nvarchar(36),NEWID()) WHERE Id=@clave;
  SET @nuevo=CONVERT(char(1),@estado);
 END
 ELSE
 BEGIN
  IF @id IS NULL OR @id<1 OR DATALENGTH(@valor)>300 THROW 51003,'Datos invalidos',1;
  IF @modulo='programas'
  BEGIN
   SELECT @antes=Nombre FROM dbo.Programas WITH(UPDLOCK,HOLDLOCK) WHERE Id=@id;
   IF (@antes IS NULL AND @estado=1) OR (@antes IS NOT NULL AND @estado=0) THROW 51005,'Revise el codigo y la operacion',1;
   IF @antes IS NULL INSERT dbo.Programas(Id,Nombre) VALUES(@id,@valor);
   ELSE UPDATE dbo.Programas SET Nombre=@valor WHERE Id=@id;
  END
  ELSE IF @modulo='unidades'
  BEGIN
   SELECT @antes=Nombre FROM dbo.UnidadesDidacticas WITH(UPDLOCK,HOLDLOCK) WHERE Id=@id;
   IF (@antes IS NULL AND @estado=1) OR (@antes IS NOT NULL AND @estado=0) THROW 51005,'Revise el codigo y la operacion',1;
   IF @antes IS NULL INSERT dbo.UnidadesDidacticas(Id,Nombre) VALUES(@id,@valor);
   ELSE UPDATE dbo.UnidadesDidacticas SET Nombre=@valor WHERE Id=@id;
  END
  ELSE THROW 51004,'Modulo invalido',1;
 END
 INSERT dbo.AuditoriaGestion(Actor,Modulo,Recurso,Antes,Despues) VALUES(@actor,@modulo,@clave,@antes,@nuevo);
 COMMIT;
END
GO
IF DATABASE_PRINCIPAL_ID('AuraWeb') IS NULL CREATE ROLE AuraWeb;
GRANT EXECUTE ON dbo.GuardarGestion TO AuraWeb;
COMMIT;

