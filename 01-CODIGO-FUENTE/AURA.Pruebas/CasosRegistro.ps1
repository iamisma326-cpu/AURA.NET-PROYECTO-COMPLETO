if ($Ensayo -notmatch '^AuraEnsayo_[a-f0-9]{32}$') { throw 'Solo en copia aislada' }
function ConsultarCopia($consulta) {
    $res = sqlcmd -S '(localdb)\MSSQLLocalDB' -d $Ensayo -E -I -b -W -h -1 -Q "SET NOCOUNT ON; $consulta"
    if ($LASTEXITCODE) { throw "Error SQL en la copia: $res" }
    return ($res -join '').Trim()
}
function Campo($html,$nombre) {
    $m = [regex]::Match($html,'name="'+$nombre+'" value="([^"]*)"')
    if (!$m.Success) { throw "Falta campo $nombre" }
    [Net.WebUtility]::HtmlDecode($m.Groups[1].Value)
}
function Lote($pagina) {
    $form = @{operacion='guardar';contexto=(Campo $pagina.Content 'contexto');__RequestVerificationToken=(Token $pagina);
        alumno=@('9201','9202','9203');marca_9201='P';marca_9202='F';marca_9203='T';nota_9203='Transporte'}
    foreach ($idAlumno in $form.alumno) { $form["version_$idAlumno"] = Campo $pagina.Content "version_$idAlumno" }
    return $form
}
function Enviar($form,$destino=$ruta) {
    $partes = foreach ($k in $form.Keys) {
        foreach ($v in $form[$k]) { "$k=" + [uri]::EscapeDataString([string]$v) }
    }
    Solicitar $destino ($partes -join '&')
}
function ContarAuditoria { ConsultarCopia 'SELECT COUNT(*) FROM dbo.AuditoriaAsistencias WHERE SesionId=902' }
$null = ConsultarCopia "DECLARE @h date=CONVERT(date,SYSDATETIMEOFFSET() AT TIME ZONE 'SA Pacific Standard Time');
 INSERT dbo.PeriodosAcademicos VALUES(902,'Ensayo asistencia',@h);
 INSERT dbo.Grupos VALUES(902,'Ensayo',1,902,2,202);
 INSERT dbo.DiasClase VALUES(902,902,902,@h,@h,1,1);
 INSERT dbo.Sesiones(Id,DiaId,HorarioId,Tema) VALUES(902,902,1,'Ensayo'),(903,902,2,'Otra');
 INSERT dbo.Matriculas(GrupoId,EstudianteId,Activa) SELECT 902,EstudianteId,Activa FROM dbo.Matriculas WHERE GrupoId=2;"
