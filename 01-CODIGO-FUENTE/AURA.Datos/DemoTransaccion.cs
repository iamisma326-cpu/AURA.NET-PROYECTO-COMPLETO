using System.Data;
using System.Data.SqlClient;

namespace AURA.Datos
{
    public static class DemoTransaccion
    {
        // Demostración sin efectos persistentes. Solo opera sobre su tabla temporal.
        public static string Probar(string cadena, string valor)
        {
            using (var conexion = new SqlConnection(cadena))
            {
                conexion.Open();
                using (var preparar = new SqlCommand("CREATE TABLE #PruebaAdo (Valor nvarchar(100) NOT NULL)", conexion))
                    preparar.ExecuteNonQuery();

                string observado;
                using (var transaccion = conexion.BeginTransaction())
                {
                    using (var insertar = new SqlCommand("INSERT INTO #PruebaAdo (Valor) VALUES (@valor)", conexion, transaccion))
                    {
                        insertar.Parameters.Add("@valor", SqlDbType.NVarChar, 100).Value = valor;
                        insertar.ExecuteNonQuery();
                    }
                    using (var consultar = new SqlCommand("SELECT Valor FROM #PruebaAdo", conexion, transaccion))
                        observado = (string)consultar.ExecuteScalar();
                    transaccion.Rollback();
                }
                using (var comprobar = new SqlCommand("SELECT COUNT(*) FROM #PruebaAdo", conexion))
                    if ((int)comprobar.ExecuteScalar() != 0)
                        throw new System.InvalidOperationException("El rollback dejó filas en la tabla temporal.");
                return observado;
            }
        }
    }
}
