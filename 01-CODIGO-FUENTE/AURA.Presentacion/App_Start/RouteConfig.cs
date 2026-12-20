using System.Web.Mvc;
using System.Web.Routing;
using AURA.Presentacion.Controllers;

namespace AURA.Presentacion.App_Start
{
    internal static class RouteConfig
    {
        internal static void Registrar(RouteCollection rutas)
        {
            System.Web.Http.GlobalConfiguration.Configure(api =>
            {
                api.IncludeErrorDetailPolicy = System.Web.Http.IncludeErrorDetailPolicy.Never;
                api.MessageHandlers.Add(new SeguridadApi());
                System.Web.Http.HttpRouteCollectionExtensions.MapHttpRoute(api.Routes,
                    "MisUnidades", "api/mis-unidades", new { controller = "MisUnidades" });
            });
            rutas.MapRoute("Cuenta", "cuenta/{action}", new { controller = "Cuenta", action = "Login" }, new { action = "Login|Salir" });
            rutas.IgnoreRoute("{resource}.axd/{*pathInfo}");
            rutas.MapRoute("Fut","fut/{action}/{id}",new {controller="Fut",action="Index",id=UrlParameter.Optional});
            rutas.MapRoute("Alumno", "alumno/{seccion}/{grupo}/{semana}", new { controller = "Alumno", action = "Index",
                seccion = "inicio", grupo = UrlParameter.Optional, semana = UrlParameter.Optional });
            rutas.MapRoute("Academia","academia/{action}",new {controller="Academia",action="Index"},new {action="Index|Guardar|Buscar|Acceso"});
            rutas.MapRoute("GuardarGestion", "admin/guardar", new { controller="Admin", action="Guardar" });
            rutas.MapRoute("Admin", "admin/{seccion}/{id}", new { controller = "Admin", action = "Index", seccion = "inicio", id = UrlParameter.Optional });
            rutas.MapRoute("Reportes", "docente/reportes/{grupo}/{semana}",
                new { controller = "Reportes", action = "Index", grupo = UrlParameter.Optional, semana = UrlParameter.Optional });
            rutas.MapRoute("Dashboard", "docente/dashboard", new { controller = "Unidades", action = "Index", panel = true });
            const string curso = "docente/unidades/{id}/grupo/{grupo}/semana/{semana}";
            var destino = new { controller = "Unidades", action = "Index" };
            rutas.MapRoute("Sesion", curso + "/dia/{dia}/sesion/{sesion}", destino);
            rutas.MapRoute("Dia", curso + "/dia/{dia}", destino);
            rutas.MapRoute("Semana", curso, destino);
            rutas.MapRoute("Unidades", "docente/unidades/{id}",
                new { controller = "Unidades", action = "Index", id = UrlParameter.Optional },
                new { id = @"\d*" });
            rutas.MapRoute("Inicio", "", new { controller = "Cuenta", action = "Login" });
        }
    }
}


