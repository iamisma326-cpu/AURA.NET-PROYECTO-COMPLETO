using System.Collections.Generic;
using System.Data.Linq.Mapping;
using System.Linq;
using AURA.Entidades;

namespace AURA.Datos
{
    [Table(Name = "dbo.PerfilesEstudiantes")]
    internal sealed class PerfilEstudiante
    {
        [Column(IsPrimaryKey = true)] public int EstudianteId { get; set; }
        [Column] public string Nombres { get; set; }
        [Column] public string Apellidos { get; set; }
        [Column(Name = "DNI", DbType = "VarChar(8)")] public string Dni { get; set; }
    }

    public sealed partial class UnidadesSql
    {
        public IReadOnlyList<EstudianteMatriculado> LeerNomina(int docenteId, int unidadId, int grupoId,
            int semana, int diaId, int sesionId, string filtro)
        {
            using (var db = Abrir())
            {
                var filas = from g in GruposAutorizados(db, docenteId, unidadId)
                            join dia in db.GetTable<DiasClase>() on g.Id equals dia.GrupoId
                            join s in db.GetTable<Sesiones>() on dia.Id equals s.DiaId
                            join m in db.GetTable<Matriculas>() on g.Id equals m.GrupoId
                            join p in db.GetTable<PerfilEstudiante>() on m.EstudianteId equals p.EstudianteId
                            join marca in db.GetTable<AsistenciaFila>() on new { SesionId = s.Id, m.EstudianteId }
                                equals new { marca.SesionId, marca.EstudianteId } into marcas
                            from actual in marcas.DefaultIfEmpty()
                            where g.Id == grupoId && dia.Semana == semana && dia.Id == diaId && s.Id == sesionId
                            select new EstudianteMatriculado {
                                EstudianteId = p.EstudianteId, GrupoId = g.Id, SesionId = s.Id,
                                Codigo = actual.Estado, Observacion = actual.Observacion, VersionFila = actual.VersionFila,
                                Nombres = p.Nombres, Apellidos = p.Apellidos, Dni = p.Dni, Activa = m.Activa
                            };
                if (!string.IsNullOrWhiteSpace(filtro))
                {
                    var texto = filtro.Trim();
                    filas = filas.Where(p => (p.Nombres + " " + p.Apellidos).Contains(texto) ||
                        p.Dni == texto);
                }
                return filas.OrderBy(p => p.Apellidos).ThenBy(p => p.Nombres)
                    .ThenBy(p => p.EstudianteId).ToList();
            }
        }
    }
}

