using System;

namespace AURA.Negocio
{
    public static class RelojLima
    {
        // Identificador Windows de America/Lima en .NET Framework.
        private static readonly TimeZoneInfo Lima = TimeZoneInfo.FindSystemTimeZoneById("SA Pacific Standard Time");
        public static DateTime Fecha(DateTimeOffset instante) => TimeZoneInfo.ConvertTime(instante, Lima).Date;
    }
}
