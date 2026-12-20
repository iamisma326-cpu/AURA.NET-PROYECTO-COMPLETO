using System.Web;
using System.Web.Mvc;
using System.Web.Routing;

namespace AURA.Presentacion
{
    public class MvcApplication : HttpApplication
    {
        protected void Application_Error()
        {
            var error = Server.GetLastError();
            if (error != null) System.Diagnostics.Trace.TraceError("AURA {0} {1}", System.Guid.NewGuid(), error.GetType().Name);
        }

        protected void Application_Start()
        {
            GlobalFilters.Filters.Add(new RequireHttpsAttribute());
            GlobalFilters.Filters.Add(new AuthorizeAttribute());
            GlobalFilters.Filters.Add(new OutputCacheAttribute { NoStore = true, Duration = 0, VaryByParam = "*" });
            App_Start.RouteConfig.Registrar(RouteTable.Routes);
        }
    }
}
