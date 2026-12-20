SET XACT_ABORT ON;
IF DB_NAME()<>'BD_AURA' OR OBJECT_ID('dbo.AspNetUsers') IS NULL THROW 50100,'Se requiere Identity en BD_AURA',1;
BEGIN TRAN;
IF OBJECT_ID('dbo.PeriodosAcademicos') IS NULL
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
IF (SELECT COUNT(*) FROM sys.tables WHERE schema_id=SCHEMA_ID('dbo') AND name IN
 ('PerfilesDocentes','Programas','PeriodosAcademicos','Grupos','Horarios','DiasClase','Sesiones','Matriculas','ResumenSesion'))<>9
 THROW 50101,'Esquema incompleto',1;
COMMIT;
