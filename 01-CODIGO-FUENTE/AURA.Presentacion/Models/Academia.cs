using AURA.Datos;
namespace AURA.Presentacion.Models
{
    public sealed class Academia
    {
        public static readonly string[] Modulos={"docentes","estudiantes","periodos","asignaciones","grupos","matriculas","horarios","sesiones","roles","auditoria"};
        public string Modulo,Mensaje,Codigo,Buscar;
        public int Pagina;
        public long Revision;
        public RegistroAcademico[] Filas;
    }
}

