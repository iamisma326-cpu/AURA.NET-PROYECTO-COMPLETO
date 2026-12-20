using System;
using System.Data;
using System.Data.Linq.Mapping;
using System.Data.SqlClient;
using System.IO;
using System.Linq;
using AURA.Negocio;

namespace AURA.Datos
{
    [Table(Name="dbo.AlumnoTitular")]
    internal sealed class TitularFila
    {
        [Column] public string Nombres { get; set; }
        [Column] public string Apellidos { get; set; }
    }

    [Table(Name="dbo.AlumnoCursos")]
    internal sealed class CursoPersonalFila
    {
        [Column(IsPrimaryKey=true)] public int GrupoId { get; set; }
        [Column] public string Unidad { get; set; }
        [Column] public string Grupo { get; set; }
        [Column] public string Periodo { get; set; }
        [Column] public DateTime Inicio { get; set; }
        [Column] public string Programa { get; set; }
        [Column] public string Docente { get; set; }
    }

    [Table(Name="dbo.AlumnoSesiones")]
    internal sealed class SesionPersonalFila
    {
        [Column(IsPrimaryKey=true)] public int SesionId { get; set; }
        [Column] public int GrupoId { get; set; }
        [Column] public int Semana { get; set; }
        [Column] public DateTime Fecha { get; set; }
        [Column(DbType="Time NOT NULL")] public TimeSpan Inicio { get; set; }
        [Column(DbType="Time NOT NULL")] public TimeSpan Fin { get; set; }
        [Column] public string Tema { get; set; }
        [Column] public string Estado { get; set; }
    }

    public sealed class AlumnoSql
    {
        private readonly string cadena;
        public AlumnoSql(string conexion)
        {
            cadena = new SqlConnectionStringBuilder(conexion) { Pooling=false }.ConnectionString;
        }

        internal AuraDataContext Abrir(string cuenta,bool fut=false)
        {
            if (string.IsNullOrWhiteSpace(cuenta) || cuenta.Length > 128) throw new ArgumentException("Cuenta inválida");
            var db = new AuraDataContext(cadena);
            try
            {
                db.Connection.Open();
                using (var cmd = new SqlCommand(@"EXEC sys.sp_set_session_context @key=N'AuraCuenta', @value=@cuenta, @read_only=1;", (SqlConnection)db.Connection))
                {
                    cmd.Parameters.Add("@cuenta",SqlDbType.NVarChar,128).Value=cuenta;
                    cmd.ExecuteNonQuery();
                }
                using (var limitar = new SqlCommand(fut ? "EXECUTE AS USER='AuraFut' WITH NO REVERT" : "EXECUTE AS USER='AuraAlumno' WITH NO REVERT", (SqlConnection)db.Connection))
                    limitar.ExecuteNonQuery();
                return db;
            }
            catch { db.Dispose(); throw; }
        }

        public bool Habilitado(string cuenta)
        {
            using (var db=Abrir(cuenta))
                return db.GetTable<TitularFila>().Select(t=>t.Nombres).SingleOrDefault()!=null;
        }

        public PanelAlumno Leer(string cuenta, int? grupo, TextWriter traza=null)
        {
            using (var db=Abrir(cuenta))
            {
                db.Log=traza;
                var nombre=db.GetTable<TitularFila>().Select(t=>t.Nombres+" "+t.Apellidos).SingleOrDefault();
                if (nombre==null) return null;
                var cursos=(from c in db.GetTable<CursoPersonalFila>()
                            where !grupo.HasValue || c.GrupoId==grupo
                            orderby c.Inicio descending,c.Unidad,c.GrupoId
                            select new CursoAlumno { GrupoId=c.GrupoId, Unidad=c.Unidad, Programa=c.Programa,
                                Docente=c.Docente,Grupo=c.Grupo,Periodo=c.Periodo,Inicio=c.Inicio }).ToList();
                if (grupo.HasValue && cursos.Count==0) return null;
                var sesiones=(from s in db.GetTable<SesionPersonalFila>()
                              where !grupo.HasValue || s.GrupoId==grupo
                              orderby s.Fecha,s.Inicio,s.SesionId
                              select new SesionAlumno { SesionId=s.SesionId, GrupoId=s.GrupoId,Semana=s.Semana,Fecha=s.Fecha,
                                  Inicio=s.Inicio,Fin=s.Fin,Tema=s.Tema,Estado=s.Estado }).ToList().ToLookup(s=>s.GrupoId);
                foreach (var curso in cursos) curso.Clases=sesiones[curso.GrupoId].ToList();
                return new PanelAlumno { Nombre=nombre, Hoy=RelojLima.Fecha(DateTimeOffset.UtcNow),
                    Cursos=cursos, Curso=grupo.HasValue ? cursos.Single() : null };
            }
        }
    }
}


