using System.Collections.Generic;
using System.IO;
using System.Linq;
using AURA.Entidades;
using AURA.Negocio;

namespace AURA.Datos
{
    public sealed partial class UnidadesSql : ILectorUnidades
    {
        private readonly string conexion;
        private readonly TextWriter traza;

        public UnidadesSql(string conexion, TextWriter traza = null)
        {
            this.conexion = conexion;
            this.traza = traza;
        }

        private bool lecturaWeb;

        public static UnidadesSql ParaWeb(string cadena)
        {
            var opciones = new System.Data.SqlClient.SqlConnectionStringBuilder(cadena) { Pooling = false };
            return new UnidadesSql(opciones.ConnectionString) { lecturaWeb = true };
        }

        private AuraDataContext Abrir(bool bandeja = false)
        {
            var db = new AuraDataContext(conexion) { Log = traza };
            if (!lecturaWeb) return db;
            try
            {
                db.Connection.Open();
                using (var cmd = db.Connection.CreateCommand())
                {
                    cmd.CommandText = bandeja ? "EXECUTE AS USER='AuraBandeja' WITH NO REVERT" : "EXECUTE AS USER='AuraLectura' WITH NO REVERT";
                    cmd.ExecuteNonQuery();
                }
                return db;
            }
            catch { db.Dispose(); throw; }
        }

        public int? BuscarInstitucional(string cuentaId)
        {
            using (var db = Abrir())
                return (from cuenta in db.Cuentas
                        join usuario in db.Usuarios on cuenta.UsuarioId equals (int?)usuario.Id
                        join docente in db.Docentes on usuario.Id equals docente.UsuarioId
                        where cuenta.Id == cuentaId && cuenta.Activo && usuario.Activo && docente.Activo
                        select (int?)docente.Id).SingleOrDefault();
        }

        public int? BuscarDocente(string cuenta)
        {
            using (var db = Abrir())
            {
                return (from usuario in db.Usuarios
                        join docente in db.Docentes on usuario.Id equals docente.UsuarioId
                        where usuario.CuentaWindows == cuenta && usuario.Activo && docente.Activo
                        select (int?)docente.Id).SingleOrDefault();
            }
        }

        public IReadOnlyList<UnidadDidactica> Listar(int docenteId)
        {
            using (var db = Abrir())
                return UnidadesDe(db, docenteId).OrderBy(unidad => unidad.Nombre)
                    .ThenBy(unidad => unidad.Id).ToList();
        }

        public UnidadDidactica Buscar(int docenteId, int unidadId)
        {
            using (var db = Abrir())
                return UnidadesDe(db, docenteId).SingleOrDefault(unidad => unidad.Id == unidadId);
        }

        private static IQueryable<UnidadDidactica> UnidadesDe(AuraDataContext db, int docenteId)
        {
            return from asignacion in db.Asignaciones
                   join unidad in db.Unidades on asignacion.UnidadId equals unidad.Id
                   join docente in db.Docentes on asignacion.DocenteId equals docente.Id
                   join usuario in db.Usuarios on docente.UsuarioId equals usuario.Id
                   where asignacion.Activa && docente.Id == docenteId && docente.Activo && usuario.Activo
                   select new UnidadDidactica { Id = unidad.Id, Nombre = unidad.Nombre };
        }
    }
}





