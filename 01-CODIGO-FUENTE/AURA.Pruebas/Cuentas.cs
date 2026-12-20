using System;
using System.Data;
using System.Data.SqlClient;
using System.Transactions;
using AURA.Datos;
using Microsoft.AspNet.Identity;

namespace AURA.Pruebas
{
    internal static class Cuentas
    {
        // Entrada privada desde Aprovisionar.ps1, nunca argumentos de proceso.
        public static int Crear(string cadena)
        {
            if (!Console.IsInputRedirected) throw new InvalidOperationException("Usa Aprovisionar.ps1");
            using (var users = Identidad.Abrir(cadena))
            {
                foreach (var nombre in new[] { "admin", "docente1", "docente2", "estudiante" })
                {
                    var clave = Console.ReadLine();
                    var email = nombre + "@aura.test";
                    var rol = nombre == "admin" ? "Administrador" : nombre == "estudiante" ? "Estudiante" : "Docente";
                    int? perfil = rol == "Docente" ? (int?)int.Parse(nombre.Substring(7)) : null;
                    var cuenta = users.FindByEmail(email);
                    if (cuenta == null)
                    {
                        cuenta = new Cuenta { UserName = email, Email = email, Activo = true, UsuarioId = perfil };
                        Validar(users.Create(cuenta, clave));
                    }
                    if ((cuenta.UsuarioId != perfil && !(nombre == "estudiante" && cuenta.UsuarioId == 9101)) || !users.CheckPassword(cuenta, clave))
                        throw new InvalidOperationException("Cuenta previa incompatible: " + email);
                    if (!users.IsInRole(cuenta.Id, rol)) Validar(users.AddToRole(cuenta.Id, rol));
                    Console.WriteLine(email + " - " + rol);
                }
            }
            return 0;
        }

        public static int Alumnos(string cadena)
        {
            if (!Console.IsInputRedirected) throw new InvalidOperationException("Usa Aprovisionar.ps1 -Alumnos");
            var ids = new[] { 9101, 9102, 9103, 9104, 9201, 9202, 9203, 9204 };
            for (int i = 0; i < ids.Length; i++)
            {
                var correo = "estudiante" + (i == 0 ? "" : (i+1).ToString()) + "@aura.test";
                var clave = Console.ReadLine();
                if (string.IsNullOrEmpty(clave)) throw new InvalidOperationException("Credencial ausente");
                using (var tx = new TransactionScope())
                using (var users = Identidad.Abrir(cadena))
                {
                    var cuenta = users.FindByEmail(correo);
                    bool vincular = cuenta == null || !cuenta.UsuarioId.HasValue;
                    if (cuenta == null)
                    {
                        cuenta = new Cuenta { UserName=correo, Email=correo, Activo=true, UsuarioId=ids[i] };
                        Validar(users.Create(cuenta, clave));
                        Validar(users.AddToRole(cuenta.Id, "Estudiante"));
                    }
                    else
                    {
                        if (!users.CheckPassword(cuenta, clave) || !users.IsInRole(cuenta.Id, "Estudiante") ||
                            users.GetRoles(cuenta.Id).Count != 1 || (cuenta.UsuarioId.HasValue && cuenta.UsuarioId != ids[i]))
                            throw new InvalidOperationException("Cuenta previa incompatible: " + correo);
                        if (vincular)
                        {
                            cuenta.UsuarioId=ids[i];
                            Validar(users.Update(cuenta));
                            Validar(users.UpdateSecurityStamp(cuenta.Id));
                        }
                    }
                    if (vincular)
                    {
                        using (var db = new SqlConnection(cadena))
                        using (var cmd = new SqlCommand(@"UPDATE u SET Activo=1 FROM dbo.Usuarios u
                            JOIN dbo.PerfilesEstudiantes p ON p.EstudianteId=u.Id
                            WHERE u.Id=@id AND u.CuentaWindows=CONCAT('AURA-FICTICIO\alumno',@id)
                            AND NOT EXISTS(SELECT 1 FROM dbo.Docentes WHERE UsuarioId=@id)",db))
                        {
                            db.Open();
                            cmd.Parameters.Add("@id",SqlDbType.Int).Value=ids[i];
                            if (cmd.ExecuteNonQuery()!=1) throw new InvalidOperationException("Perfil ficticio incompatible");
                        }
                    }
                    tx.Complete();
                }
                Console.WriteLine(correo + " - perfil " + ids[i]);
            }
            return 0;
        }

        private static void Validar(IdentityResult resultado)
        {
            if (!resultado.Succeeded) throw new InvalidOperationException(string.Join(", ", resultado.Errors));
        }
    }
}

