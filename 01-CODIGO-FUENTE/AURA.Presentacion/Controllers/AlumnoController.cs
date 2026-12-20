using System;
using System.Data.SqlClient;
using System.Web.Mvc;
using AURA.Datos;
using Microsoft.AspNet.Identity;

namespace AURA.Presentacion.Controllers
{
    [Authorize]
    public sealed class AlumnoController : Controller
    {
        [HttpGet]
        public ActionResult Index()
        {
            if (!User.IsInRole("Estudiante")) return new HttpStatusCodeResult(403);
            var seccion=Convert.ToString(RouteData.Values["seccion"]).ToLowerInvariant();
            if (seccion!="inicio" && seccion!="cursos" && seccion!="asistencias") return HttpNotFound();
            int? grupo=Numero("grupo"), semana=Numero("semana");
            if (grupo<=0 || semana<1 || semana>15 || (grupo.HasValue && seccion=="inicio") ||
                (semana.HasValue && !grupo.HasValue)) return HttpNotFound();
            var datos=new AlumnoSql(Startup.Conexion);
            var panel=datos.Leer(User.Identity.GetUserId(),grupo);
            if (panel==null) return HttpNotFound();
            if(seccion=="asistencias" && grupo.HasValue)
                ViewBag.Solicitudes=new FutSql(Startup.Conexion,User.Identity.GetUserId()).Leer("Estudiante");
            panel.Seccion=seccion;
            panel.Semana=semana;
            return View(panel);
        }

        private int? Numero(string clave)
        {
            var valor=RouteData.Values[clave];
            if (valor==null || valor==UrlParameter.Optional) return null;
            int n;
            return int.TryParse(valor.ToString(),out n) ? n : -1;
        }

        protected override void OnException(ExceptionContext context)
        {
            if (!(context.Exception is SqlException)) { base.OnException(context); return; }
            Response.TrySkipIisCustomErrors=true;
            Response.StatusCode=503;
            context.ExceptionHandled=true;
            context.Result=View("Error");
        }
    }
}
