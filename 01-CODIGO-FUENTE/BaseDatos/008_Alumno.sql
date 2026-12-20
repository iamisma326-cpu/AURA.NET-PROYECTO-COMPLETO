SET XACT_ABORT ON;
IF DB_NAME()<>'BD_AURA' OR OBJECT_ID('dbo.ReportesAcademicos') IS NULL THROW 50420,'Se requiere BD_AURA 4.1',1;
BEGIN TRAN;
GO
-- La clave de sesión se fija desde la identidad autenticada antes de reducir permisos.
CREATE OR ALTER VIEW dbo.AlumnoTitular AS
 SELECT p.EstudianteId,p.Nombres,p.Apellidos
 FROM dbo.AspNetUsers c
 JOIN dbo.AspNetUserRoles ur ON ur.UserId=c.Id
 JOIN dbo.AspNetRoles r ON r.Id=ur.RoleId AND r.Name='Estudiante'
 JOIN dbo.Usuarios u ON u.Id=c.UsuarioId AND u.Activo=1
 JOIN dbo.PerfilesEstudiantes p ON p.EstudianteId=u.Id
 WHERE c.Id=CONVERT(nvarchar(128),SESSION_CONTEXT(N'AuraCuenta'))
   AND c.Activo=1 AND (c.LockoutEndDateUtc IS NULL OR c.LockoutEndDateUtc<=SYSUTCDATETIME());
GO
CREATE OR ALTER VIEW dbo.AlumnoCursos AS
 SELECT p.EstudianteId,g.Id GrupoId,g.Nombre Grupo,pr.Nombre Programa,t.Nombre Periodo,t.Inicio,
        ud.Nombre Unidad,ud.Id UnidadId,COALESCE(pd.Nombre,N'Docente asignado') Docente
 FROM dbo.AlumnoTitular p
 JOIN dbo.Matriculas m ON m.EstudianteId=p.EstudianteId AND m.Activa=1
 JOIN dbo.Grupos g ON g.Id=m.GrupoId
 JOIN dbo.Programas pr ON pr.Id=g.ProgramaId
 JOIN dbo.PeriodosAcademicos t ON t.Id=g.PeriodoId
 JOIN dbo.UnidadesDidacticas ud ON ud.Id=g.UnidadId
 JOIN dbo.AsignacionesDocentes ad ON ad.DocenteId=g.DocenteId AND ad.UnidadId=g.UnidadId AND ad.Activa=1
 JOIN dbo.Docentes d ON d.Id=g.DocenteId AND d.Activo=1
 JOIN dbo.Usuarios u ON u.Id=d.UsuarioId AND u.Activo=1
 LEFT JOIN dbo.PerfilesDocentes pd ON pd.DocenteId=d.Id;
GO
CREATE OR ALTER VIEW dbo.AlumnoSesiones AS
 SELECT c.GrupoId,s.Id SesionId,d.Semana,d.Fecha,h.Inicio,h.Fin,s.Tema,a.Estado
 FROM dbo.AlumnoCursos c
 JOIN dbo.DiasClase d ON d.GrupoId=c.GrupoId
 JOIN dbo.Sesiones s ON s.DiaId=d.Id
 JOIN dbo.Horarios h ON h.Id=s.HorarioId
 LEFT JOIN dbo.Asistencias a ON a.SesionId=s.Id AND a.GrupoId=c.GrupoId AND a.EstudianteId=c.EstudianteId;
GO
IF USER_ID('AuraAlumno') IS NULL CREATE USER AuraAlumno WITHOUT LOGIN;
GRANT SELECT (Nombres,Apellidos) ON dbo.AlumnoTitular TO AuraAlumno;
GRANT SELECT (GrupoId,Grupo,Programa,Periodo,Inicio,Unidad,UnidadId,Docente) ON dbo.AlumnoCursos TO AuraAlumno;
GRANT SELECT ON dbo.AlumnoSesiones TO AuraAlumno;
COMMIT;
