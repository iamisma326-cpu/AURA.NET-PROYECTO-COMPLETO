using System;
using System.Data.Entity;
using Microsoft.AspNet.Identity;
using Microsoft.AspNet.Identity.EntityFramework;
using BCryptHash = BCrypt.Net.BCrypt;

namespace AURA.Datos
{
    public class Cuenta : IdentityUser
    {
        public bool Activo { get; set; }
        public int? UsuarioId { get; set; }
    }

    // Solo Identity utiliza EF. Las migraciones se ejecutan fuera del sitio.
    public class Identidad : IdentityDbContext<Cuenta>
    {
        static Identidad() { Database.SetInitializer<Identidad>(null); }
        public Identidad(string cadena) : base(cadena, false) { }

        public static UserManager<Cuenta> Abrir(string cadena)
        {
            var store = new UserStore<Cuenta>(new Identidad(cadena)) { DisposeContext = true };
            var manager = new UserManager<Cuenta>(store)
            {
                PasswordHasher = new HashInstitucional(),
                PasswordValidator = new PasswordValidator { RequiredLength = 12 },
                UserLockoutEnabledByDefault = true,
                MaxFailedAccessAttemptsBeforeLockout = 5,
                DefaultAccountLockoutTimeSpan = TimeSpan.FromMinutes(15)
            };
            manager.UserValidator = new UserValidator<Cuenta>(manager)
            {
                AllowOnlyAlphanumericUserNames = false, RequireUniqueEmail = true
            };
            return manager;
        }
    }

    internal sealed class HashInstitucional : IPasswordHasher
    {
        public string HashPassword(string password) => BCryptHash.EnhancedHashPassword(password, 12);
        public PasswordVerificationResult VerifyHashedPassword(string hash, string password) =>
            BCryptHash.EnhancedVerify(password, hash)
              ? PasswordVerificationResult.Success : PasswordVerificationResult.Failed;
    }
}
