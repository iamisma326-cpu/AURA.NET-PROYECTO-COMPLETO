using System;
using System.Data.SqlClient;
using System.Linq;
using System.Security.Cryptography;
using System.Text;
using System.Web.Mvc;
using AURA.Datos;
using AURA.Entidades;
using Newtonsoft.Json;

namespace AURA.Presentacion.Controllers
{
    // Evita redirigir al login a una cuenta ya autenticada sin permiso.
    public sealed class SoloAdministradorAttribute : AuthorizeAttribute
    {
        public SoloAdministradorAttribute() { Roles = "Administrador"; }
        protected override void HandleUnauthorizedRequest(AuthorizationContext context)
        {
            if (context.HttpContext.User.Identity.IsAuthenticated)
                context.Result = new HttpStatusCodeResult(403);
            else base.HandleUnauthorizedRequest(context);
        }
    }

    [SoloAdministrador]
    public sealed class AdminController : Controller
    {
        [HttpPost,ValidateAntiForgeryToken]
        public ActionResult Guardar(string modulo,int? codigo,string valor,bool? estado)
        {
            valor=(valor ?? "").Trim();
            bool cuenta=modulo=="cuentas";
            if (!ModelState.IsValid || !estado.HasValue || valor.Length==0 || valor.Any(char.IsControl)
                || valor.Length>(cuenta ? 256 : 150) || (!cuenta && (codigo.GetValueOrDefault()<1 ||
                (modulo!="programas" && modulo!="unidades"))))
                return new HttpStatusCodeResult(400);
            try
            {
                UnidadesSql.ParaWeb(Startup.Conexion).GuardarGestion(
                    Microsoft.AspNet.Identity.IdentityExtensions.GetUserId(User.Identity),
                    modulo,codigo.GetValueOrDefault(),valor,estado.Value);
                TempData["Gestion"]="Cambio guardado y auditado.";
            }
            catch(SqlException ex)
            {
                System.Diagnostics.Trace.TraceError("GuardarGestion SQL {0}",ex.Number);
                TempData["Gestion"]="No se guardó el cambio. Verifique los datos, la operación y los permisos.";
            }
            return Redirect("~/admin/"+(cuenta ? "inicio" : modulo));
        }
        [HttpGet]
        public ActionResult Index() => Leer("", 1);

        [HttpPost,ActionName("Index"),ValidateAntiForgeryToken]
        public ActionResult Buscar()
        {
            var form = Request.Unvalidated.Form;
            int pagina;
            if (!int.TryParse(form["pagina"] ?? "1",out pagina) || pagina < 1 || pagina > 1000000)
                return new HttpStatusCodeResult(400);
            var texto=(form["buscar"] ?? "").Trim();
            if (texto.Length>120) return new HttpStatusCodeResult(400);
            return Leer(texto,pagina);
        }

        private ActionResult Leer(string texto,int pagina)
        {
            var seccion=RouteData.Values["seccion"].ToString().ToLowerInvariant();
            if (!Administracion.Secciones.ContainsKey(seccion)) return HttpNotFound();
            var recurso=RouteData.Values["id"];
            int? id=null;
            if (recurso!=null && recurso!=UrlParameter.Optional)
            {
                int n;
                if (seccion!="reportes" || !int.TryParse(recurso.ToString(),out n) || n<1) return HttpNotFound();
                id=n;
            }
            var p=new Administracion { Seccion=seccion, Buscar=texto, Pagina=pagina };
            var datos=UnidadesSql.ParaWeb(Startup.Conexion);
            if (seccion=="inicio") datos.Panel(p);
            else if (seccion=="reportes")
            {
                datos.Bandeja(p,id);
                if (id.HasValue)
                {
                    var r=p.Reporte;
                    if (r==null) return HttpNotFound();
                    using (var sha=SHA256.Create())
                        if (!sha.ComputeHash(Encoding.Unicode.GetBytes(r.Captura)).SequenceEqual(r.Huella)) return Error(409);
                    var c=JsonConvert.DeserializeObject<IndicadoresEnvio>(r.Captura);
                    if (c==null || c.Formato!=1 || c.Docente!=r.Docente || c.Grupo!=r.Grupo || c.Unidad!=r.Unidad ||
                        c.Semana!=r.Semana || c.Periodo!=r.Periodo || c.Destino!=r.Destino) return Error(409);
                    // SQL omite la propiedad al no haber alertas. También admite capturas anteriores.
                    if (c.Riesgos==null) c.Riesgos=new System.Collections.Generic.List<AlertaRecibida>();
                    p.Corte=c;
                }
            }
            else datos.Catalogo(p);
            if (pagina>p.Paginas) return HttpNotFound();
            return View("Index",p);
        }

        private ActionResult Error(int codigo)
        {
            Response.TrySkipIisCustomErrors=true;
            Response.StatusCode=codigo;
            return View("Error");
        }

        protected override void OnException(ExceptionContext context)
        {
            if (context.Exception is HttpAntiForgeryException) context.Result=new HttpStatusCodeResult(400);
            else if (context.Exception is SqlException || context.Exception is JsonException) context.Result=Error(503);
            else { base.OnException(context); return; }
            context.ExceptionHandled=true;
        }
    }
}


