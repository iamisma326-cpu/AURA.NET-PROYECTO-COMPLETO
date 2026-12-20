using System;
using System.Data.SqlClient;
using System.Linq;
using System.Web.Mvc;
using Microsoft.AspNet.Identity;
using AURA.Datos;
using AURA.Presentacion.Models;

namespace AURA.Presentacion.Controllers
{
    [SoloAdministrador]
    public sealed class AcademiaController : Controller
    {
        protected override void OnException(ExceptionContext context)
        {
            if (!(context.Exception is HttpAntiForgeryException)) { base.OnException(context); return; }
            context.Result=new HttpStatusCodeResult(400);
            context.ExceptionHandled=true;
        }

        private ActionResult Lista(string modulo,string mensaje=null,string codigo=null,string buscar=null,int pagina=1)
        {
            if(!Academia.Modulos.Contains(modulo) || pagina<1 || pagina>100000 || buscar?.Length>100) return HttpNotFound();
            var m=new Academia { Modulo=modulo,Mensaje=mensaje,Codigo=codigo,Buscar=buscar,Pagina=pagina };
            m.Filas=new AcademiaSql(Startup.Conexion).Leer(modulo,buscar,pagina,out m.Revision);
            return View("Index",m);
        }

        [HttpGet]
        public ActionResult Index(string modulo="periodos") => Lista(modulo);

        [HttpPost,ValidateAntiForgeryToken]
        public ActionResult Buscar(string modulo,string buscar,int pagina=1) => Lista(modulo,buscar:buscar,pagina:pagina);

        [HttpPost,ValidateAntiForgeryToken]
        public ActionResult Guardar(CambioAcademico c,bool confirmar=false)
        {
            if(c.Modulo=="roles" || c.Modulo=="auditoria") return new HttpStatusCodeResult(403);
            if(!Academia.Modulos.Contains(c.Modulo)) return HttpNotFound();
            c.Correo=c.Correo?.Trim().ToLowerInvariant();
            c.Nombre=c.Nombre?.Trim();
            c.Apellido=c.Apellido?.Trim();
            if(!confirmar || !ModelState.IsValid || c.Revision==null || c.Codigo<1 ||
               !new[]{"crear","editar","activar","desactivar","recuperar","vincular"}.Contains(c.Operacion) ||
               c.Nombre?.Length>150 || c.Apellido?.Length>120 || c.Correo?.Length>256 ||
               c.Inicio<TimeSpan.Zero || c.Fin>=TimeSpan.FromDays(1) ||
               new[]{c.Nombre,c.Apellido,c.Correo}.Any(x=>x!=null && x.Any(char.IsControl)))
                return Lista(c.Modulo,"Revise los datos y confirme la operación.");
            if((c.Operacion=="crear" || c.Operacion=="vincular") && (c.Modulo=="docentes" || c.Modulo=="estudiantes") &&
               !new System.ComponentModel.DataAnnotations.EmailAddressAttribute().IsValid(c.Correo??""))
                return Lista(c.Modulo,"Ingrese un correo institucional válido.");
            try
            {
                var codigo=new AcademiaSql(Startup.Conexion).Guardar(User.Identity.GetUserId(),c);
                return Lista(c.Modulo,"Cambio registrado.",codigo);
            }
            catch(SqlException ex)
            {
                System.Diagnostics.Trace.TraceError("Academia SQL {0}",ex.Number);
                return Lista(c.Modulo,ex.Number>=51200 && ex.Number<=51223 ? ex.Errors[0].Message :
                    "No se guardó. Compruebe códigos, duplicados, fechas y registros asociados.");
            }
        }

        [AllowAnonymous,HttpGet]
        public ActionResult Acceso() => View();

        [AllowAnonymous,HttpPost,ValidateAntiForgeryToken,ActionName("Acceso")]
        public ActionResult Restablecer(string codigo,string clave,string repetir)
        {
            if(codigo?.Length==64 && codigo.All(Uri.IsHexDigit) && !string.IsNullOrWhiteSpace(clave) &&
               clave.Length>=12 && clave.Length<=128 && clave==repetir)
            {
                try
                {
                    new AcademiaSql(Startup.Conexion).Canjear(codigo,clave);
                    return Redirect("~/cuenta/login");
                }
                catch(SqlException ex) { System.Diagnostics.Trace.TraceError("Acceso SQL {0}",ex.Number); }
                catch(InvalidOperationException) { ViewBag.Error="Código inválido o vencido."; return View("Acceso"); }
            }
            ViewBag.Error="Compruebe las contraseñas o solicite un código vigente.";
            return View("Acceso");
        }
    }
}




