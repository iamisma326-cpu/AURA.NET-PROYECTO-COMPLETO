using System;
using System.Collections.Generic;
using System.Linq;
using AURA.Entidades;

namespace AURA.Negocio
{
    public sealed class Totales
    {
        public static readonly string[] Etiquetas = { "P · Presente", "F · Falta", "T · Tardanza", "FJ · Justificada", "Pendiente histórico", "Sin registrar" };
        public static readonly string[] Marcas = { "P", "F", "T", "FJ", "Pendiente", "Sin registrar" };
        public static int Indice(string codigo)
        {
            switch (codigo)
            {
                case "A": return 0;
                case "F": return 1;
                case "T": return 2;
                case "FJ": return 3;
                case "P": return 4;
                default: return 5;
            }
        }
        public readonly int[] Cantidades = new int[6];
        public Totales(IEnumerable<string> estados)
        {
            foreach (var codigo in estados) Cantidades[Indice(codigo)]++;
        }
        public int Evaluadas => Cantidades.Take(4).Sum();
        public int FaltasEquivalentes => Cantidades[1] + Cantidades[2] / 3;
        public decimal? Inasistencia => Evaluadas == 0 ? (decimal?)null : 100m * FaltasEquivalentes / Evaluadas;
        public string Riesgo => !Inasistencia.HasValue ? "Sin datos" : Inasistencia >= 30 ? "Riesgo de desaprobación" :
            Inasistencia >= 25 ? "Alerta preventiva" : "Sin alerta";
    }

    public sealed class FilaReporte
    {
        public string Nombre, Dni;
        public bool Activa;
        public string[] Estados;
        public Totales Total => new Totales(Estados);
    }

    public sealed class Reporte
    {
        public Calendario Agenda;
        public Curso Curso;
        public int Semana;
        public string Buscar;
        public List<Clase> Sesiones;
        public List<FilaReporte> Filas;
        public DateTime Inicio => Curso.Inicio.AddDays(7 * Math.Max(0, Semana - 1));
        public DateTime Fin => Inicio.AddDays(Semana == 0 ? 104 : 6);
        public IEnumerable<FilaReporte> Activas => Filas.Where(f => f.Activa);
        public Totales Total => new Totales(Activas.SelectMany(f => f.Estados));
        public Totales DeSemana(int semana) => new Totales(Activas.SelectMany(f =>
            f.Estados.Where((codigo, i) => Sesiones[i].Semana == semana)));
        public IEnumerable<FilaReporte> Resultados => Filas.Where(f => string.IsNullOrEmpty(Buscar) ||
            f.Nombre.IndexOf(Buscar, StringComparison.OrdinalIgnoreCase) >= 0 || f.Dni == Buscar);
    }
}
