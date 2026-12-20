SET QUOTED_IDENTIFIER ON;
SET XACT_ABORT ON;
IF DB_NAME() <> 'BD_AURA' THROW 50001, 'Base incorrecta', 1;
BEGIN TRANSACTION;
IF OBJECT_ID('dbo.AspNetUsers') IS NULL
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
 INSERT dbo.AspNetRoles VALUES (NEWID(),'Administrador'),(NEWID(),'Docente'),(NEWID(),'Estudiante');
END;
IF (SELECT COUNT(*) FROM dbo.AspNetRoles WHERE Name IN ('Administrador','Docente','Estudiante')) <> 3
 OR COL_LENGTH('dbo.AspNetUsers','UsuarioId') IS NULL
 OR OBJECT_ID('dbo.AspNetUserRoles') IS NULL OR OBJECT_ID('dbo.AspNetUserClaims') IS NULL
 OR OBJECT_ID('dbo.AspNetUserLogins') IS NULL THROW 50002, 'Esquema Identity incompleto', 1;
COMMIT;
SELECT name FROM sys.tables ORDER BY name;

