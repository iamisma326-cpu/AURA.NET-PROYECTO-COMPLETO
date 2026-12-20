SET XACT_ABORT ON;
IF DB_NAME()<>'BD_AURA' THROW 50102,'Base incorrecta',1;
BEGIN TRAN;
IF NOT EXISTS(SELECT 1 FROM dbo.AsignacionesDocentes WHERE DocenteId=1 AND UnidadId=101)
 OR NOT EXISTS(SELECT 1 FROM dbo.AsignacionesDocentes WHERE DocenteId=2 AND UnidadId=202)
 THROW 50103,'Se requieren las dos asignaciones ficticias',1;
IF NOT EXISTS(SELECT 1 FROM dbo.Programas WHERE Id=1)
 INSERT dbo.Programas VALUES(1,N'Desarrollo de Sistemas de Información');
IF NOT EXISTS(SELECT 1 FROM dbo.PeriodosAcademicos WHERE Id=1)
 INSERT dbo.PeriodosAcademicos VALUES(1,'2026-II','20260907');
INSERT dbo.PerfilesDocentes SELECT * FROM (VALUES(1,N'Lucía Ramos'),(2,N'Mateo Vega')) v(id,nombre)
 WHERE NOT EXISTS(SELECT 1 FROM dbo.PerfilesDocentes WHERE DocenteId=v.id);
INSERT dbo.Grupos SELECT * FROM (VALUES(1,'I-A',1,1,1,101),(2,'III-B',1,1,2,202)) v(id,n,p,t,d,u)
 WHERE NOT EXISTS(SELECT 1 FROM dbo.Grupos WHERE Id=v.id);
INSERT dbo.Horarios SELECT * FROM (VALUES(1,'08:00','09:30'),(2,'10:00','11:30'),(3,'14:00','15:30')) v(id,i,f)
 WHERE NOT EXISTS(SELECT 1 FROM dbo.Horarios WHERE Id=v.id);
INSERT dbo.DiasClase SELECT id,g,1,'20260907',f,s,p FROM (VALUES
 (11,1,'20260907',1,1),(12,1,'20260909',1,2),(13,1,'20260911',1,3),(14,1,'20261214',15,1),
 (21,2,'20260908',1,1),(22,2,'20261215',15,1)) v(id,g,f,s,p)
 WHERE NOT EXISTS(SELECT 1 FROM dbo.DiasClase WHERE Id=v.id);
INSERT dbo.Sesiones(Id,DiaId,HorarioId,Tema) SELECT * FROM (VALUES
 (111,11,1,N'Algoritmos y secuencias'),(112,11,2,N'Laboratorio de algoritmos'),
 (113,12,1,N'Variables y tipos'),(114,13,1,N'Operadores'),(115,14,2,N'Proyecto final'),
 (211,21,3,N'Modelo relacional'),(212,22,3,N'Consultas SQL')) v(id,d,h,t)
 WHERE NOT EXISTS(SELECT 1 FROM dbo.Sesiones WHERE Id=v.id);
COMMIT;
SELECT COUNT(*) AS Sesiones FROM dbo.Sesiones;

