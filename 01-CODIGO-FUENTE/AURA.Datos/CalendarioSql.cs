using System;
using System.Linq;
using AURA.Entidades;
using AURA.Negocio;

namespace AURA.Datos
{
    public sealed partial class UnidadesSql
    {
        private static IQueryable<Grupos> GruposAutorizados(AuraDataContext db, int docenteId, int? unidadId)
        {
            return from g in db.GetTable<Grupos>()
                             join a in db.Asignaciones on new { g.DocenteId, g.UnidadId } equals new { a.DocenteId, a.UnidadId }
                             join d in db.Docentes on a.DocenteId equals d.Id
                             join u in db.Usuarios on d.UsuarioId equals u.Id
                             where a.Activa && d.Id == docenteId && d.Activo && u.Activo &&
                                   (unidadId == null || a.UnidadId == unidadId)
                             select g;
        }

        public Calendario LeerCalendario(int docenteId, int? unidadId)
        {
            using (var db = Abrir())
            {
                var grupos = GruposAutorizados(db, docenteId, unidadId);
                var cursos = from g in grupos
                             join p in db.GetTable<Programas>() on g.ProgramaId equals p.Id
                             join t in db.GetTable<PeriodosAcademicos>() on g.PeriodoId equals t.Id
                             join u in db.Unidades on g.UnidadId equals u.Id
                             orderby t.Inicio descending, u.Nombre
                             select new Curso { Id = g.Id, UnidadId = u.Id, Nombre = u.Nombre, Programa = p.Nombre,
                                 Periodo = t.Nombre, Grupo = g.Nombre, Inicio = t.Inicio };
                var clases = from g in grupos
                             join dia in db.GetTable<DiasClase>() on g.Id equals dia.GrupoId
                             join s in db.GetTable<Sesiones>() on dia.Id equals s.DiaId
                             join h in db.GetTable<Horarios>() on s.HorarioId equals h.Id
                             join r in db.GetTable<ResumenSesion>() on s.Id equals r.SesionId into registros
                             from r in registros.DefaultIfEmpty()
                             orderby dia.Fecha, h.Inicio
                             select new Clase { Id = s.Id, GrupoId = g.Id, DiaId = dia.Id, Semana = dia.Semana,
                                 Fecha = dia.Fecha, Inicio = h.Inicio, Fin = h.Fin, Tema = s.Tema, EstadoRegistro = s.EstadoRegistro,
                                 Presentes = (int?)r.Presentes, Evaluados = (int?)r.Evaluados };
                var alumnos = from g in grupos
                              join m in db.GetTable<Matriculas>() on g.Id equals m.GrupoId
                              where m.Activa
                              select m.EstudianteId;
                return new Calendario {
                    Nombre = db.GetTable<PerfilesDocentes>().Where(p => p.DocenteId == docenteId)
                        .Select(p => p.Nombre).SingleOrDefault(),
                    Hoy = RelojLima.Fecha(DateTimeOffset.UtcNow),
                    Cursos = cursos.ToList(), Clases = clases.ToList(), Estudiantes = alumnos.Distinct().Count()
                };
            }
        }
    }
}


