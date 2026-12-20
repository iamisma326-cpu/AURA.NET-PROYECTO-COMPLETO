using System;
using System.Collections.Generic;

namespace AURA.Entidades
{
    public class Curso
    {
        public int Id, UnidadId;
        public string Nombre, Programa, Periodo, Grupo;
        public DateTime Inicio;
    }

    public class Clase
    {
        public int Id, GrupoId, DiaId, Semana;
        public string Tema, EstadoRegistro;
        public bool Editable(DateTime hoy) => Fecha == hoy && (EstadoRegistro == "Programada" || EstadoRegistro == "Manual");
        public DateTime Fecha;
        public TimeSpan Inicio, Fin;
        public int? Presentes, Evaluados;
        public string Horario => Inicio.ToString(@"hh\:mm") + " – " + Fin.ToString(@"hh\:mm");
    }

    public class Calendario
    {
        public string Nombre;
        public List<Curso> Cursos;
        public System.Collections.Generic.IReadOnlyList<UnidadDidactica> Unidades;
        public List<Clase> Clases;
        public int Estudiantes;
        public DateTime Hoy;
        public UnidadDidactica Unidad;
        public Curso Curso;
        public int? Semana, Dia, Sesion;
        public bool Panel;
        public IReadOnlyList<EstudianteMatriculado> Nomina;
        public string Filtro;
    }
}



