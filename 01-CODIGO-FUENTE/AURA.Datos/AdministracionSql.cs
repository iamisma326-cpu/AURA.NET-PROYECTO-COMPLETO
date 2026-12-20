using System;
using System.Linq;
using System.Data;
using System.Data.Linq.Mapping;
using System.Data.SqlClient;
using AURA.Entidades;
using AURA.Negocio;

namespace AURA.Datos
{
    [Table(Name="dbo.ReportesAcademicos")]
    internal sealed class ReporteFila
    {
        [Column(IsPrimaryKey=true)] public int Id { get; set; }
        [Column] public int Semana { get; set; }
        [Column] public string Unidad { get; set; }
        [Column] public string Grupo { get; set; }
        [Column] public string Periodo { get; set; }
        [Column] public string Docente { get; set; }
        [Column] public string Destino { get; set; }
        [Column] public DateTime FechaUtc { get; set; }
        [Column] public string Captura { get; set; }
        [Column] public byte[] Huella { get; set; }
    }

    public sealed partial class UnidadesSql
    {
        public void GuardarGestion(string actor,string modulo,int id,string valor,bool estado)
        {
            using(var db=new SqlConnection(conexion))
            using(var cmd=new SqlCommand("dbo.GuardarGestion",db))
            {
                cmd.CommandType=CommandType.StoredProcedure;
                cmd.Parameters.Add("@actor",SqlDbType.NVarChar,128).Value=actor;
                cmd.Parameters.Add("@modulo",SqlDbType.VarChar,12).Value=modulo;
                cmd.Parameters.Add("@id",SqlDbType.Int).Value=id;
                cmd.Parameters.Add("@valor",SqlDbType.NVarChar,256).Value=valor;
                cmd.Parameters.Add("@estado",SqlDbType.Bit).Value=estado;
                db.Open();
                cmd.ExecuteNonQuery();
            }
        }
        public int MandarReporte(string cuenta, int grupo, int semana, Guid solicitud)
        {
            using (var db = new SqlConnection(new SqlConnectionStringBuilder(conexion) { Pooling=false }.ConnectionString))
            using (var cmd = new SqlCommand("dbo.MandarReporte",db))
            {
                db.Open();
                using (var limitar = new SqlCommand("EXECUTE AS USER='AuraEnvio' WITH NO REVERT",db))
                    limitar.ExecuteNonQuery();
                cmd.CommandType = CommandType.StoredProcedure;
                cmd.Parameters.Add("@Cuenta",SqlDbType.NVarChar,128).Value=cuenta;
                cmd.Parameters.Add("@Grupo",SqlDbType.Int).Value=grupo;
                cmd.Parameters.Add("@Semana",SqlDbType.Int).Value=semana;
                cmd.Parameters.Add("@Solicitud",SqlDbType.UniqueIdentifier).Value=solicitud;
                return (int)cmd.ExecuteScalar();
            }
        }

        public void Panel(Administracion panel)
        {
            using (var db = Abrir())
            {
                var m = db.GetTable<Matriculas>().Where(x => x.Activa);
                var datos = panel.Indicadores;
                datos["Docentes activos"] = (from d in db.Docentes join u in db.Usuarios on d.UsuarioId equals u.Id
                    where d.Activo && u.Activo select d.Id).Count();
                datos["Estudiantes matriculados"] = m.Select(x => x.EstudianteId).Distinct().Count();
                datos["Unidades didácticas"] = db.Unidades.Count();
                datos["Grupos académicos"] = db.GetTable<Grupos>().Count();
                var registros = from a in db.GetTable<AsistenciaFila>()
                                join s in db.GetTable<Sesiones>() on a.SesionId equals s.Id
                                join dia in db.GetTable<DiasClase>() on s.DiaId equals dia.Id
                                where a.Estado != "P"
                                select new { a.SesionId, dia.GrupoId, a.EstudianteId, a.Estado };
                datos["Sesiones con asistencia"] = registros.Select(x => x.SesionId).Distinct().Count();
                var evaluados = (from a in registros join e in m
                    on new { a.GrupoId, a.EstudianteId } equals new { e.GrupoId, e.EstudianteId }
                    select a).ToList().GroupBy(a => new { a.GrupoId, a.EstudianteId }).ToList();
                datos["Estudiantes evaluados"] = evaluados.Select(x => x.Key.EstudianteId).Distinct().Count();
                var maximos = evaluados.GroupBy(x => x.Key.EstudianteId)
                    .Select(g => g.Max(x => new Totales(x.Select(y => y.Estado)).Inasistencia)).ToList();
                datos["Alerta preventiva"] = maximos.Count(v => v >= 25 && v < 30);
                datos["Estudiantes en riesgo"] = maximos.Count(v => v >= 30);
            }
            using (var db = Abrir(true))
                panel.Indicadores["Reportes recibidos"] = db.GetTable<ReporteFila>().Count(r => r.Destino == "Administrador");
        }

