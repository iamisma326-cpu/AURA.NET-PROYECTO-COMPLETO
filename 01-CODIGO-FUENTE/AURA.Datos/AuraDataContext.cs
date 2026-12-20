using System.Data.Linq;
using System.Data.Linq.Mapping;

namespace AURA.Datos
{
    public sealed class AuraDataContext : DataContext
    {
        public AuraDataContext(string conexion) : base(conexion)
        {
            ObjectTrackingEnabled = false;
            DeferredLoadingEnabled = false;
        }

        internal Table<CuentaFila> Cuentas => GetTable<CuentaFila>();
        public Table<UsuarioFila> Usuarios => GetTable<UsuarioFila>();
        public Table<DocenteFila> Docentes => GetTable<DocenteFila>();
        public Table<UnidadFila> Unidades => GetTable<UnidadFila>();
        public Table<AsignacionFila> Asignaciones => GetTable<AsignacionFila>();
    }

    [Table(Name = "dbo.AspNetUsers")]
    internal class CuentaFila
    {
        [Column(IsPrimaryKey = true)] public string Id { get; set; }
        [Column] public int? UsuarioId { get; set; }
        [Column] public bool Activo { get; set; }
    }

    [Table(Name = "dbo.Usuarios")]
    public sealed class UsuarioFila
    {
        [Column(IsPrimaryKey = true)] public int Id { get; set; }
        [Column] public string CuentaWindows { get; set; }
        [Column] public bool Activo { get; set; }
    }

    [Table(Name = "dbo.Docentes")]
    public sealed class DocenteFila
    {
        [Column(IsPrimaryKey = true)] public int Id { get; set; }
        [Column] public int UsuarioId { get; set; }
        [Column] public bool Activo { get; set; }
    }

    [Table(Name = "dbo.UnidadesDidacticas")]
    public sealed class UnidadFila
    {
        [Column(IsPrimaryKey = true)] public int Id { get; set; }
        [Column] public string Nombre { get; set; }
    }

    [Table(Name = "dbo.AsignacionesDocentes")]
    public sealed class AsignacionFila
    {
        [Column(IsPrimaryKey = true)] public int DocenteId { get; set; }
        [Column(IsPrimaryKey = true)] public int UnidadId { get; set; }
        [Column] public bool Activa { get; set; }
    }
}



