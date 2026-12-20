using System;
using System.Collections.Generic;
using System.Collections.Specialized;
using System.Linq;
using AURA.Entidades;

namespace AURA.Negocio
{
    public static class RegistroManual
    {
        public static List<Marca> Validar(IReadOnlyList<EstudianteMatriculado> alumnos, NameValueCollection form)
        {
            var permitidos = alumnos.Where(a => a.Activa && a.Codigo != "FJ").Select(a => a.EstudianteId).ToArray();
            var ids = form.GetValues("alumno") ?? new string[0];
            if (permitidos.Length == 0 || ids.Length != permitidos.Length ||
                !new HashSet<string>(ids).SetEquals(permitidos.Select(id => id.ToString())))
                throw new ArgumentException("La nómina cambió o está incompleta. Revisa la sesión.");
            var lote = new List<Marca>();
            foreach (var id in permitidos)
            {
                var estado = form["marca_" + id];
                if (estado != "P" && estado != "F" && estado != "T")
                    throw new ArgumentException("Marca P, F o T para cada estudiante activo.");
                var nota = (form["nota_" + id] ?? "").Trim();
                if (nota.Length > 300 || (estado != "T" && nota.Length > 0))
                    throw new ArgumentException("Solo T admite una observación de hasta 300 caracteres.");
                var token = form["version_" + id];
                if (token == null || token.Length > 12) throw new ArgumentException("Versión inválida.");
                byte[] version = null;
                if (token != "")
                {
                    try { version = Convert.FromBase64String(token); }
                    catch (FormatException) { throw new ArgumentException("Versión inválida."); }
                    if (version.Length != 8) throw new ArgumentException("Versión inválida.");
                }
                lote.Add(new Marca { Id = id, Estado = estado == "P" ? "A" : estado,
                    Nota = nota.Length == 0 ? null : nota, Version = version });
            }
            return lote;
        }
    }
}
