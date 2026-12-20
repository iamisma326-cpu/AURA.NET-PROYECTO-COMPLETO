SET XACT_ABORT ON;
SET QUOTED_IDENTIFIER ON;
IF DB_NAME()<>'BD_AURA' THROW 50105,'Base incorrecta',1;
BEGIN TRAN;
IF NOT EXISTS(SELECT 1 FROM dbo.Grupos WHERE Id=1 AND DocenteId=1 AND UnidadId=101 AND Nombre='I-A')
 OR NOT EXISTS(SELECT 1 FROM dbo.Grupos WHERE Id=2 AND DocenteId=2 AND UnidadId=202 AND Nombre='III-B')
 THROW 50106,'Se requieren los grupos de prueba de la etapa 1.2',1;
DECLARE @demo TABLE(id int PRIMARY KEY, nombres nvarchar(100), apellidos nvarchar(120), dni varchar(8), grupo int, activa bit);
INSERT @demo VALUES
(9101,N'Alma',N'Campos Rojas','00123456',1,1),
(9102,N'Bruno',N'Vega Silva',NULL,1,1),
(9103,N'Celia',N'Ortiz Prado','00003103',1,0),
(9104,N'Diego',N'Salas Luna','00003104',1,1),
(9201,N'Elena',N'Torres Vidal','00234567',2,1),
(9202,N'Fabio',N'Paz Flores',NULL,2,1),
(9203,N'Gloria',N'León Soto','00003203',2,1),
(9204,N'Hugo',N'Ríos Cruz','00003204',2,0);
IF EXISTS(SELECT 1 FROM @demo d JOIN dbo.Usuarios u ON u.Id=d.id
          WHERE u.CuentaWindows<>CONCAT('AURA-FICTICIO\alumno',d.id))
 THROW 50107,'Identificador de usuario ya ocupado',1;
-- La FK original requiere Usuarios. Ninguna fila habilita acceso ni crea cuentas Identity.
INSERT dbo.Usuarios(Id,CuentaWindows,Activo)
 SELECT id,CONCAT('AURA-FICTICIO\alumno',id),0 FROM @demo d
 WHERE NOT EXISTS(SELECT 1 FROM dbo.Usuarios WHERE Id=d.id);
INSERT dbo.PerfilesEstudiantes(EstudianteId,Nombres,Apellidos,DNI)
 SELECT id,nombres,apellidos,dni FROM @demo d
 WHERE NOT EXISTS(SELECT 1 FROM dbo.PerfilesEstudiantes WHERE EstudianteId=d.id);
IF EXISTS(SELECT id,nombres,apellidos,dni FROM @demo EXCEPT SELECT EstudianteId,Nombres,Apellidos,DNI FROM dbo.PerfilesEstudiantes)
 THROW 50108,'Conflicto con perfiles existentes',1;
INSERT dbo.Matriculas(GrupoId,EstudianteId,Activa)
 SELECT grupo,id,activa FROM @demo d
 WHERE NOT EXISTS(SELECT 1 FROM dbo.Matriculas WHERE GrupoId=d.grupo AND EstudianteId=d.id);
COMMIT;
SELECT GrupoId,Activa,COUNT(*) AS Cantidad FROM dbo.Matriculas GROUP BY GrupoId,Activa;

