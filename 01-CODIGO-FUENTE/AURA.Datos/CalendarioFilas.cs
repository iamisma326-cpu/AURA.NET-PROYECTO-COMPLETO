using System;
using System.Data.Linq.Mapping;

namespace AURA.Datos
{
    [Table(Name = "dbo.PerfilesDocentes")]
    internal sealed class PerfilesDocentes
    {
        [Column(IsPrimaryKey = true)] public int DocenteId { get; set; }
        [Column] public string Nombre { get; set; }
    }

    [Table(Name = "dbo.Programas")]
    internal sealed class Programas
    {
        [Column(IsPrimaryKey = true)] public int Id { get; set; }
        [Column] public string Nombre { get; set; }
    }

    [Table(Name = "dbo.PeriodosAcademicos")]
    internal sealed class PeriodosAcademicos
    {
        [Column(IsPrimaryKey = true)] public int Id { get; set; }
        [Column] public string Nombre { get; set; }
        [Column] public DateTime Inicio { get; set; }
    }

    [Table(Name = "dbo.Grupos")]
    internal sealed class Grupos
    {
        [Column(IsPrimaryKey = true)] public int Id { get; set; }
        [Column] public string Nombre { get; set; }
        [Column] public int ProgramaId { get; set; }
        [Column] public int PeriodoId { get; set; }
        [Column] public int DocenteId { get; set; }
        [Column] public int UnidadId { get; set; }
    }

    [Table(Name = "dbo.Horarios")]
    internal sealed class Horarios
    {
        [Column(IsPrimaryKey = true)] public int Id { get; set; }
        [Column(DbType = "Time NOT NULL")] public TimeSpan Inicio { get; set; }
        [Column(DbType = "Time NOT NULL")] public TimeSpan Fin { get; set; }
    }

    [Table(Name = "dbo.DiasClase")]
    internal sealed class DiasClase
    {
        [Column(IsPrimaryKey = true)] public int Id { get; set; }
        [Column] public int GrupoId { get; set; }
        [Column] public int Semana { get; set; }
        [Column] public DateTime Fecha { get; set; }
    }

    [Table(Name = "dbo.Sesiones")]
    internal sealed class Sesiones
    {
        [Column(IsPrimaryKey = true)] public int Id { get; set; }
        [Column] public int DiaId { get; set; }
        [Column] public int HorarioId { get; set; }
        [Column] public string EstadoRegistro { get; set; }
        [Column] public string Tema { get; set; }
    }

    [Table(Name = "dbo.Matriculas")]
    internal sealed class Matriculas
    {
        [Column(IsPrimaryKey = true)] public int GrupoId { get; set; }
        [Column(IsPrimaryKey = true)] public int EstudianteId { get; set; }
        [Column] public bool Activa { get; set; }
    }

    [Table(Name = "dbo.ResumenSesion")]
    internal sealed class ResumenSesion
    {
        [Column(IsPrimaryKey = true)] public int SesionId { get; set; }
        [Column] public int Presentes { get; set; }
        [Column] public int Evaluados { get; set; }
    }
}



