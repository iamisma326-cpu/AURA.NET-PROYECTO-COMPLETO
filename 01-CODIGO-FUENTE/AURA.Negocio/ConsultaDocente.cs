using System;
using System.Collections.Generic;
using System.Security.Principal;
using System.Security.Claims;
using AURA.Entidades;

namespace AURA.Negocio
{
    public interface ILectorUnidades
    {
        int? BuscarDocente(string cuenta);
        int? BuscarInstitucional(string cuentaId);
        IReadOnlyList<UnidadDidactica> Listar(int docenteId);
        UnidadDidactica Buscar(int docenteId, int unidadId);
    }

    public sealed class ConsultaDocente
    {
        private readonly ILectorUnidades lector;

        public ConsultaDocente(ILectorUnidades lector)
        {
            this.lector = lector;
        }

        public int? AutorizarInstitucional(IPrincipal principal)
        {
            var identidad = principal?.Identity as ClaimsIdentity;
            var id = identidad?.FindFirst(ClaimTypes.NameIdentifier)?.Value;
            if (identidad == null || !identidad.IsAuthenticated || !principal.IsInRole("Docente") ||
                string.IsNullOrEmpty(id)) return null;
            return lector.BuscarInstitucional(id);
        }

        // Compatibilidad con las pruebas Windows de la etapa 0.
        public int? Autorizar(IPrincipal principal)
        {
            var identidad = principal?.Identity;
            if (identidad == null || !identidad.IsAuthenticated || string.IsNullOrWhiteSpace(identidad.Name))
                return null;

            return lector.BuscarDocente(identidad.Name);
        }

        public IReadOnlyList<UnidadDidactica> Listar(int docenteId) => lector.Listar(docenteId);

        public UnidadDidactica Buscar(int docenteId, int unidadId) => lector.Buscar(docenteId, unidadId);
    }
}