        public void Catalogo(Administracion p)
        {
            using (var db = Abrir())
            {
                var grupos = db.GetTable<Grupos>();
                var perfiles = db.GetTable<PerfilesDocentes>();
                IQueryable<FichaAdministrativa> q;
                switch (p.Seccion)
                {
                    case "docentes":
                        q = from d in db.Docentes join u in db.Usuarios on d.UsuarioId equals u.Id
                            join f in perfiles on d.Id equals f.DocenteId into nombres
                            from f in nombres.DefaultIfEmpty()
                            select new FichaAdministrativa { Id=d.Id, Nombre=f.Nombre ?? "Sin perfil", Contexto=d.Activo && u.Activo ? "Activo" : "Inactivo",
                                Detalle="Asignaciones activas: " + db.Asignaciones.Count(a=>a.DocenteId==d.Id && a.Activa).ToString() };
                        break;
                    case "estudiantes":
                        q = from e in db.GetTable<PerfilEstudiante>() join m in db.GetTable<Matriculas>() on e.EstudianteId equals m.EstudianteId
                            join g in grupos on m.GrupoId equals g.Id join u in db.Unidades on g.UnidadId equals u.Id
                            join t in db.GetTable<PeriodosAcademicos>() on g.PeriodoId equals t.Id
                            select new FichaAdministrativa { Id=e.EstudianteId, Orden=g.Id, Nombre=e.Apellidos + ", " + e.Nombres,
                                Contexto=g.Nombre + (m.Activa ? " · Activa" : " · Inactiva"), Detalle=u.Nombre + " · " + t.Nombre };
                        break;
                    case "programas":
                        q = from f in db.GetTable<Programas>() select new FichaAdministrativa { Id=f.Id,Nombre=f.Nombre,Contexto="Programa de estudios",
                            Detalle="Grupos: " + grupos.Count(g=>g.ProgramaId==f.Id).ToString() };
                        break;
                    case "unidades":
                        q = from u in db.Unidades select new FichaAdministrativa { Id=u.Id,Nombre=u.Nombre, Contexto="UD " + u.Id.ToString(),
                            Detalle="Grupos: " + grupos.Count(g=>g.UnidadId==u.Id).ToString() };
                        break;
                    case "grupos":
                        q = from g in grupos join u in db.Unidades on g.UnidadId equals u.Id
                            join prog in db.GetTable<Programas>() on g.ProgramaId equals prog.Id
                            join t in db.GetTable<PeriodosAcademicos>() on g.PeriodoId equals t.Id
                            select new FichaAdministrativa { Id=g.Id, Nombre=g.Nombre, Contexto=u.Nombre, Detalle=prog.Nombre + " · " + t.Nombre };
                        break;
                    case "asignaciones":
                        q = from a in db.Asignaciones join u in db.Unidades on a.UnidadId equals u.Id
                            join f in perfiles on a.DocenteId equals f.DocenteId into nombres
                            from f in nombres.DefaultIfEmpty()
                            select new FichaAdministrativa { Id=a.DocenteId, Orden=u.Id, Nombre=f.Nombre ?? "Sin perfil",
                                Contexto=u.Nombre, Detalle=a.Activa ? "Asignación activa" : "Asignación inactiva" };
                        break;
                    default: throw new ArgumentException("Sección no válida");
                }
                if (p.Buscar.Length != 0) q=q.Where(x=>x.Nombre.Contains(p.Buscar) || x.Contexto.Contains(p.Buscar));
                p.Cantidad=q.Count();
                var orden=q.OrderBy(x=>x.Nombre).ThenBy(x=>x.Id);
                if (p.Seccion=="estudiantes" || p.Seccion=="asignaciones") orden=orden.ThenBy(x=>x.Orden);
                p.Filas=orden
                    .Skip((p.Pagina-1)*Administracion.Tamano).Take(Administracion.Tamano).ToList();
            }
        }

        public void Bandeja(Administracion p, int? id)
        {
            using (var db = Abrir(true))
            {
                var q = db.GetTable<ReporteFila>().Where(r=>r.Destino=="Administrador");
                if (id.HasValue)
                {
                    p.Reporte=q.Where(r=>r.Id==id.Value).Select(r=>new Recibido { Id=r.Id,Semana=r.Semana,
                        Docente=r.Docente,Unidad=r.Unidad,Grupo=r.Grupo,Periodo=r.Periodo,Destino=r.Destino,
                        FechaUtc=r.FechaUtc,Captura=r.Captura,Huella=r.Huella }).SingleOrDefault();
                    return;
                }
                if (p.Buscar.Length != 0) q=q.Where(r=>r.Docente.Contains(p.Buscar) || r.Unidad.Contains(p.Buscar) || r.Grupo.Contains(p.Buscar));
                p.Cantidad=q.Count();
                p.Bandeja=q.OrderByDescending(r=>r.FechaUtc).ThenByDescending(r=>r.Id)
                    .Skip((p.Pagina-1)*Administracion.Tamano).Take(Administracion.Tamano)
                    .Select(r=>new Recibido { Id=r.Id,Semana=r.Semana,Docente=r.Docente,Unidad=r.Unidad,
                        Grupo=r.Grupo,Periodo=r.Periodo,FechaUtc=r.FechaUtc }).ToList();
            }
        }
    }
}



