using System;
using System.Collections.Generic;
using System.Linq;

namespace AURA.Negocio
{
    public sealed class CursoAlumno
    {
        public int GrupoId;
        public string Unidad, Docente, Programa, Grupo, Periodo;
        public DateTime Inicio;
        public List<SesionAlumno> Clases;
        public Totales Resumen => new Totales(Clases.Select(x => x.Estado));
    }

    public sealed class SesionAlumno
    {
        public int SesionId, GrupoId, Semana;
        public DateTime Fecha;
        public TimeSpan Inicio, Fin;
        public string Tema, Estado;
        public string Horario => Inicio.ToString(@"hh\:mm") + " – " + Fin.ToString(@"hh\:mm");
        public string Etiqueta => Totales.Etiquetas[Totales.Indice(Estado)];
    }

    public sealed class PanelAlumno
    {
        public string Nombre, Seccion;
        public DateTime Hoy;
        public int? Semana;
        public List<CursoAlumno> Cursos;
        public CursoAlumno Curso;
        public IEnumerable<SesionAlumno> Clases => Cursos.SelectMany(c => c.Clases)
            .Where(s => (!Semana.HasValue || s.Semana == Semana) && (Curso == null || s.GrupoId == Curso.GrupoId));
        public Totales Resumen => new Totales(Clases.Select(s => s.Estado));
    }
}

