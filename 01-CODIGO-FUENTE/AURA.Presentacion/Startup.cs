using System;
using System.Configuration;
using System.Security.Claims;
using System.Web.Helpers;
using AURA.Datos;
using Microsoft.AspNet.Identity;
using Microsoft.Owin;
using Microsoft.Owin.Host.SystemWeb;
using Microsoft.Owin.Security.Cookies;
using Microsoft.Owin.Extensions;
using Owin;

[assembly: OwinStartup(typeof(AURA.Presentacion.Startup))]
namespace AURA.Presentacion
{
    public class Startup
    {
        internal static string Conexion
        {
            get
            {
                if (ConfigurationManager.AppSettings["AuraProduccion"] != "1")
                    return ConfigurationManager.ConnectionStrings["Aura"].ConnectionString;
                var sql = new System.Data.SqlClient.SqlConnectionStringBuilder(Environment.GetEnvironmentVariable("AURA_SQL") ?? "");
                if (!sql.Encrypt || sql.TrustServerCertificate || sql.PersistSecurityInfo ||
                    !sql.DataSource.StartsWith("tcp:", StringComparison.OrdinalIgnoreCase) ||
                    string.IsNullOrWhiteSpace(sql.InitialCatalog) || sql.AttachDBFilename.Length != 0)
                    throw new ConfigurationErrorsException("Falta configurar SQL Server seguro.");
                return sql.ConnectionString;
            }
        }

        public void Configuration(IAppBuilder app)
        {
            if (ConfigurationManager.AppSettings["AuraProduccion"] == "1")
            {
                using(var db=new System.Data.SqlClient.SqlConnection(Conexion))
                using(var cmd=db.CreateCommand())
                {
                    db.Open();
                    cmd.CommandText=@"SELECT CASE WHEN IS_SRVROLEMEMBER('sysadmin')=0 AND IS_MEMBER('db_owner')=0
                        AND IS_MEMBER('AuraWeb')=1 AND USER_NAME()<>'dbo'
                        AND HAS_PERMS_BY_NAME(DB_NAME(),'DATABASE','CONTROL')=0
                        AND ISNULL(HAS_PERMS_BY_NAME('dbo.AspNetUserRoles','OBJECT','INSERT'),0)=0
                        AND ISNULL(HAS_PERMS_BY_NAME('dbo.Asistencias','OBJECT','DELETE'),0)=0
                        AND HAS_PERMS_BY_NAME('dbo.Administrar','OBJECT','EXECUTE')=1 THEN 1 ELSE 0 END";
                    if((int)cmd.ExecuteScalar()!=1)
                        throw new ConfigurationErrorsException("Identidad SQL incompatible con la aplicación.");
                }
                if (Environment.GetEnvironmentVariable("AURA_DATOS_REALES") == "1")
                {
                    using (var db = new System.Data.SqlClient.SqlConnection(Conexion))
                    using (var cmd = db.CreateCommand())
                    {
                        db.Open();
                        cmd.CommandText = "SELECT COUNT(*) FROM dbo.AspNetUsers WHERE Email LIKE '%@aura.test'";
                        if ((int)cmd.ExecuteScalar() != 0)
                            throw new ConfigurationErrorsException("Cuentas de ensayo en entorno institucional.");
                    }
                }
                AntiForgeryConfig.SuppressXFrameOptionsHeader = false;
            }
            AntiForgeryConfig.RequireSsl = true;
            AntiForgeryConfig.UniqueClaimTypeIdentifier = ClaimTypes.NameIdentifier;
            app.UseCookieAuthentication(new CookieAuthenticationOptions
            {
                AuthenticationType = DefaultAuthenticationTypes.ApplicationCookie,
                CookieName = ConfigurationManager.AppSettings["AuraDemo"] == "61" ? "__Host-AuraDemo61" : "__Host-Aura",
                CookiePath = "/",
                CookieHttpOnly = true,
                CookieSecure = CookieSecureOption.Always,
                CookieSameSite = Microsoft.Owin.SameSiteMode.Lax,
                CookieManager = new SystemWebCookieManager(),
                ExpireTimeSpan = TimeSpan.FromMinutes(30),
                SlidingExpiration = false,
                LoginPath = new PathString("/cuenta/login"),
                Provider = new CookieAuthenticationProvider
                {
                    OnApplyRedirect = ctx =>
                    {
                        if (!ctx.Request.Path.StartsWithSegments(new PathString("/api")))
                            ctx.Response.Redirect(ctx.RedirectUri);
                    },
                    OnValidateIdentity = async ctx =>
                    {
                        using (var users = Identidad.Abrir(Conexion))
                        {
                            var cuenta = await users.FindByIdAsync(ctx.Identity.GetUserId());
                            if (cuenta == null || !cuenta.Activo ||
                                cuenta.SecurityStamp != ctx.Identity.FindFirst("AspNet.Identity.SecurityStamp")?.Value ||
                                await users.IsLockedOutAsync(cuenta.Id))
                            {
                                ctx.RejectIdentity();
                                ctx.OwinContext.Authentication.SignOut(DefaultAuthenticationTypes.ApplicationCookie);
                                return;
                            }
                            var vigente = await users.CreateIdentityAsync(cuenta, DefaultAuthenticationTypes.ApplicationCookie);
                            if (vigente.HasClaim(vigente.RoleClaimType, "Estudiante") && !new AlumnoSql(Conexion).Habilitado(cuenta.Id))
                            {
                                ctx.RejectIdentity();
                                ctx.OwinContext.Authentication.SignOut(DefaultAuthenticationTypes.ApplicationCookie);
                                return;
                            }
                            ctx.ReplaceIdentity(vigente);
                        }
                    }
                }
            });
            app.UseStageMarker(PipelineStage.Authenticate);
        }
    }
}





