using System;
using System.Web;
using System.Web.Mvc;
using System.Threading.Tasks;
using Microsoft.AspNet.Identity;
using Microsoft.Owin.Security;
using AURA.Datos;
using AURA.Presentacion.Models;

namespace AURA.Presentacion.Controllers
{


    public sealed class CuentaController : Controller
    {
        private const string Tipo = DefaultAuthenticationTypes.ApplicationCookie;
        private static readonly string Relleno = IdentidadHash();
        private static string IdentidadHash()
        {
            using (var users = Identidad.Abrir(Startup.Conexion))
                return users.PasswordHasher.HashPassword(Guid.NewGuid().ToString());
        }

        [AllowAnonymous, HttpGet]
        public ActionResult Login(string returnUrl)
        {
            return View(new LoginViewModel { Destino = returnUrl });
        }

        [AllowAnonymous, HttpPost, ValidateAntiForgeryToken]
        public async Task<ActionResult> Login()
        {
            var returnUrl = Request.Unvalidated.Form["returnUrl"];
            var modelo = new LoginViewModel { Destino = returnUrl };
            var correo = Request.Unvalidated.Form["correo"];
            var clave = Request.Unvalidated.Form["clave"];
            modelo.Correo = correo;
            modelo.Error = "No pudimos iniciar sesión. Revisa tus datos o vuelve a intentarlo más tarde.";
            if (string.IsNullOrWhiteSpace(correo) || correo.Length > 256 ||
                string.IsNullOrEmpty(clave) || clave.Length > 256) return View(modelo);

            using (var users = Identidad.Abrir(Startup.Conexion))
            {
                var cuenta = await users.FindByEmailAsync(correo.Trim().ToLowerInvariant());
                if (cuenta == null || string.IsNullOrEmpty(cuenta.PasswordHash) || !cuenta.Activo || await users.IsLockedOutAsync(cuenta.Id))
                {
                    users.PasswordHasher.VerifyHashedPassword(Relleno, clave);
                    return View(modelo);
                }
                if (!await users.CheckPasswordAsync(cuenta, clave))
                {
                    await users.AccessFailedAsync(cuenta.Id);
                    return View(modelo);
                }
                if (!(await users.ResetAccessFailedCountAsync(cuenta.Id)).Succeeded) return View(modelo);
                var identity = await users.CreateIdentityAsync(cuenta, Tipo);
                var alumno = identity.HasClaim(identity.RoleClaimType, "Estudiante");
                if (alumno && !new AlumnoSql(Startup.Conexion).Habilitado(cuenta.Id)) return View(modelo);
                Request.GetOwinContext().Authentication.SignIn(new AuthenticationProperties { IsPersistent = false }, identity);
                if (alumno)
                    return Redirect(Url.IsLocalUrl(returnUrl) && returnUrl.StartsWith(Url.Content("~/alumno/"), StringComparison.OrdinalIgnoreCase)
                        && returnUrl.IndexOfAny(new[] { '\\','\r','\n' }) < 0 ? returnUrl : "~/alumno");
                if (identity.HasClaim(identity.RoleClaimType, "Administrador"))
                    return Redirect(Url.IsLocalUrl(returnUrl) && returnUrl.StartsWith(Url.Content("~/admin/"), StringComparison.OrdinalIgnoreCase)
                        && returnUrl.IndexOfAny(new[] { '\\','\r','\n' }) < 0 ? returnUrl : "~/admin");
                if (!identity.HasClaim(identity.RoleClaimType, "Docente")) return Redirect("~/cuenta/login");
                return Redirect(Url.IsLocalUrl(returnUrl) && returnUrl.StartsWith(Url.Content("~/"),StringComparison.OrdinalIgnoreCase) && !returnUrl.Contains("\\") &&
                    !returnUrl.Contains("\r") && !returnUrl.Contains("\n") ? returnUrl : string.IsNullOrEmpty(returnUrl) ? "~/docente/dashboard" : "~/docente/unidades");
            }
        }

        protected override void OnException(ExceptionContext context)
        {
            if (context.Exception is HttpAntiForgeryException)
            {
                context.ExceptionHandled = true;
                context.Result = new HttpStatusCodeResult(400);
                return;
            }
            base.OnException(context);
        }

        [Authorize, HttpPost, ValidateAntiForgeryToken]
        public ActionResult Salir()
        {
            Request.GetOwinContext().Authentication.SignOut(Tipo);
            return Redirect("~/cuenta/login");
        }
    }
}


