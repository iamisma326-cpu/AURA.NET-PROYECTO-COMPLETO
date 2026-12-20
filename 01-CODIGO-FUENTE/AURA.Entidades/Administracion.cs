using System;
using System.Collections.Generic;

namespace AURA.Entidades
{
    public sealed class FichaAdministrativa
    {
        public int Id, Orden;
        public string Nombre, Contexto, Detalle;
    }

    public class Recibido
    {
        public int Id, Semana;
        public string Unidad, Grupo, Docente, Periodo, Destino, Captura;
        public DateTime FechaUtc;
        public byte[] Huella;
        public string FechaLima => TimeZoneInfo.ConvertTimeFromUtc(FechaUtc,
            TimeZoneInfo.FindSystemTimeZoneById("SA Pacific Standard Time")).ToString("dd/MM/yyyy HH:mm");
    }

    public sealed class IndicadoresEnvio
    {
        public int Formato, GrupoId, UnidadId, Semana, Estudiantes, Sesiones, A, F, T, FJ, P, SinRegistrar;
        public string Unidad, Grupo, Docente, Periodo, Destino;
        public List<AlertaRecibida> Riesgos;
    }

    public sealed class AlertaRecibida
    {
        public string Nombre;
        public int A, F, T, FJ;
        public decimal Porcentaje => 100m * (F + T / 3) / (A + F + T + FJ);
    }

    public sealed class Administracion
    {
        public static readonly Dictionary<string,string> Secciones = new Dictionary<string,string> {
            {"inicio","Resumen institucional"},{"reportes","Reportes recibidos"},{"docentes","Docentes"},
            {"estudiantes","Estudiantes"},{"programas","Programas"},{"unidades","Unidades didácticas"},
            {"grupos","Grupos"},{"asignaciones","Asignaciones docentes"}
        };
        public string Seccion, Buscar;
        public int Pagina, Cantidad;
        public const int Tamano = 5;
        public int Paginas => Math.Max(1, (Cantidad + Tamano - 1) / Tamano);
        public Dictionary<string,int> Indicadores = new Dictionary<string,int>();
        public List<FichaAdministrativa> Filas;
        public List<Recibido> Bandeja;
        public Recibido Reporte;
        public IndicadoresEnvio Corte;
    }
}
