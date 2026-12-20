using System;
using System.Data;
using System.Data.Linq.Mapping;
using System.Data.SqlClient;
using System.Linq;
using System.Security.Cryptography;
using System.Text;

namespace AURA.Datos
{
    [Table(Name="dbo.PanelGestion")]
    public class RegistroAcademico
    {
        [Column] public string Modulo {get;set;}
        [Column] public long Codigo {get;set;}
        [Column] public int Vinculo {get;set;}
        [Column] public string Detalle {get;set;}
        [Column] public bool Activo {get;set;}
    }

    [Table(Name="dbo.RevisionAcademica")]
    internal class ControlEdicion { [Column] public long Revision {get;set;} }

    public class CambioAcademico
    {
        public string Modulo {get;set;}
        public string Operacion {get;set;}
        public long? Revision {get;set;}
        public int Codigo {get;set;}
        public int Vinculo {get;set;}
        public string Nombre {get;set;}
        public string Apellido {get;set;}
        public string Correo {get;set;}
        public DateTime? Fecha {get;set;}
        public TimeSpan? Inicio {get;set;}
        public TimeSpan? Fin {get;set;}
        public int? Programa {get;set;}
        public int? Periodo {get;set;}
        public int? Docente {get;set;}
        public int? Unidad {get;set;}
        public int? Grupo {get;set;}
        public int? Horario {get;set;}
    }

    public sealed class AcademiaSql
    {
        readonly string cadena;
        public AcademiaSql(string cadena) { this.cadena=cadena; }

        public RegistroAcademico[] Leer(string modulo,string texto,int pagina,out long revision)
        {
            using(var db=new AuraDataContext(cadena))
            {
                revision=db.GetTable<ControlEdicion>().Single().Revision;
                var q=db.GetTable<RegistroAcademico>().Where(x=>x.Modulo==modulo);
                if(!string.IsNullOrWhiteSpace(texto))
                    q=q.Where(x=>x.Detalle.Contains(texto) || x.Codigo.ToString()==texto);
                var orden=modulo=="auditoria" ? q.OrderByDescending(x=>x.Detalle).ThenByDescending(x=>x.Codigo).ThenBy(x=>x.Vinculo) : q.OrderBy(x=>x.Codigo).ThenBy(x=>x.Vinculo).ThenBy(x=>x.Detalle);
                return orden.Skip(30*(pagina-1)).Take(31).ToArray();
            }
        }

        static byte[] Huella(string valor)
        {
            using(var sha=SHA256.Create()) return sha.ComputeHash(Encoding.UTF8.GetBytes(valor));
        }

        public string Guardar(string actor,CambioAcademico c)
        {
            string secreto=null;
            using(var db=new SqlConnection(cadena))
            using(var cmd=new SqlCommand("dbo.Administrar",db))
            {
                cmd.CommandType=CommandType.StoredProcedure;
                var p=cmd.Parameters;
                p.Add("@actor",SqlDbType.NVarChar,128).Value=actor;
                p.Add("@revision",SqlDbType.BigInt).Value=c.Revision.Value;
                p.Add("@m",SqlDbType.VarChar,20).Value=c.Modulo;
                p.Add("@op",SqlDbType.VarChar,12).Value=c.Operacion;
                p.Add("@id",SqlDbType.Int).Value=c.Codigo;
                p.Add("@b",SqlDbType.Int).Value=c.Vinculo;
                p.Add("@nombre",SqlDbType.NVarChar,150).Value=(object)c.Nombre??DBNull.Value;
                p.Add("@apellido",SqlDbType.NVarChar,120).Value=(object)c.Apellido??DBNull.Value;
                p.Add("@correo",SqlDbType.NVarChar,256).Value=(object)c.Correo??DBNull.Value;
                p.Add("@fecha",SqlDbType.Date).Value=(object)c.Fecha??DBNull.Value;
                p.Add("@inicio",SqlDbType.Time).Value=(object)c.Inicio??DBNull.Value;
                p.Add("@fin",SqlDbType.Time).Value=(object)c.Fin??DBNull.Value;
                p.Add("@programa",SqlDbType.Int).Value=c.Programa.GetValueOrDefault();
                p.Add("@periodo",SqlDbType.Int).Value=c.Periodo.GetValueOrDefault();
                p.Add("@docente",SqlDbType.Int).Value=c.Docente.GetValueOrDefault();
                p.Add("@unidad",SqlDbType.Int).Value=c.Unidad.GetValueOrDefault();
                p.Add("@grupo",SqlDbType.Int).Value=c.Grupo.GetValueOrDefault();
                p.Add("@horario",SqlDbType.Int).Value=c.Horario.GetValueOrDefault();
                if((c.Modulo=="docentes" || c.Modulo=="estudiantes") && (c.Operacion=="crear" || c.Operacion=="recuperar" || c.Operacion=="vincular"))
                {
                    var bytes=new byte[32];
                    using(var rng=RandomNumberGenerator.Create()) rng.GetBytes(bytes);
                    secreto=BitConverter.ToString(bytes).Replace("-","");
                    p.Add("@huella",SqlDbType.Binary,32).Value=Huella(secreto);
                }
                db.Open();
                cmd.ExecuteNonQuery();
                return secreto;
            }
        }

        public void Canjear(string codigo,string clave)
        {
            using(var db=new SqlConnection(cadena))
            using(var cmd=new SqlCommand("dbo.Canjear",db))
            {
                cmd.CommandType=CommandType.StoredProcedure;
                cmd.Parameters.Add("@huella",SqlDbType.Binary,32).Value=Huella(codigo);
                db.Open();
                cmd.CommandText="dbo.CodigoVigente";
                if((int)cmd.ExecuteScalar()!=1) throw new InvalidOperationException("Código inválido.");
                cmd.CommandText="dbo.Canjear";
                cmd.Parameters.Add("@hash",SqlDbType.NVarChar,256).Value=new HashInstitucional().HashPassword(clave);
                cmd.ExecuteNonQuery();
            }
        }
    }
}



