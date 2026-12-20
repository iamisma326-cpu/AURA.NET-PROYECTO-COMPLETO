using System;
using System.Data.SqlClient;
using System.Linq;
using System.Web.Security;
using Microsoft.AspNet.Identity;
using System.Web.Mvc;
using AURA.Datos;
using AURA.Negocio;

namespace AURA.Presentacion.Controllers
{
    [Authorize]
    public sealed class UnidadesController : Controller
    {
        private readonly UnidadesSql datos = UnidadesSql.ParaWeb(Startup.Conexion);

        // Los identificadores se toman de la ruta, nunca de los parámetros de consulta.
        private int? Numero(string nombre)
        {
            var valor = RouteData.Values[nombre];
            if (valor == null || valor == UrlParameter.Optional) return null;
            int numero;
            return int.TryParse(valor.ToString(), out numero) && numero > 0 ? numero : -1;
        }

        [HttpGet]
        public ActionResult Index() => Mostrar(null);

        [HttpPost, ActionName("Index"), ValidateAntiForgeryToken]
        public ActionResult Buscar()
        {
            if (!Numero("sesion").HasValue) return HttpNotFound();
            if (Request.Unvalidated.Form["operacion"] == "guardar") return Mostrar(null, true);
            var texto = (Request.Unvalidated.Form["buscar"] ?? "").Trim();
            if (texto.Length > 100) return new HttpStatusCodeResult(400);
            return Mostrar(texto);
        }

        private ActionResult Mostrar(string filtro, bool guardar = false)
        {
            var consulta = new ConsultaDocente(datos);
            var docente = consulta.AutorizarInstitucional(User);
            if (!docente.HasValue) return new HttpStatusCodeResult(403);

            var id = Numero("id");
            var grupo = Numero("grupo");
            var semana = Numero("semana");
            var dia = Numero("dia");
            var sesion = Numero("sesion");
            var unidad = id.HasValue ? consulta.Buscar(docente.Value, id.Value) : null;
            if (id.HasValue && unidad == null) return HttpNotFound();

            var modelo = datos.LeerCalendario(docente.Value, id);
            modelo.Unidades = consulta.Listar(docente.Value);
            modelo.Nombre = modelo.Nombre ?? User.Identity.Name;
            modelo.Panel = RouteData.Values.ContainsKey("panel");
            if (modelo.Panel) ViewBag.Indicadores = datos.Indicadores(docente.Value);
            modelo.Unidad = unidad;
            modelo.Semana = semana;
            modelo.Dia = dia;
            modelo.Sesion = sesion;
            if (grupo.HasValue)
            {
                modelo.Curso = modelo.Cursos.SingleOrDefault(c => c.Id == grupo && c.UnidadId == id);
                if (modelo.Curso == null || !semana.HasValue || semana < 1 || semana > 15)
                    return HttpNotFound();
                modelo.Clases = modelo.Clases.Where(c => c.GrupoId == grupo && c.Semana == semana &&
                    (!dia.HasValue || c.DiaId == dia) && (!sesion.HasValue || c.Id == sesion)).ToList();
                if (dia.HasValue && modelo.Clases.Count == 0) return HttpNotFound();
            }
            if (sesion.HasValue)
            {
                if (unidad == null || modelo.Curso == null || !dia.HasValue || modelo.Clases.Count != 1)
                    return HttpNotFound();
                modelo.Nomina = datos.LeerNomina(docente.Value, unidad.Id, modelo.Curso.Id,
                    semana.Value, dia.Value, sesion.Value, filtro);
                modelo.Filtro = filtro;
                var clase = modelo.Clases.Single();
                var cuenta = User.Identity.GetUserId();
                var proposito = "AURA.Registro." + cuenta + "." + Request.Path;
                if (guardar)
                {
                    if (!clase.Editable(modelo.Hoy)) return Mensaje(403, "La sesión está en modo de consulta.");
                    var form = Request.Unvalidated.Form;
                    try
                    {
                        var prueba = MachineKey.Unprotect(Convert.FromBase64String(form["contexto"] ?? ""), proposito);
                        if (prueba == null || prueba.Length != 1) return Mensaje(403, "Sesión inválida.");
                    }
                    catch (Exception e) when (e is FormatException || e is System.Security.Cryptography.CryptographicException || e is ArgumentException)
                    {
                        return Mensaje(403, "Vuelve a abrir la sesión antes de guardar.");
                    }
                    try
                    {
                        var marcas = RegistroManual.Validar(modelo.Nomina, form);
                        datos.Guardar(cuenta, unidad.Id, clase, marcas);
                        return Mensaje(200, "Asistencias guardadas.");
                    }
                    catch (ArgumentException e) { return Mensaje(400, e.Message); }
                    catch (SqlException e) when (e.Number >= 50201 && e.Number <= 50205)
                    {
                        if (e.Number == 50205) return Mensaje(409, "Otra persona modificó la asistencia. Revisa la versión guardada antes de volver a marcar.");
                        return Mensaje(403, "Comprueba que la sesión y las matrículas sigan habilitadas.");
                    }
                }
                if (clase.Editable(modelo.Hoy) && string.IsNullOrEmpty(filtro))
                    ViewBag.Contexto = Convert.ToBase64String(MachineKey.Protect(new byte[] { 1 }, proposito));
            }
            return View("Index", modelo);
        }

        private ActionResult Mensaje(int estado, string mensaje)
        {
            Response.StatusCode = estado;
            Response.TrySkipIisCustomErrors = true;
            return Json(new { mensaje });
        }

        protected override void OnException(ExceptionContext context)
        {
            if (context.Exception is HttpAntiForgeryException)
            {
                context.ExceptionHandled = true;
                context.Result = new HttpStatusCodeResult(400);
                return;
            }
            if (!(context.Exception is SqlException)) { base.OnException(context); return; }
            Response.StatusCode = 503;
            Response.TrySkipIisCustomErrors = true;
            context.ExceptionHandled = true;
            context.Result = View("Error");
        }
    }
}
