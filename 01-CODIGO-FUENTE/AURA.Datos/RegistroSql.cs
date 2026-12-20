using System;
using System.Data;
using System.Data.Linq.Mapping;
using System.Data.SqlClient;
using AURA.Entidades;

namespace AURA.Datos
{
    [Table(Name = "dbo.Asistencias")]
    internal sealed class AsistenciaFila
    {
        [Column(IsPrimaryKey = true)] public int SesionId { get; set; }
        [Column(IsPrimaryKey = true)] public int EstudianteId { get; set; }
        [Column] public string Estado { get; set; }
        [Column] public string Observacion { get; set; }
        [Column(IsVersion = true, DbType = "rowversion")] public byte[] VersionFila { get; set; }
    }

    public sealed partial class UnidadesSql
    {
        public void Guardar(string cuenta, int unidad, Clase sesion, System.Collections.Generic.IEnumerable<Marca> marcas)
        {
            var lote = new DataTable();
            lote.Columns.Add("EstudianteId", typeof(int));
            lote.Columns.Add("Estado", typeof(string));
            lote.Columns.Add("Nota", typeof(string));
            lote.Columns.Add("Esperada", typeof(byte[]));
            foreach (var m in marcas)
                lote.Rows.Add(m.Id, m.Estado, m.Nota, m.Version);

            // No se reutiliza la conexión tras cambiar al usuario sin login.
            var cadena = new SqlConnectionStringBuilder(conexion) { Pooling = false };
            using (var db = new SqlConnection(cadena.ConnectionString))
            using (var cmd = new SqlCommand("dbo.GuardarAsistencias", db))
            {
                db.Open();
                using (var limitar = new SqlCommand("EXECUTE AS USER='AuraRegistro' WITH NO REVERT", db))
                    limitar.ExecuteNonQuery();
                cmd.CommandType = CommandType.StoredProcedure;
                cmd.Parameters.Add("@Cuenta", SqlDbType.NVarChar, 128).Value = cuenta;
                cmd.Parameters.Add("@Unidad", SqlDbType.Int).Value = unidad;
                cmd.Parameters.Add("@Grupo", SqlDbType.Int).Value = sesion.GrupoId;
                cmd.Parameters.Add("@Semana", SqlDbType.Int).Value = sesion.Semana;
                cmd.Parameters.Add("@Dia", SqlDbType.Int).Value = sesion.DiaId;
                cmd.Parameters.Add("@Sesion", SqlDbType.Int).Value = sesion.Id;
                var tabla = cmd.Parameters.Add("@Marcas", SqlDbType.Structured);
                tabla.TypeName = "dbo.MarcasAula";
                tabla.Value = lote;
                cmd.ExecuteNonQuery();
            }
        }
    }
}