$ruta = '/docente/unidades/202/grupo/902/semana/1/dia/902/sesion/902'
if ($env:AURA_SOLO_FUT -eq '1') {
    $null=ConsultarCopia "INSERT Asistencias(SesionId,EstudianteId,GrupoId,DiaId,Estado) VALUES(902,9203,902,902,'F')"
    . "$PSScriptRoot\Fut.ps1"
    return
}
$null = Entrar 'docente2'
$pagina = Solicitar $ruta
$original = Lote $pagina
$historica='/docente/unidades/202/grupo/2/semana/1/dia/21/sesion/211'
Verificar ((Enviar $original $historica).StatusCode -eq 403) 'Rechazo de escritura historica'
Verificar ($pagina.Content -notmatch 'marca_9204' -and $pagina.Content -match 'marca_9201') 'Controles solo para activos'
$f = $original.Clone(); $f.Remove('__RequestVerificationToken')
Verificar ((Enviar $f).StatusCode -eq 400) 'CSRF en registro'
Verificar ((Enviar $original ($ruta -replace '/902$','/903')).StatusCode -eq 403) 'Formulario de otra sesion'
foreach ($mal in 'FJ','A','X') {
    $f = $original.Clone(); $f.marca_9201=$mal
    Verificar ((Enviar $f).StatusCode -eq 400) "Rechazo del boton $mal"
}
$f=$original.Clone(); $f.nota_9201='indebida'
Verificar ((Enviar $f).StatusCode -eq 400) 'Observacion fuera de T'
foreach ($extra in '9204','9101','9201') {
    $f=$original.Clone(); $f.alumno=@('9201','9202',$extra)
    Verificar ((Enviar $f).StatusCode -eq 400) "Alumno inactivo, ajeno o repetido $extra"
}
$f=$original.Clone(); $f.alumno=@('9201','9202')
Verificar ((Enviar $f).StatusCode -eq 400 -and (ContarAuditoria) -eq '0') 'Lote incompleto sin escrituras'
# La restricción existe solo en la copia y falla después de insertar las marcas.
$null=ConsultarCopia "ALTER TABLE AuditoriaAsistencias ADD CONSTRAINT CK_EnsayoError CHECK(SesionId<>902)"
$fallo=$false
try { $null=Enviar $original } catch { $fallo=$_.Exception.Message -match 'datos académicos|Consulta pendiente|servicio académico' }
Verificar ($fallo -and (ConsultarCopia 'SELECT COUNT(*) FROM Asistencias WHERE SesionId=902') -eq '0' -and (ContarAuditoria) -eq '0') 'Rollback tras error en auditoria'
$null=ConsultarCopia "ALTER TABLE AuditoriaAsistencias DROP CONSTRAINT CK_EnsayoError"
$okGuardado = Enviar $original
Verificar ($okGuardado.StatusCode -eq 200 -and (ContarAuditoria) -eq '3') 'Guardado transaccional PFT'
Verificar ((ConsultarCopia "SELECT STRING_AGG(Estado,',') WITHIN GROUP(ORDER BY EstudianteId) FROM Asistencias WHERE SesionId=902") -eq 'A,F,T') 'P visual almacena A'
$pagina = Solicitar $ruta
Verificar ($pagina.Content -match 'Transporte' -and $pagina.Content -match 'Presente' -and $pagina.Content -match 'Tardanza' -and $pagina.Content -match 'Falta') 'Lectura persistente tras recargar'
Verificar ((Enviar $original).StatusCode -eq 200 -and (ContarAuditoria) -eq '3') 'Reintento de alta sin duplicados'
Verificar ($pagina.Content -match 'name="marca_9201" value="P" checked' -and $pagina.Content -match 'name="marca_9202" value="F" checked' -and $pagina.Content -match 'name="marca_9203" value="T" checked') 'Razor preselecciona P F T al recargar'
ProbarMarcasPersonales $false
$reportePft=Solicitar '/docente/reportes/902/1'
Verificar ([Net.WebUtility]::HtmlDecode($reportePft.Content) -match 'P · Presente</td>' -and [Net.WebUtility]::HtmlDecode($reportePft.Content) -match 'T · Tardanza</td>' -and [Net.WebUtility]::HtmlDecode($reportePft.Content) -match 'F · Falta</td>') 'Estados A F T en historial'
$envioUrl='/docente/reportes/902/1'
$envio=@{accion='enviar';solicitud=(Campo $reportePft.Content 'solicitud');__RequestVerificationToken=(Token $reportePft)}
function NumeroEnvios { ConsultarCopia 'SELECT COUNT(*) FROM ReportesAcademicos WHERE GrupoId=902' }
Verificar ((Solicitar $envioUrl @{accion='enviar'}).StatusCode -eq 400) 'Envio sin token'
Verificar ((Solicitar '/docente/reportes/1/1' $envio).StatusCode -eq 404) 'Envio de grupo ajeno'
Verificar ((Solicitar '/docente/reportes/902/2' $envio).StatusCode -eq 400) 'Clave ligada a semana'
$null=ConsultarCopia "ALTER TABLE ReportesAcademicos ADD CONSTRAINT CK_EnsayoReporte CHECK(GrupoId<>902)"
$falloEnvio=$false
try { $null=Solicitar $envioUrl $envio } catch { $falloEnvio=$_.Exception.Message -match 'No se pudo confirmar' }
Verificar ($falloEnvio -and (NumeroEnvios) -eq '0') 'Error transaccional sin recepcion'
$null=ConsultarCopia "ALTER TABLE ReportesAcademicos DROP CONSTRAINT CK_EnsayoReporte"
$redir=Solicitar $envioUrl $envio
Verificar ($redir.StatusCode -eq 302 -and (NumeroEnvios) -eq '1') 'Envio docente confirmado tras commit'
$acuse=Solicitar $envioUrl
Verificar ($acuse.Content -match 'recibi.+reporte') 'Acuse de recepcion'
$idEnvio=ConsultarCopia 'SELECT Id FROM ReportesAcademicos WHERE GrupoId=902'
Verificar ((Solicitar $envioUrl $envio).StatusCode -eq 302 -and (NumeroEnvios) -eq '1') 'Reintento misma solicitud'
$otraClave=$envio.Clone(); $otraClave.solicitud=Campo $acuse.Content 'solicitud'
Verificar ((Solicitar $envioUrl $otraClave).StatusCode -eq 302 -and (NumeroEnvios) -eq '1') 'Misma captura con nueva solicitud'
Verificar ((ConsultarCopia "SELECT COUNT(*) FROM ReportesAcademicos WHERE GrupoId=902 AND Huella=HASHBYTES('SHA2_256',Captura) AND JSON_VALUE(Captura,'$.F')='1' AND JSON_VALUE(Captura,'$.T')='1' AND JSON_VALUE(Captura,'$.A')='1' AND Captura NOT LIKE '%00234567%'") -eq '1') 'Huella y datos semanales sin DNI'
$previo = Lote $pagina
$f=$previo.Clone(); $f.nota_9203='Cambio de motivo'
Verificar ((Enviar $f).StatusCode -eq 200 -and (ContarAuditoria) -eq '4') 'Cambio de observacion auditado'
$previo.marca_9201='F'
Verificar ((Enviar $previo).StatusCode -eq 409 -and (ContarAuditoria) -eq '4') 'Conflicto ROWVERSION sin escritura parcial'
$f=Lote (Solicitar $ruta); $f.marca_9203='P'; $f.nota_9203=''
Verificar ((Enviar $f).StatusCode -eq 200 -and (ConsultarCopia "SELECT COUNT(*) FROM AuditoriaAsistencias WHERE SesionId=902 AND EstadoAntes='T' AND EstadoDespues='A' AND NotaAntes='Cambio de motivo' AND NotaDespues IS NULL") -eq '1') 'T a P limpia nota y conserva historial'
Verificar ((Enviar $f).StatusCode -eq 200 -and (ContarAuditoria) -eq '5') 'Reintento de cambio idempotente'
$null = Enviar (Lote (Solicitar $ruta))
$f=Lote (Solicitar $ruta); $f.marca_9203='F'; $f.nota_9203=''
Verificar ((Enviar $f).StatusCode -eq 200 -and (ConsultarCopia "SELECT COUNT(*) FROM Asistencias WHERE SesionId=902 AND EstudianteId=9203 AND Estado='F' AND Observacion IS NULL") -eq '1') 'T a F limpia nota'
$null=ConsultarCopia "UPDATE Sesiones SET EstadoRegistro='Cerrada' WHERE Id=902"
Verificar ((Enviar $f).StatusCode -eq 403 -and (Solicitar $ruta).Content -notmatch 'marca_9201') 'Sesion cerrada'
$null=ConsultarCopia "UPDATE Sesiones SET EstadoRegistro='Manual' WHERE Id=902; UPDATE Asistencias SET Estado='FJ' WHERE SesionId=902 AND EstudianteId=9201; UPDATE Asistencias SET Estado='P' WHERE SesionId=902 AND EstudianteId=9202"
$pagina=Solicitar $ruta
Verificar ($pagina.Content -match 'Pendiente' -and $pagina.Content -match 'Justificada' -and $pagina.Content -notmatch 'marca_9201' -and (Enviar $f).StatusCode -eq 400) 'FJ bloqueada y P historico pendiente'
Verificar ($pagina.Content -notmatch 'name="marca_9202" value="P" checked') 'P historico sin preseleccion de presente'
ProbarMarcasPersonales $true
$reporteFj=Solicitar '/docente/reportes/902/1'
Verificar ([Net.WebUtility]::HtmlDecode($reporteFj.Content) -match 'Pendiente histórico</td>' -and [Net.WebUtility]::HtmlDecode($reporteFj.Content) -match 'FJ · Justificada</td>') 'Pendiente y FJ en historial'
$archivoFj = LeerExcel '/docente/reportes/902/1' $reporteFj
Verificar ($archivoFj.Celdas.D9 -eq 'F' -and $archivoFj.Celdas.D10 -eq 'Pendiente' -and $archivoFj.Celdas.D11 -eq 'FJ') 'Excel distingue pendiente de presente y justificada'
function ProbarRechazoSql($cuenta,$filas,$numero) {
    $sql="DECLARE @uid nvarchar(128)=(SELECT Id FROM AspNetUsers WHERE Email='$cuenta@aura.test');
    DECLARE @m dbo.MarcasAula; INSERT @m VALUES $filas;
    EXECUTE AS USER='AuraRegistro';
    BEGIN TRY EXEC dbo.GuardarAsistencias @uid,202,902,1,902,902,@m; END TRY
    BEGIN CATCH SELECT ERROR_NUMBER(); END CATCH; REVERT;"
    Verificar ((ConsultarCopia $sql) -eq "$numero") "Validacion interna SQL $numero"
}
ProbarRechazoSql 'docente1' "(9202,'A',NULL,NULL)" 50201
ProbarRechazoSql 'docente2' "(9202,'FJ',NULL,NULL)" 50203
ProbarRechazoSql 'docente2' "(9202,'F','nota',NULL)" 50203
ProbarRechazoSql 'docente2' "(9202,'A',NULL,NULL)" 50204
ProbarRechazoSql 'docente2' "(9202,'A',NULL,NULL),(9203,'A',NULL,NULL),(9201,'A',NULL,NULL)" 50204
ProbarRechazoSql 'docente2' "(9202,'A',NULL,NULL),(9203,'A',NULL,NULL),(9204,'A',NULL,NULL)" 50204
$null=ConsultarCopia "UPDATE Sesiones SET EstadoRegistro='Cerrada' WHERE Id=902"
ProbarRechazoSql 'docente2' "(9202,'A',NULL,NULL)" 50202
$null=ConsultarCopia "UPDATE Sesiones SET EstadoRegistro='Manual' WHERE Id=902; UPDATE AsignacionesDocentes SET Activa=0 WHERE DocenteId=2 AND UnidadId=202"
ProbarRechazoSql 'docente2' "(9202,'A',NULL,NULL)" 50201
$null=ConsultarCopia "UPDATE AsignacionesDocentes SET Activa=1 WHERE DocenteId=2 AND UnidadId=202"
Verificar ((Solicitar $envioUrl $envio).StatusCode -eq 302 -and (NumeroEnvios) -eq '1') 'Reintento conserva captura anterior tras cambio'
$pruebaSql=ConsultarCopia "DECLARE @uid nvarchar(128)=(SELECT Id FROM AspNetUsers WHERE Email='docente1@aura.test'),@k uniqueidentifier=NEWID(); EXECUTE AS USER='AuraEnvio'; BEGIN TRY EXEC dbo.MandarReporte @uid,902,1,@k; END TRY BEGIN CATCH SELECT ERROR_NUMBER(); END CATCH; REVERT;"
Verificar ($pruebaSql -eq '50401') 'Procedimiento rechaza docente no asignado'
$null=Entrar 'admin'
$inbox=Solicitar '/admin/reportes'
Verificar ($inbox.Content.Contains("/admin/reportes/$idEnvio")) 'Reporte disponible en bandeja'
$detalle=Solicitar "/admin/reportes/$idEnvio"
Verificar ($detalle.Content.Contains('Paz Flores') -and $detalle.Content.Contains('100') -and !$detalle.Content.Contains('00234567') -and $detalle.Content.Contains('SHA-256')) 'Detalle original de riesgo tras cambiar asistencia'
$null=Entrar 'estudiante2'
$null=ConsultarCopia 'UPDATE Usuarios SET Activo=0 WHERE Id=9102'
Verificar ((Solicitar '/alumno').StatusCode -eq 302) 'Desactivar perfil revoca acceso personal'
Verificar ((Entrar 'estudiante2').Content -match 'role="alert"') 'Perfil inactivo sin nuevo inicio de sesion'
$null=Entrar 'docente1'
$f.__RequestVerificationToken=Token (Solicitar '/docente/dashboard')
Verificar ((Enviar $f).StatusCode -eq 404) 'Registro cruzado rechazado'
$null=ConsultarCopia "EXECUTE AS USER='AuraRegistro'; IF HAS_PERMS_BY_NAME('dbo.Asistencias','OBJECT','UPDATE')=1 OR HAS_PERMS_BY_NAME('dbo.AuditoriaAsistencias','OBJECT','DELETE')=1 THROW 51000,'Acceso directo',1; REVERT;"
Verificar ($true) 'Contexto de guardado restringido'
. "$PSScriptRoot\Fut.ps1"








