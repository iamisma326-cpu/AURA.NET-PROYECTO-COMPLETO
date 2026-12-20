using System.Data.SqlClient;
using System.Linq;
using System.Net;
using System.Net.Http;
using System.Net.Http.Headers;
using System.Text;
using System.Threading;
using System.Threading.Tasks;
using System.Web.Http;
using AURA.Datos;
using AURA.Negocio;
using Newtonsoft.Json;

namespace AURA.Presentacion.Controllers
{
    public sealed class MisUnidadesController : ApiController
    {
        [Authorize, HttpGet]
        public HttpResponseMessage Get()
        {
            try
            {
                var consulta = new ConsultaDocente(UnidadesSql.ParaWeb(Startup.Conexion));
                var docente = consulta.AutorizarInstitucional(User);
                if (!docente.HasValue)
                    return Respuesta(HttpStatusCode.Forbidden, new { error = "Acceso exclusivo para docentes activos." });
                if (!string.IsNullOrEmpty(Request.RequestUri.Query))
                    return Respuesta(HttpStatusCode.BadRequest, new { error = "Esta consulta no acepta parámetros." });

                var unidades = consulta.Listar(docente.Value).Select(u => new { id = u.Id, nombre = u.Nombre });
                return Respuesta(HttpStatusCode.OK, new { unidades });
            }
            catch (SqlException)
            {
                return Respuesta(HttpStatusCode.ServiceUnavailable, new { error = "Consulta no disponible." });
            }
        }

        internal static HttpResponseMessage Respuesta(HttpStatusCode codigo, object valor)
        {
            return new HttpResponseMessage(codigo) {
                Content = new StringContent(JsonConvert.SerializeObject(valor), Encoding.UTF8, "application/json")
            };
        }
    }

    // MVC usa filtros distintos. La API aplica HTTPS y evita almacenar datos de la sesión.
    internal sealed class SeguridadApi : DelegatingHandler
    {
        protected override async Task<HttpResponseMessage> SendAsync(HttpRequestMessage request, CancellationToken token)
        {
            var respuesta = request.RequestUri.Scheme == "https"
                ? await base.SendAsync(request, token)
                : MisUnidadesController.Respuesta(HttpStatusCode.Forbidden, new { error = "Se requiere HTTPS." });
            if (respuesta.StatusCode == HttpStatusCode.Unauthorized)
            {
                respuesta.Dispose();
                respuesta = MisUnidadesController.Respuesta(HttpStatusCode.Unauthorized, new { error = "Inicia sesión." });
            }
            respuesta.Headers.CacheControl = new CacheControlHeaderValue { NoStore = true, Private = true };
            return respuesta;
        }
    }
}
