using System;
using System.Linq;
using AURA.Entidades;
using AURA.Negocio;

namespace AURA.Datos
{
    public sealed partial class UnidadesSql
    {
        public Reporte ReporteGrupo(int docente, Calendario agenda, int grupo, int semana)
        {
            var curso = agenda.Cursos.SingleOrDefault(c => c.Id == grupo);
            if (curso == null || semana < 0 || semana > 15) return null;
            var sesiones = agenda.Clases.Where(c => c.GrupoId == grupo && (semana == 0 || c.Semana == semana))
                .OrderBy(c => c.Fecha).ThenBy(c => c.Inicio).ThenBy(c => c.Id).ToList();
            using (var db = Abrir())
            {
                var grupos = GruposAutorizados(db, docente, curso.UnidadId).Where(g => g.Id == grupo);
                if (!grupos.Any()) return null;
                // La nómina también existe cuando la semana no tiene clases.
                var alumnos = (from g in grupos
                               join m in db.GetTable<Matriculas>() on g.Id equals m.GrupoId
                               join p in db.GetTable<PerfilEstudiante>() on m.EstudianteId equals p.EstudianteId
                               orderby m.Activa descending, p.Apellidos, p.Nombres, p.EstudianteId
                               select new { p.EstudianteId, p.Apellidos, p.Nombres, p.Dni, m.Activa }).ToList();
                var marcas = (from g in grupos
                              join dia in db.GetTable<DiasClase>() on g.Id equals dia.GrupoId
                              join s in db.GetTable<Sesiones>() on dia.Id equals s.DiaId
                              join a in db.GetTable<AsistenciaFila>() on s.Id equals a.SesionId
                              where semana == 0 || dia.Semana == semana
                              select new { a.EstudianteId, a.SesionId, a.Estado }).ToList()
                              .ToDictionary(a => Tuple.Create(a.EstudianteId, a.SesionId), a => a.Estado);
                return new Reporte {
                    Agenda = agenda, Curso = curso, Semana = semana, Sesiones = sesiones,
                    Filas = alumnos.Select(p => new FilaReporte {
                        Nombre = p.Apellidos + ", " + p.Nombres, Dni = p.Dni, Activa = p.Activa,
                        Estados = sesiones.Select(s => {
                            string valor;
                            marcas.TryGetValue(Tuple.Create(p.EstudianteId, s.Id), out valor);
                            return valor;
                        }).ToArray()
                    }).ToList()
                };
            }
        }

        public Totales Indicadores(int docente)
        {
            using (var db = Abrir())
            {
                var estados = from g in GruposAutorizados(db, docente, null)
                              join m in db.GetTable<Matriculas>() on g.Id equals m.GrupoId
                              join dia in db.GetTable<DiasClase>() on g.Id equals dia.GrupoId
                              join s in db.GetTable<Sesiones>() on dia.Id equals s.DiaId
                              join a in db.GetTable<AsistenciaFila>() on new { SesionId = s.Id, m.EstudianteId }
                                  equals new { a.SesionId, a.EstudianteId } into registro
                              from marca in registro.DefaultIfEmpty()
                              where m.Activa
                              select marca.Estado;
                return new Totales(estados.ToList());
            }
        }
    }
}
