SET NOCOUNT ON;
IF (SELECT COUNT(*) FROM sys.tables WHERE schema_id=SCHEMA_ID('dbo') AND name IN
('Usuarios','Docentes','UnidadesDidacticas','AsignacionesDocentes','AspNetUsers','AspNetRoles','AspNetUserRoles','AspNetUserClaims','AspNetUserLogins','PerfilesDocentes','Programas','PeriodosAcademicos','Grupos','Horarios','DiasClase','Sesiones','Matriculas','ResumenSesion','PerfilesEstudiantes','ReportesAcademicos','Asistencias','AuditoriaAsistencias','JustificacionesFUT','AdjuntosFUT','NotificacionesDocentes','AuditoriaGestion','PausaAcademica','AccesoTemporal'))<>28 THROW 51700,'Esquema incompleto',1;
IF (SELECT COUNT(*) FROM sys.views WHERE schema_id=SCHEMA_ID('dbo') AND name IN ('AlumnoTitular','AlumnoCursos','AlumnoSesiones','ActorFUT','BandejaFUT','DocumentosFUT','FaltasFUT','ListadoAcademico','RevisionAcademica','PanelGestion'))<>10 THROW 51701,'Vistas incompletas',1;
IF (SELECT COUNT(*) FROM sys.procedures WHERE schema_id=SCHEMA_ID('dbo') AND name IN ('GuardarAsistencias','MandarReporte','TramitarFUT','GuardarGestion','Administrar','Canjear','CodigoVigente'))<>7 THROW 51702,'Procedimientos incompletos',1;
IF EXISTS(SELECT 1 FROM sys.foreign_keys WHERE is_disabled=1 OR is_not_trusted=1) OR EXISTS(SELECT 1 FROM sys.check_constraints WHERE is_disabled=1 OR is_not_trusted=1)
 OR EXISTS(SELECT 1 FROM sys.indexes WHERE is_disabled=1) OR NOT EXISTS(SELECT 1 FROM sys.indexes WHERE name='UX_FutActual' AND is_unique=1)
 OR NOT EXISTS(SELECT 1 FROM sys.foreign_keys WHERE name='FK_Matriculas_Perfil') THROW 51703,'Revise claves y restricciones',1;
IF DATABASE_PRINCIPAL_ID('AuraWeb') IS NULL THROW 51704,'Falta AuraWeb',1;
SELECT (SELECT COUNT(*) FROM sys.tables) Tablas,(SELECT COUNT(*) FROM sys.views) Vistas,(SELECT COUNT(*) FROM sys.procedures) Procedimientos,
(SELECT COUNT(*) FROM sys.foreign_keys) Relaciones,(SELECT COUNT(*) FROM sys.indexes WHERE index_id>0 AND OBJECTPROPERTY(object_id,'IsUserTable')=1) Indices,(SELECT COUNT(*) FROM sys.check_constraints) Restricciones;


