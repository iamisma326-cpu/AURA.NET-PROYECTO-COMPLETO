using System;
using System.Globalization;
using System.IO;
using System.Linq;
using ClosedXML.Excel;
using AURA.Negocio;

namespace AURA.Presentacion
{
    internal static class ExcelSemanal
    {
        private const string Azul = "0A4D68", Verde = "006F73", Claro = "E3F6F6";
        private static void Banda(IXLWorksheet hoja, int fila, int primera, int ultima, string texto, string color)
        {
            var rango = hoja.Range(fila, primera, fila, ultima);
            if (ultima > primera) rango.Merge();
            rango.FirstCell().Value = texto;
            rango.Style.Fill.BackgroundColor = XLColor.FromHtml("#" + color);
            rango.Style.Font.FontColor = XLColor.White;
            rango.Style.Font.Bold = true;
            rango.Style.Alignment.Vertical = XLAlignmentVerticalValues.Center;
            rango.Style.Alignment.Horizontal = XLAlignmentHorizontalValues.Center;
            hoja.Row(fila).Height = 25;
        }

        internal static byte[] Crear(Reporte r)
        {
            var es = CultureInfo.GetCultureInfo("es-PE");
            var alumnos = r.Activas.ToList();
            var ahora = TimeZoneInfo.ConvertTime(DateTimeOffset.UtcNow,
                TimeZoneInfo.FindSystemTimeZoneById("SA Pacific Standard Time"));
            using (var libro = new XLWorkbook())
            using (var salida = new MemoryStream())
            {
                var portada = libro.AddWorksheet("PORTADA");
                var matriz = libro.AddWorksheet("ASISTENCIA");
                foreach (var hoja in libro.Worksheets)
                {
                    hoja.ShowGridLines = false;
                    hoja.Style.Font.FontName = "Calibri";
                    hoja.Style.Font.FontSize = 11;
                    hoja.Style.Font.FontColor = XLColor.FromHtml("#254458");
                    hoja.Style.Alignment.Vertical = XLAlignmentVerticalValues.Center;
                    hoja.PageSetup.FitToPages(1, 0);
                    hoja.PageSetup.CenterHorizontally = true;
                }
                portada.Column(1).Width = 28;
                portada.Column(2).Width = 62;
                Banda(portada, 1, 1, 2, "AURA    /    ASISTENCIA SEMANAL", Azul);
                portada.Row(1).Height = 42;
                portada.Cell(1,1).Style.Font.FontSize = 17;
                Banda(portada, 2, 1, 2, "INSTITUTO DE EDUCACIÓN SUPERIOR TECNOLÓGICO PÚBLICO ARGENTINA", Verde);
                var campos = new[] { "Docente", "Unidad didáctica", "Programa", "Grupo", "Periodo", "Semana",
                    "Rango de fechas", "Estudiantes activos", "Sesiones", "Generado en Lima" };
                var valores = new[] { r.Agenda.Nombre, r.Curso.Nombre, r.Curso.Programa, r.Curso.Grupo, r.Curso.Periodo,
                    "", r.Inicio.ToString("dd/MM/yyyy") + " – " + r.Fin.ToString("dd/MM/yyyy"), "", "",
                    ahora.ToString("dd/MM/yyyy HH:mm", es) };
                for (int i = 0; i < campos.Length; i++)
                {
                    int f = i + 4;
                    portada.Row(f).Height = 32;
                    portada.Cell(f,1).Value = campos[i];
                    portada.Cell(f,1).Style.Font.Bold = true;
                    portada.Cell(f,1).Style.Fill.BackgroundColor = XLColor.FromHtml("#" + Claro);
                    portada.Cell(f,2).Value = valores[i];
                    portada.Cell(f,2).Style.Alignment.WrapText = true;
                }
                portada.Cell(9,2).Value = r.Semana;
                portada.Cell(11,2).Value = alumnos.Count;
                portada.Cell(12,2).Value = r.Sesiones.Count;
                Banda(portada, 15, 1, 2, "LECTURA DEL REPORTE", Azul);
                string[] notas = {
                    "P = Presente (A en SQL)    ·    F = Falta    ·    T = Tardanza    ·    FJ = Falta justificada",
                    "Pendiente histórico y Sin registrar quedan fuera del cálculo de riesgo.",
                    "Inasistencia = (faltas + grupos completos de tres tardanzas) / (P + F + T + FJ).",
                    "Alerta preventiva desde 25 %    ·    Riesgo de desaprobación desde 30 %.",
                    "Uso docente. Contiene datos personales. No distribuir fuera del grupo autorizado."
                };
                for (int i = 0; i < notas.Length; i++)
                {
                    portada.Range(i+16,1,i+16,2).Merge().FirstCell().Value = notas[i];
                    portada.Row(i+16).Height = 24;
                }
                int baseTotal = 4 + r.Sesiones.Count, fin = baseTotal + 7;
                matriz.PageSetup.PageOrientation = XLPageOrientation.Landscape;
                matriz.PageSetup.SetRowsToRepeatAtTop(1,8);
                matriz.SheetView.Freeze(8,3);
                matriz.Column(1).Width = 7;
                matriz.Column(2).Width = 36;
                matriz.Column(3).Width = 14;
                matriz.Columns(baseTotal, fin).Width = 11;
                matriz.Column(baseTotal+4).Width = 15;
                matriz.Column(baseTotal+5).Width = 17;
                matriz.Column(fin).Width = 29;
                Banda(matriz,1,1,fin,"AURA    /    ASISTENCIA    ·    SEMANA " + r.Semana,Azul);
                Banda(matriz,2,1,fin,r.Curso.Nombre + "    ·    " + r.Curso.Grupo + "    ·    " + r.Curso.Periodo,Verde);
                matriz.Cell(4,2).Value = r.Agenda.Nombre;
                matriz.Range(4,3,4,fin).Merge().FirstCell().Value = valores[6];
                matriz.Range(5,2,5,fin).Merge().FirstCell().Value = r.Sesiones.Count == 0 ?
                    "Sin sesiones programadas esta semana" : "P · Presente     F · Falta     T · Tardanza     FJ · Justificada     Pendiente · P histórico";
                Banda(matriz,7,1,3,"MATRÍCULA ACTIVA",Azul);
                Banda(matriz,7,baseTotal,fin,"TOTALES POR ESTUDIANTE",Azul);
                var cabecera = new[] { "N.º", "Estudiante", "DNI" };
                for (int i=0;i<3;i++) Banda(matriz,8,i+1,i+1,cabecera[i],Verde);
                int col=4;
                foreach (var grupo in r.Sesiones.GroupBy(c => c.Fecha))
                {
                    Banda(matriz,7,col,col+grupo.Count()-1,grupo.Key.ToString("ddd dd/MM/yyyy",es),Azul);
                    foreach (var clase in grupo)
                    {
                        matriz.Column(col).Width = 20;
                        Banda(matriz,8,col,col,clase.Horario,Verde);
                        col++;
                    }
                }
                var titulos = Totales.Marcas.Concat(new[] { "% inasist.", "Riesgo" }).ToArray();
                for (int i=0;i<titulos.Length;i++) Banda(matriz,8,baseTotal+i,baseTotal+i,titulos[i],Verde);
                int fila = 9;
                foreach (var alumno in alumnos)
                {
                    matriz.Row(fila).Height = 30;
                    if (fila % 2 == 1) matriz.Range(fila,1,fila,fin).Style.Fill.BackgroundColor = XLColor.FromHtml("#" + Claro);
                    matriz.Cell(fila,1).Value = fila-8;
                    matriz.Cell(fila,2).Value = alumno.Nombre;
                    matriz.Cell(fila,2).Style.Alignment.WrapText = true;
                    matriz.Cell(fila,3).Style.NumberFormat.Format = "@";
                    matriz.Cell(fila,3).Value = alumno.Dni ?? "";
                    for (int i=0;i<alumno.Estados.Length;i++)
                        matriz.Cell(fila,4+i).Value = Totales.Marcas[Totales.Indice(alumno.Estados[i])];
                    var total = alumno.Total;
                    for (int i=0;i<6;i++) matriz.Cell(fila,baseTotal+i).Value = total.Cantidades[i];
                    if (total.Inasistencia.HasValue)
                    {
                        matriz.Cell(fila,fin-1).Value = total.Inasistencia.Value / 100m;
                        matriz.Cell(fila,fin-1).Style.NumberFormat.Format = "0.0%";
                    }
                    else matriz.Cell(fila,fin-1).Value = "Sin datos";
                    matriz.Cell(fila,fin).Value = total.Riesgo;
                    fila++;
                }
                Banda(matriz,fila,1,baseTotal-1,"RESUMEN SEMANAL",Azul);
                var resumen=r.Total;
                for (int i=0;i<6;i++)
                {
                    var celda=matriz.Cell(fila,baseTotal+i);
                    celda.Value=resumen.Cantidades[i];
                    celda.Style.Font.Bold=true;
                    celda.Style.Fill.BackgroundColor=XLColor.FromHtml("#B2EBF2");
                }
                libro.SaveAs(salida);
                return salida.ToArray();
            }
        }
    }
}
