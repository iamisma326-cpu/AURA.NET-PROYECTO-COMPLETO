using System;
using System.Data.SqlClient;
using System.IO;
using System.Linq;
using System.Security.Principal;
using AURA.Datos;
using AURA.Negocio;

namespace AURA.Pruebas
{
    internal static class Program
    {
        private static string BasePrueba = "BD_AURA";
        private static string Conexion => @"Data Source=(localdb)\MSSQLLocalDB;Initial Catalog=" + BasePrueba + ";Integrated Security=True;Connect Timeout=5";

        private static int Main(string[] args)
        {
            try
            {
                if (args.Length == 1 && args[0] == "--alumnos") return Cuentas.Alumnos(Conexion);
                if (args.Length == 1 && args[0] == "--crear") return Cuentas.Crear(Conexion);
                if (args.Length == 2 && args[0] == "--ensayo")
                {
                    if (!System.Text.RegularExpressions.Regex.IsMatch(args[1], @"\AAuraEnsayo_[0-9a-f]{32}\z"))
                        throw new ArgumentException("Nombre de ensayo inválido");
                    BasePrueba = args[1];
                    args = new string[0];
                }
                var cuentaUno = args.Length > 0 ? args[0] : WindowsIdentity.GetCurrent().Name;
                var cuentaDos = args.Length > 1 ? args[1] : @"AURA-FICTICIO\docente2";
                var traza = new StringWriter();
                var acceso = new ConsultaDocente(new UnidadesSql(Conexion));
                var consulta = new ConsultaDocente(new UnidadesSql(Conexion, traza));

                using (var conexion = new SqlConnection(Conexion))
                {
                    conexion.Open();
                    Exigir(conexion.Database == BasePrueba, "Conexión con " + BasePrueba);
                    Console.WriteLine("SQL Server: " + conexion.ServerVersion);
                }

                var uno = acceso.Autorizar(Actor(cuentaUno));
                var dos = acceso.Autorizar(Actor(cuentaDos));
                Exigir(uno == 1 && dos == 2, "Dos cuentas Windows se resuelven a docentes distintos");
                Exigir(!acceso.Autorizar(Actor("AURA-FICTICIO\\desconocido")).HasValue, "Cuenta sin perfil rechazada");
                Exigir(!acceso.Autorizar(new GenericPrincipal(new GenericIdentity(""), null)).HasValue, "Identidad no autenticada rechazada");
                Exigir(consulta.Listar(uno.Value).Select(u => u.Id).SequenceEqual(new[] { 101 }), "Docente 1 ve solo su unidad");
                Exigir(consulta.Listar(dos.Value).Select(u => u.Id).SequenceEqual(new[] { 202 }), "Docente 2 ve solo su unidad");
                Exigir(consulta.Buscar(uno.Value, 101)?.Id == 101 && consulta.Buscar(dos.Value, 202)?.Id == 202,
                    "Ambos docentes pueden consultar su propia unidad");
                Exigir(consulta.Buscar(uno.Value, 202) == null && consulta.Buscar(dos.Value, 101) == null,
                    "Detalle cruzado rechazado en ambos sentidos");
                Exigir(DemoTransaccion.Probar(Conexion, "AURA O'Connor") == "AURA O'Connor",
                    "ADO.NET conserva el parámetro y revierte la transacción");

                var sql = traza.ToString();
                Exigir(sql.Contains("JOIN") && sql.Contains("@p0") && sql.Contains("[dbo].[AsignacionesDocentes]"),
                    "LINQ to SQL produjo una consulta parametrizada con JOIN");
                Console.WriteLine("\nSQL generado (consultas académicas):\n" + sql);
                var medianoche = new DateTimeOffset(2026, 12, 14, 5, 0, 0, TimeSpan.Zero);
                Exigir(RelojLima.Fecha(medianoche.AddSeconds(-1)).Day == 13 &&
                       RelojLima.Fecha(medianoche).Day == 14, "Cambio de HOY en Lima a las 05:00 UTC");
                var agenda = new UnidadesSql(Conexion, traza);
                Exigir(!agenda.LeerCalendario(1, 202).Clases.Any() &&
                       !agenda.LeerCalendario(2, 101).Cursos.Any(), "Filtro SQL cruzado de calendario");
                var clases = agenda.LeerCalendario(1, 101).Clases;
                Exigir(clases.Count == 5 && clases.Where(c => c.Semana == 1).Select(c => c.Fecha).Distinct().Count() == 3,
                       "Tres fechas distintas y cinco sesiones del curso");
                Exigir(traza.ToString().Contains("[dbo].[Sesiones]") && traza.ToString().Contains("[dbo].[DiasClase]"),
                       "Calendario mediante LINQ to SQL");
                using (var db = new SqlConnection(Conexion))
                {
                    db.Open();
                    using (var tx = db.BeginTransaction())
                    {
                        try
                        {
                            new SqlCommand("INSERT dbo.DiasClase VALUES(-99,1,1,'20260907','20260912',1,4)", db, tx).ExecuteNonQuery();
                            Exigir(false, "Se admitió una cuarta fecha");
                        }
                        catch (SqlException error) when (error.Number == 547)
                        {
                            Exigir(true, "SQL rechaza la cuarta fecha semanal");
                        }
                        finally { tx.Rollback(); }
                    }
                }
                var lista = agenda.LeerNomina(1, 101, 1, 1, 11, 111, null);
                Exigir(lista.Count == 4 && lista.Count(a => a.Activa) == 3 && lista.All(a => a.Asistencia == null),
                    "Matrículas activas e inactivas sin asistencia inventada");
                Exigir(lista.Any(a => a.Dni == null) && lista.Any(a => a.Dni == "00123456"), "DNI opcional y ceros iniciales");
                Exigir(!agenda.LeerNomina(2, 101, 1, 1, 11, 111, null).Any() &&
                       !agenda.LeerNomina(1, 101, 1, 1, 11, 211, null).Any(), "SQL excluye docente y sesión ajenos");
                Exigir(agenda.LeerNomina(1, 101, 1, 1, 11, 111, "Campos").Single().Nombres == "Alma" &&
                       traza.ToString().Contains("[dbo].[PerfilesEstudiantes]"), "Búsqueda LINQ to SQL por apellido");
                Exigir(traza.ToString().Contains("[dbo].[Asistencias]") && traza.ToString().Contains("[VersionFila]"),
                    "LINQ to SQL lee asistencia y ROWVERSION");
                RechazoSql("UPDATE dbo.PerfilesEstudiantes SET DNI='1234567' WHERE EstudianteId=9102", 547, "DNI corto");
                RechazoSql("UPDATE dbo.PerfilesEstudiantes SET DNI='1234567X' WHERE EstudianteId=9102", 547, "DNI con letra");
                RechazoSql("UPDATE dbo.PerfilesEstudiantes SET DNI='00123456' WHERE EstudianteId=9102", 2601, "DNI repetido");
                RechazoSql("INSERT dbo.Matriculas(GrupoId,EstudianteId) VALUES(1,9101)", 2627, "Matrícula duplicada");
                RechazoSql("INSERT dbo.Matriculas(GrupoId,EstudianteId) VALUES(1,1)", 547, "Usuario sin perfil de estudiante");
                // Sin Complete: la asignación se restaura al salir del ámbito.
                using (var scope = new System.Transactions.TransactionScope())
                {
                    using (var db = new SqlConnection(Conexion))
                    {
                        db.Open();
                        new SqlCommand("UPDATE dbo.AsignacionesDocentes SET Activa=0 WHERE DocenteId=1 AND UnidadId=101", db).ExecuteNonQuery();
                    }
                    Exigir(!agenda.LeerNomina(1, 101, 1, 1, 11, 111, null).Any() &&
                           agenda.Buscar(1, 101) == null, "Asignación inactiva bloquea unidad y nómina");
                }
                Exigir(agenda.LeerNomina(1, 101, 1, 1, 11, 111, null).Count == 4, "Asignación restaurada tras rollback");
                ProbarAprovisionamiento();
                var preventivo = new Totales(new[] { "F", "A", "A", "FJ", "P", null });
                Exigir(preventivo.Inasistencia == 25m && preventivo.Riesgo == "Alerta preventiva", "Umbral de 25 % y FJ evaluada");
                var riesgo = new Totales(new[] { "F","F","T","T","T","A","A","A","A","A" });
                Exigir(riesgo.Inasistencia == 30m && riesgo.Riesgo == "Riesgo de desaprobación", "Umbral de 30 %");
                Exigir(riesgo.FaltasEquivalentes == 3 && new Totales(new[]{"T","T"}).FaltasEquivalentes == 0, "Tres tardanzas completas por falta");
                Exigir(new Totales(new[]{"FJ"}).Inasistencia == 0 && new Totales(new[]{"P",null}).Inasistencia == null, "FJ exenta y ausencia de denominador");
                Exigir(preventivo.Cantidades.SequenceEqual(new[]{2,1,0,1,1,1}), "P histórico distinto de A y sin registrar");
                var calendario = agenda.LeerCalendario(1,null);
                var periodo = agenda.ReporteGrupo(1,calendario,1,0);
                Exigir(periodo.Sesiones.Count == 5 && periodo.Activas.Count() == 3 && periodo.Filas.Count == 4, "Consolidado con matrícula inactiva excluida");
                Exigir(agenda.ReporteGrupo(1,calendario,1,5).Total.Cantidades.Sum() == 0, "Semana sin clases no genera faltas");
                Exigir(agenda.ReporteGrupo(2,calendario,1,1) == null, "Revalidación SQL de grupo ajeno");
                string cuentaAlumno;
                using (var db = new SqlConnection(Conexion))
                {
                    db.Open();
                    cuentaAlumno=(string)new SqlCommand("SELECT Id FROM dbo.AspNetUsers WHERE Email='estudiante@aura.test'", db).ExecuteScalar();
                }
                var personal=new AlumnoSql(Conexion);
                var logAlumno=new StringWriter();
                var panelAlumno=personal.Leer(cuentaAlumno, null, logAlumno);
                Exigir(panelAlumno.Nombre=="Alma Campos Rojas" && panelAlumno.Cursos.Single().GrupoId==1,
                    "Perfil y matrícula según la cuenta autenticada");
                Exigir(panelAlumno.Clases.Count()==5 && panelAlumno.Clases.Count(c=>c.Semana==1)==4,
                    "Calendario individual de cinco sesiones");
                Exigir(personal.Leer(cuentaAlumno, 2)==null && personal.Leer(Guid.NewGuid().ToString(),null)==null,
                    "SQL excluye grupo ajeno y cuenta sin perfil");
                Exigir(logAlumno.ToString().Contains("[dbo].[AlumnoSesiones]") && !logAlumno.ToString().Contains("[DNI]"),
                    "LINQ to SQL personal sin DNI");
                return 0;
            }
            catch (Exception error)
            {
                Console.Error.WriteLine(error);
                return 1;
            }
        }

