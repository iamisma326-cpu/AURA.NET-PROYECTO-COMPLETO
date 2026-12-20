using System;
using System.Configuration;
using System.Data.SqlClient;
using System.Drawing;
using System.Drawing.Imaging;
using System.IO;
using System.Linq;
using System.Web;
using System.Web.Mvc;
using Microsoft.AspNet.Identity;
using AURA.Datos;

namespace AURA.Presentacion.Controllers
{
    [Authorize]
    public sealed class FutController : Controller
    {
        private FutSql Datos => new FutSql(Startup.Conexion,User.Identity.GetUserId());
        private string Rol => new[]{"Administrador","Docente","Estudiante"}.FirstOrDefault(User.IsInRole);
        private bool Obligatorio => ConfigurationManager.AppSettings["FutAdjuntoObligatorio"]!="false";

        [HttpGet]
        public ActionResult Index()
        {
            if(Rol==null) return new HttpStatusCodeResult(403);
            return Panel();
        }

        private ActionResult Panel(FaltaFut falta=null,string error=null)
        {
            ViewBag.Falta=falta;
            ViewBag.Obligatorio=Obligatorio;
            ViewBag.Rol=Rol;
            ViewBag.Error=error;
            return View("Index",Datos.Leer(Rol));
        }

        [HttpGet]
        public ActionResult Nueva(int? id)
        {
            if(Rol!="Estudiante") return new HttpStatusCodeResult(403);
            var falta=Datos.Falta(id??0);
            if(falta==null) return Panel(null,"Falta no disponible. Comprueba tus solicitudes activas.");
            return Panel(falta);
        }

        [HttpGet]
        public ActionResult Descargar(Guid? id)
        {
            if(Rol!="Administrador" && Rol!="Estudiante") return new HttpStatusCodeResult(403);
            var datos=Datos.Documento(id??Guid.Empty);
            if(datos==null) return HttpNotFound();
            Response.Headers["X-Content-Type-Options"]="nosniff";
            return File(datos,"application/octet-stream",id+".png");
        }

        [HttpPost,ValidateAntiForgeryToken]
        public ActionResult Enviar(int? id,string texto,HttpPostedFileBase archivo,Guid? clave,string marca)
        {
            if(Rol!="Estudiante") return new HttpStatusCodeResult(403);
            var falta=Datos.Falta(id??0);
            if(falta==null || !clave.HasValue || clave==Guid.Empty || marca!=Convert.ToBase64String(falta.Marca))
                return Fallo(409,"Falta no disponible o ya solicitada.");
            var imagen=Imagen(archivo);
            if(!TextoValido(texto) || (imagen==null && (archivo!=null || Obligatorio)))
            {
                Response.StatusCode=400;
                Response.TrySkipIisCustomErrors=true;
                ViewBag.Texto=texto;
                return Panel(falta,"Revisa el motivo y vuelve a seleccionar un PNG válido de hasta 2 MiB y 3000 × 3000 píxeles.");
            }
            Datos.Tramitar("Enviar",falta.SesionId,texto.Trim(),imagen,clave,falta.Marca);
            return Confirmar("Solicitud registrada.");
        }

        [HttpPost,ValidateAntiForgeryToken]
        public ActionResult Decidir(int? id,string accion,string texto)
        {
            if(Rol!="Administrador") return new HttpStatusCodeResult(403);
            if((accion!="Aprobar" && accion!="Rechazar") || !TextoValido(texto))
                return Fallo(400,"Indica la decisión y una respuesta válida.");
            if(!Datos.Leer(Rol,id??0).Any(x=>x.Estado=="Pendiente"))
                return Fallo(409,"La solicitud ya no admite decisiones.");
            Datos.Tramitar(accion,id.Value,texto.Trim());
            return Confirmar(accion=="Aprobar"?"Aprobación registrada y alerta enviada.":"Rechazo registrado.");
        }

        [HttpPost,ValidateAntiForgeryToken]
        public ActionResult Aplicar(int? id)
        {
            if(Rol!="Docente" || !Datos.Leer(Rol,id??0).Any(x=>x.Estado=="Aprobada" || x.Estado=="Aplicada"))
                return new HttpStatusCodeResult(403);
            Datos.Tramitar("Aplicar",id.Value);
            return Confirmar("FJ aplicada. La asistencia está actualizada.");
        }

        private ActionResult Confirmar(string mensaje)
        {
            TempData["Fut"]=mensaje;
            return Redirect("~/fut");
        }

        private static bool TextoValido(string texto) => !string.IsNullOrWhiteSpace(texto) && texto.Length<=1000;

        private static byte[] Imagen(HttpPostedFileBase archivo)
        {
            const int limite=2097152;
            if(archivo==null || archivo.ContentLength<24 || archivo.ContentLength>limite ||
               !archivo.FileName.EndsWith(".png",StringComparison.OrdinalIgnoreCase)) return null;
            var flujo=archivo.InputStream;
            var cabecera=new BinaryReader(flujo).ReadBytes(24);
            if(cabecera.Length!=24 || BitConverter.ToString(cabecera,0,16)!="89-50-4E-47-0D-0A-1A-0A-00-00-00-0D-49-48-44-52") return null;
            foreach(int i in new[]{16,20})
            {
                int lado=System.Net.IPAddress.NetworkToHostOrder(BitConverter.ToInt32(cabecera,i));
                if(lado<1 || lado>3000) return null;
            }
            flujo.Position=0;
            try
            {
                using(var original=Image.FromStream(flujo,false,true))
                using(var copia=new Bitmap(original))
                using(var salida=new MemoryStream())
                {
                    copia.Save(salida,ImageFormat.Png);
                    return salida.Length<=limite ? salida.ToArray() : null;
                }
            }
            catch(Exception ex) when(ex is ArgumentException || ex is OutOfMemoryException || ex is System.Runtime.InteropServices.ExternalException)
            { return null; }
        }

        private ActionResult Fallo(int codigo,string mensaje)
        {
            Response.StatusCode=codigo;
            Response.TrySkipIisCustomErrors=true;
            return Content(mensaje+" Vuelve a la bandeja FUT para actualizar.","text/plain");
        }

        protected override void OnException(ExceptionContext context)
        {
            if(context.Exception is HttpAntiForgeryException || context.Exception is HttpRequestValidationException)
                context.Result=Fallo(400,"Formulario no válido.");
            else if(context.Exception is SqlException sql)
                context.Result=sql.Number==50501 ? Fallo(403,"Sin permiso.") :
                    Fallo(409,"No se pudo confirmar la operación. Comprueba el estado de la solicitud.");
            else { base.OnException(context); return; }
            context.ExceptionHandled=true;
        }
    }
}
