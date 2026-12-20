namespace AURA.Entidades
{
    public enum EstadoAsistencia { Presente, Falta, Tardanza, Pendiente, Justificada }

    public sealed class EstudianteMatriculado
    {
        public int EstudianteId { get; set; }
        public int GrupoId { get; set; }
        public int SesionId { get; set; }
        public string Nombres { get; set; }
        public string Apellidos { get; set; }
        public string Dni { get; set; }
        public bool Activa { get; set; }
        public string Codigo { get; set; }
        public string Observacion { get; set; }
        public byte[] VersionFila { get; set; }
        public EstadoAsistencia? Asistencia
        {
            get
            {
                switch (Codigo)
                {
                    case "A": return EstadoAsistencia.Presente;
                    case "P": return EstadoAsistencia.Pendiente;
                    case "T": return EstadoAsistencia.Tardanza;
                    case "F": return EstadoAsistencia.Falta;
                    case "FJ": return EstadoAsistencia.Justificada;
                    default: return null;
                }
            }
        }
    }
}

