using System;
using System.Data;
using System.Data.Linq.Mapping;
using System.Data.SqlClient;
using System.Linq;
using System.Collections.Generic;

namespace AURA.Datos
{
    [Table(Name="dbo.FaltasFUT")]
    public sealed class FaltaFut
    {
        [Column] public string Unidad { get; set; }
        [Column] public int SesionId { get; set; }
        [Column] public DateTime Fecha { get; set; }
        [Column(DbType="Time NOT NULL")] public TimeSpan Inicio { get; set; }
        [Column(DbType="Time NOT NULL")] public TimeSpan Fin { get; set; }
        [Column] public byte[] Marca { get; set; }
    }

    [Table(Name="dbo.BandejaFUT")]
    public sealed class FichaFut
    {
        [Column] public int Id { get; set; }
        [Column] public int SesionId { get; set; }
        [Column] public int GrupoId { get; set; }
        [Column] public int UnidadId { get; set; }
        [Column] public int DiaId { get; set; }
        [Column] public int Semana { get; set; }
        [Column] public DateTime FechaUtc { get; set; }
        [Column] public DateTime Fecha { get; set; }
        [Column(DbType="Time NOT NULL")] public TimeSpan Inicio { get; set; }
        [Column(DbType="Time NOT NULL")] public TimeSpan Fin { get; set; }
        [Column] public string Estudiante { get; set; }
        [Column] public string Grupo { get; set; }
        [Column] public string Unidad { get; set; }
        [Column] public string Estado { get; set; }
        [Column] public string Actual { get; set; }
        [Column] public string Motivo { get; set; }
        [Column] public string Respuesta { get; set; }
        [Column] public Guid? Archivo { get; set; }
        [Column] public string Rol { get; set; }
        [Column] public byte[] Marca { get; set; }
        [Column] public byte[] Vigente { get; set; }
        public bool Valida => Actual=="F" && Marca.SequenceEqual(Vigente);
        public string Ruta => $"/docente/unidades/{UnidadId}/grupo/{GrupoId}/semana/{Semana}/dia/{DiaId}/sesion/{SesionId}";
    }

    [Table(Name="dbo.DocumentosFUT")]
    internal sealed class DocumentoFut
    {
        [Column] public Guid Nombre { get; set; }
        [Column] public byte[] Datos { get; set; }
    }

    public sealed class FutSql
    {
        private readonly string cuenta, cadena;
        public FutSql(string conexion,string identidad)
        {
            cuenta=identidad;
            cadena=conexion;
        }

        private AuraDataContext Abrir() => new AlumnoSql(cadena).Abrir(cuenta,true);

        public List<FichaFut> Leer(string rol,int? id=null)
        {
            using(var db=Abrir())
                return db.GetTable<FichaFut>().Where(x=>x.Rol==rol && (!id.HasValue || x.Id==id))
                    .OrderByDescending(x=>x.Id).ToList();
        }

        public FaltaFut Falta(int sesion)
        {
            using(var db=Abrir())
                return db.GetTable<FaltaFut>().SingleOrDefault(x=>x.SesionId==sesion);
        }

        public byte[] Documento(Guid nombre)
        {
            using(var db=Abrir())
                return db.GetTable<DocumentoFut>().Where(x=>x.Nombre==nombre).Select(x=>x.Datos).SingleOrDefault();
        }

        public void Tramitar(string accion,int id,string texto=null,byte[] datos=null,Guid? clave=null,byte[] marca=null)
        {
            using(var db=Abrir())
            using(var cmd=new SqlCommand("dbo.TramitarFUT",(SqlConnection)db.Connection))
            {
                cmd.CommandType=CommandType.StoredProcedure;
                cmd.Parameters.Add("@Accion",SqlDbType.VarChar,12).Value=accion;
                cmd.Parameters.Add("@Id",SqlDbType.Int).Value=id;
                cmd.Parameters.Add("@Texto",SqlDbType.NVarChar,1000).Value=(object)texto??DBNull.Value;
                cmd.Parameters.Add("@Datos",SqlDbType.VarBinary,-1).Value=(object)datos??DBNull.Value;
                cmd.Parameters.Add("@Clave",SqlDbType.UniqueIdentifier).Value=(object)clave??DBNull.Value;
                cmd.Parameters.Add("@Marca",SqlDbType.Binary,8).Value=(object)marca??DBNull.Value;
                cmd.ExecuteNonQuery();
            }
        }
    }
}
