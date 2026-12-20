if ($Ensayo -cnotmatch '^AuraEnsayo_[a-f0-9]{32}$') { throw 'Se requiere copia aislada' }
function LeerDemo($sql){
    $res=sqlcmd -S '(localdb)\MSSQLLocalDB' -E -b -I -d $Ensayo -W -h -1 -Q "SET NOCOUNT ON; $sql"
    if($LASTEXITCODE){throw "Error de consulta $res"}
    ($res -join '').Trim()
}
function ValorDemo($r,$nombre){
    $m=[regex]::Match($r.Content,'name="'+$nombre+'" value="([^"]*)"')
    if(!$m.Success){throw "Falta $nombre"}
    [Net.WebUtility]::HtmlDecode($m.Groups[1].Value)
}
Verificar ((LeerDemo "SELECT COUNT(*) FROM sys.extended_properties WHERE class=0 AND name='AURA61'") -eq '1') 'Restauracion marcada AURA61'
Verificar ((LeerDemo "SELECT COUNT(*) FROM (SELECT GrupoId FROM DiasClase GROUP BY GrupoId HAVING COUNT(DISTINCT Semana)=15) g") -eq '2') 'Dos calendarios completos'
Verificar ((LeerDemo "SELECT COUNT(*) FROM Asistencias a JOIN Matriculas m ON a.EstudianteId=m.EstudianteId AND a.GrupoId=m.GrupoId WHERE m.Activa=0") -eq '0') 'Sin marcas de matricula inactiva'
Verificar ((LeerDemo "SELECT COUNT(*) FROM Asistencias WHERE EstudianteId=9101 AND Estado='T'") -eq '3') 'Tres tardanzas de Alma'
. "$PSScriptRoot\Api.ps1"
Verificar ($panelApi.Content.Contains('BD_AURA_DEMO')) 'Distintivo demo'
$hoy=LeerDemo "SELECT TOP 1 CONCAT('/docente/unidades/202/grupo/',d.GrupoId,'/semana/',d.Semana,'/dia/',d.Id,'/sesion/',s.Id) FROM DiasClase d JOIN Sesiones s ON s.DiaId=d.Id JOIN Grupos g ON g.Id=d.GrupoId WHERE g.DocenteId=2 AND d.Fecha=CONVERT(date,SYSDATETIMEOFFSET() AT TIME ZONE 'SA Pacific Standard Time')"
if(!$hoy){throw 'Falta sesion de hoy'}
$pagina=Solicitar $hoy
Verificar ($pagina.Content.Contains('marca_9201') -and !$pagina.Content.Contains('marca_9204')) 'Sesion editable solo para activos'
$formDemo=@{operacion='guardar';contexto=(ValorDemo $pagina 'contexto');__RequestVerificationToken=(Token $pagina);alumno=@('9201','9202','9203');marca_9201='P';marca_9202='F';marca_9203='T';nota_9203='Transporte'}
foreach($a in $formDemo.alumno){$formDemo["version_$a"]=ValorDemo $pagina "version_$a"}
$partes=foreach($k in $formDemo.Keys){foreach($v in $formDemo[$k]){"$k="+[uri]::EscapeDataString($v)}}
Verificar ((Solicitar $hoy ($partes -join '&')).StatusCode -eq 200 -and (Solicitar $hoy).Content.Contains('value="T" checked')) 'PFT guardado en ensayo y recarga'
$null=Entrar estudiante
Verificar ((Solicitar '/alumno/asistencias/1').Content.Contains('5 %')) 'Alma 3T equivalen a 1 de 20'
$null=Entrar estudiante2
Verificar ((Solicitar '/alumno/asistencias/1').Content.Contains('25 %') -and (Solicitar '/alumno/asistencias/1').Content.Contains('Alerta preventiva')) 'Bruno preventivo'
$null=Entrar estudiante4
$antesDemo=[Net.WebUtility]::HtmlDecode((Solicitar '/alumno/asistencias/1').Content)
Verificar ($antesDemo.Contains('30 %') -and $antesDemo.Contains('Riesgo de desaprobación')) 'Diego riesgo 30'
$misFut=(Solicitar '/fut').Content
foreach($estadoFut in 'Pendiente','Rechazada','Aprobada','Aplicada por el docente'){Verificar ($misFut.Contains($estadoFut)) "FUT $estadoFut"}
$nueva=Solicitar '/fut/nueva/61106'
$formDemo=@{texto='Participacion en feria ficticia';marca=(ValorDemo $nueva 'marca');clave=(ValorDemo $nueva 'clave');__RequestVerificationToken=(Token $nueva)}
Verificar ((Solicitar '/fut/enviar/61106' $formDemo).StatusCode -eq 302) 'Solicitud de semana 6'
$idDemo=LeerDemo "SELECT Id FROM JustificacionesFUT WHERE SesionId=61106 AND EstudianteId=9104 AND Estado='Pendiente'"
$null=Entrar admin
$buzon=(Solicitar '/admin/reportes').Content
Verificar ($buzon.Contains('/admin/reportes/1') -and $buzon.Contains('/admin/reportes/2')) 'Dos reportes recibidos'
$decidir=@{accion='Aprobar';texto='Demo aprobada';__RequestVerificationToken=(Token (Solicitar '/fut'))}
Verificar ((Solicitar "/fut/decidir/$idDemo" $decidir).StatusCode -eq 302) 'Administrador aprueba'
$null=Entrar docente1
$urlDemo='/docente/reportes/1/6'
$informe=Solicitar $urlDemo
$excel=LeerExcel $urlDemo $informe
Verificar ($excel.Hojas -eq 'PORTADA,ASISTENCIA' -and $excel.Celdas.Values -contains 'F') 'Excel anterior con falta'
$alertasDemo=Solicitar '/fut'
Verificar ($alertasDemo.Content.Contains("/fut/aplicar/$idDemo") -and (Solicitar "/fut/aplicar/$idDemo" @{__RequestVerificationToken=(Token $alertasDemo)}).StatusCode -eq 302) 'Docente aplica FJ'
Verificar ((LeerDemo "SELECT COUNT(*) FROM JustificacionesFUT f JOIN AuditoriaAsistencias a ON a.Id=f.Aplicacion JOIN NotificacionesDocentes n ON n.FutId=f.Id WHERE f.Id=$idDemo AND a.EstadoAntes='F' AND a.EstadoDespues='FJ' AND n.AtendidaUtc IS NOT NULL") -eq '1') 'Auditoria y alerta atendida'
$informe=Solicitar $urlDemo
$excel=LeerExcel $urlDemo $informe
Verificar ($excel.Celdas.Values -contains 'FJ') 'Excel actualizado'
Verificar ((Solicitar $urlDemo @{accion='enviar';solicitud=(ValorDemo $informe 'solicitud');__RequestVerificationToken=(Token $informe)}).StatusCode -eq 302 -and (LeerDemo 'SELECT COUNT(*) FROM ReportesAcademicos') -eq '3') 'Nuevo reporte entregado'
$null=Entrar estudiante4
$resumenDemo=(Solicitar '/alumno/asistencias/1').Content
Verificar ($resumenDemo.Contains('25 %') -and $resumenDemo.Contains('Alerta preventiva')) 'Riesgo de Diego actualizado al 25'