        private static void ProbarAprovisionamiento()
        {
            using (var archivo = new StreamReader(typeof(Program).Assembly.GetManifestResourceStream("DemoMatriculas.sql")))
            using (var db = new SqlConnection(Conexion))
            {
                db.Open();
                using (var tx = db.BeginTransaction())
                {
                    const string estado = @"SELECT
                        (SELECT * FROM dbo.PerfilesEstudiantes ORDER BY EstudianteId FOR JSON PATH) +
                        (SELECT * FROM dbo.Matriculas ORDER BY GrupoId,EstudianteId FOR JSON PATH) +
                        (SELECT * FROM dbo.Usuarios ORDER BY Id FOR JSON PATH)";
                    var lectura = new SqlCommand(estado, db, tx);
                    var antes = (string)lectura.ExecuteScalar();
                    // El COMMIT del script solo cierra su transacción anidada.
                    new SqlCommand(archivo.ReadToEnd().Replace("DB_NAME()<>'BD_AURA'", "DB_NAME()<>'" + BasePrueba + "'"), db, tx).ExecuteNonQuery();
                    Exigir(antes == (string)lectura.ExecuteScalar(), "Reaprovisionar conserva usuarios, perfiles y matrículas");
                    tx.Rollback();
                }
            }
        }

        private static void RechazoSql(string sql, int esperado, string caso)
        {
            using (var db = new SqlConnection(Conexion))
            {
                db.Open();
                using (var tx = db.BeginTransaction())
                {
                    try
                    {
                        new SqlCommand(sql, db, tx).ExecuteNonQuery();
                        throw new InvalidOperationException("Se permitió: " + caso);
                    }
                    catch (SqlException ex) when (ex.Number == esperado) { Exigir(true, "SQL rechaza " + caso); }
                    finally { tx.Rollback(); }
                }
            }
        }

        private static IPrincipal Actor(string nombre) =>
            new GenericPrincipal(new GenericIdentity(nombre, "Prueba"), null);

        private static void Exigir(bool pasa, string caso)
        {
            if (!pasa) throw new InvalidOperationException(caso);
            Console.WriteLine("OK  " + caso);
        }
    }
}










