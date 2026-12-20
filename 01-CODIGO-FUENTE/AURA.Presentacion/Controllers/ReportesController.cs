using System;
using System.Web.Mvc;
using System.Web.Security;
using System.Data.SqlClient;
using Microsoft.AspNet.Identity;
using AURA.Datos;
using AURA.Negocio;

namespace AURA.Presentacion.Controllers
{
    [Authorize]
    public sealed class ReportesController : Controller
    {
        [HttpGet]
        public ActionResult Index() => Consultar(false, null);

        [HttpPost, ValidateAntiForgeryToken, ActionName("Index")]
        public ActionResult Filtrar()
        {
            var form = Request.Unvalidated.Form;
            var texto = (form["buscar"] ?? "").Trim();
            if (texto.Length > 120) return new HttpStatusCodeResult(400);
            if (form["accion"] == "enviar") return Enviar(form["solicitud"]);
            return Consultar(form["accion"] == "excel", texto);
        }

        private string Proposito(int grupo, int semana) =>
            "AURA.Reporte." + User.Identity.GetUserId() + "." + grupo + "." + semana;

        private ActionResult Enviar(string token)
        {
            var datos=UnidadesSql.ParaWeb(Startup.Conexion);
            var docente=new ConsultaDocente(datos).AutorizarInstitucional(User);
            if (!docente.HasValue) return new HttpStatusCodeResult(403);
            int grupo, semana;
            if (!int.TryParse(Convert.ToString(RouteData.Values["grupo"]),out grupo) ||
                !int.TryParse(Convert.ToString(RouteData.Values["semana"]),out semana) || semana<1 || semana>15)
                return HttpNotFound();
            var agenda=datos.LeerCalendario(docente.Value,null);
            if (!agenda.Cursos.Exists(c=>c.Id==grupo)) return HttpNotFound();
            Guid solicitud;
            try
            {
                solicitud=new Guid(MachineKey.Unprotect(Convert.FromBase64String(token ?? ""),Proposito(grupo,semana)));
            }
            catch (Exception e) when (e is FormatException || e is ArgumentException || e is System.Security.Cryptography.CryptographicException)
            {
                return new HttpStatusCodeResult(400);
            }
            try
            {
                var id=datos.MandarReporte(User.Identity.GetUserId(),grupo,semana,solicitud);
                TempData["Recepcion"]="Administración recibió el reporte n.º " + id + " · Semana " + semana + ".";
                return Redirect("~/docente/reportes/" + grupo + "/" + semana);
            }
            catch (SqlException e) when (e.Number==50401 || e.Number==50402) { return HttpNotFound(); }
        }

        private ActionResult Consultar(bool excel, string texto)
        {
            var datos = UnidadesSql.ParaWeb(Startup.Conexion);
            var docente = new ConsultaDocente(datos).AutorizarInstitucional(User);
            if (!docente.HasValue) return new HttpStatusCodeResult(403);
            var agenda = datos.LeerCalendario(docente.Value, null);
            agenda.Nombre = agenda.Nombre ?? User.Identity.Name;
            var grupoRuta = RouteData.Values["grupo"];
            if (grupoRuta == null || grupoRuta == UrlParameter.Optional)
                return excel ? (ActionResult)HttpNotFound() : View("Index", new Reporte { Agenda = agenda });
            int grupo, semana = 0;
            var semanaRuta = RouteData.Values["semana"];
            if (!int.TryParse(grupoRuta.ToString(), out grupo) || grupo <= 0) return HttpNotFound();
            if (semanaRuta != null && semanaRuta != UrlParameter.Optional &&
                (!int.TryParse(semanaRuta.ToString(), out semana) || semana < 1 || semana > 15)) return HttpNotFound();
            var reporte = datos.ReporteGrupo(docente.Value, agenda, grupo, semana);
            if (reporte == null || (excel && semana == 0)) return HttpNotFound();
            reporte.Buscar = texto;
            if (!excel && semana>0)
                ViewBag.Solicitud=Convert.ToBase64String(MachineKey.Protect(Guid.NewGuid().ToByteArray(),Proposito(grupo,semana)));
            if (!excel) return View("Index", reporte);
            return File(ExcelSemanal.Crear(reporte), "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet",
                "AURA-UD" + reporte.Curso.UnidadId + "-Grupo" + grupo + "-Semana" + semana + ".xlsx");
        }

        protected override void OnException(ExceptionContext context)
        {
            if (context.Exception is SqlException)
            {
                Response.TrySkipIisCustomErrors=true;
                Response.StatusCode=503;
                context.ExceptionHandled=true;
                context.Result=Content("No se pudo confirmar la operación. Vuelve al reporte e inténtalo otra vez.", "text/plain");
                return;
            }
            if (context.Exception is HttpAntiForgeryException)
            {
                context.ExceptionHandled = true;
                context.Result = new HttpStatusCodeResult(400);
                return;
            }
            base.OnException(context);
        }
    }
}
