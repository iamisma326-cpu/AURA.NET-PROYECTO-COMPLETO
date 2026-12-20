if ($Ensayo -notmatch '^AuraEnsayo_[a-f0-9]{32}$') { throw 'Solo en copia' }
function AbrirFut {
    $nueva=Solicitar '/fut/nueva/902'
    return @{texto='Motivo ficticio';marca=(Campo $nueva.Content 'marca');clave=(Campo $nueva.Content 'clave');__RequestVerificationToken=(Token $nueva)}
}
function SubirFut($form,$file) {
    $multi=[Net.Http.MultipartFormDataContent]::new()
    try {
        foreach ($k in $form.Keys) { $multi.Add([Net.Http.StringContent]::new($form[$k]),('"'+$k+'"')) }
        $bin=[Net.Http.ByteArrayContent]::new([IO.File]::ReadAllBytes($file))
        $bin.Headers.ContentType=[Net.Http.Headers.MediaTypeHeaderValue]::new('image/png')
        $multi.Add($bin,'"archivo"','"ensayo.png"')
        $r=Invoke-WebRequest -Uri "$base/fut/enviar/902" -WebSession $script:sesion -Method Post -Body $multi -MaximumRedirection 0 -SkipHttpErrorCheck -NoProxy -ErrorAction SilentlyContinue
        return $r
    } finally { $multi.Dispose() }
}
$null=Entrar estudiante8
Verificar ((Solicitar '/fut/nueva/902').Content -notmatch 'Enviar solicitud') 'Sin matricula habilitada'
$null=Entrar estudiante7
$formFut=AbrirFut
Verificar ((Solicitar '/fut/enviar/902' @{texto='Sin token'}).StatusCode -eq 400) 'CSRF FUT'
$png=Join-Path (Split-Path $web) 'ensayo.png'
Set-Content $png 'invalido'
Verificar ((SubirFut $formFut $png).StatusCode -eq 400) 'PNG falso'
[IO.File]::WriteAllBytes($png,[byte[]]::new(2097153))
Verificar ((SubirFut $formFut $png).StatusCode -eq 400) 'Limite de archivo'
Copy-Item "$web/Content/logo.png" $png -Force
$subida=SubirFut $formFut $png
Verificar ($subida.StatusCode -eq 302) "Enviar FUT con PNG HTTP $($subida.StatusCode)"
Verificar ((Solicitar '/fut/enviar/902' $formFut).StatusCode -eq 409) 'Duplicado activo rechazado'
$mis=Solicitar '/fut'
$descarga=[regex]::Match($mis.Content,'/fut/descargar/[a-f0-9-]+').Value
Verificar ($mis.Content.Contains('Pendiente') -and $descarga -and (Solicitar $descarga).StatusCode -eq 200) 'Titular descarga'
$null=Entrar estudiante6
Verificar ((Solicitar $descarga).StatusCode -eq 404 -and (Solicitar '/fut').Content -notmatch 'Motivo ficticio') 'Privacidad en el mismo grupo'
$formFut.__RequestVerificationToken=Token (Solicitar '/fut')
Verificar ((Solicitar '/fut/enviar/902' $formFut).StatusCode -eq 409) 'No puede pedir por otra alumna'
$null=Entrar admin
$bandeja=Solicitar '/fut'
Verificar ($bandeja.Content.Contains('Gloria') -and (Solicitar $descarga).StatusCode -eq 200) 'Administrador recibe FUT y adjunto'
$idFut=ConsultarCopia "SELECT MAX(Id) FROM JustificacionesFUT WHERE SesionId=902"
$decision=@{accion='Rechazar';texto='Revisar documento';__RequestVerificationToken=(Token $bandeja)}
Verificar ((Solicitar "/fut/decidir/$idFut" $decision).StatusCode -eq 302) 'Rechazo'
$null=Entrar estudiante7
Verificar ((Solicitar '/fut').Content.Contains('Revisar documento')) 'Respuesta visible'
$formFut=AbrirFut
Verificar ((Solicitar '/fut/enviar/902' $formFut).StatusCode -eq 302) 'Nueva FUT tras rechazo sin adjunto'
$idFut=ConsultarCopia "SELECT MAX(Id) FROM JustificacionesFUT WHERE SesionId=902"
$null=Entrar admin
# Dos conexiones reales intentan decidir la misma FUT. La primera conserva el bloqueo hasta el rollback.
$cn="Data Source=(localdb)\MSSQLLocalDB;Initial Catalog=$Ensayo;Integrated Security=True;Pooling=False"
$uno=[Data.SqlClient.SqlConnection]::new($cn)
$dos=[Data.SqlClient.SqlConnection]::new($cn)
try {
    $uno.Open()
    $dos.Open()
    $actor="DECLARE @c nvarchar(128)=(SELECT Id FROM AspNetUsers WHERE Email='admin@aura.test');
        EXEC sys.sp_set_session_context N'AuraCuenta',@c; EXECUTE AS USER='AuraFut';"
    $primera=$uno.CreateCommand()
    $primera.CommandText="$actor BEGIN TRAN; EXEC dbo.TramitarFUT 'Rechazar',$idFut,N'Ensayo',NULL,NULL,NULL"
    $null=$primera.ExecuteNonQuery()
    $segunda=$dos.CreateCommand()
    $segunda.CommandText="$actor SET LOCK_TIMEOUT 350; BEGIN TRY EXEC dbo.TramitarFUT 'Aprobar',$idFut,N'Ensayo',NULL,NULL,NULL; END TRY BEGIN CATCH SELECT ERROR_NUMBER(); END CATCH"
    Verificar ($segunda.ExecuteScalar() -eq 1222) 'Decisiones concurrentes serializadas'
    $primera.CommandText="ROLLBACK"
    $null=$primera.ExecuteNonQuery()
} finally { $uno.Dispose(); $dos.Dispose() }
$decision=@{accion='Aprobar';texto='Conforme';__RequestVerificationToken=(Token (Solicitar '/fut'))}
Verificar ((Solicitar "/fut/decidir/$idFut" $decision).StatusCode -eq 302) 'Aprobacion'
$decision.accion='Rechazar'
Verificar ((Solicitar "/fut/decidir/$idFut" $decision).StatusCode -eq 409) 'Decision obsoleta'
$null=Entrar docente1
$ajeno=Solicitar '/fut'
Verificar ($ajeno.Content -notmatch 'Gloria' -and (Solicitar "/fut/aplicar/$idFut" @{__RequestVerificationToken=(Token $ajeno)}).StatusCode -eq 403) 'Sin alerta ni aplicacion ajena'
$null=Entrar docente2
$alerta=Solicitar '/fut'
Verificar ($alerta.Content.Contains('Aplicar FJ') -and $alerta.Content.Contains($ruta) -and !$alerta.Content.Contains('Motivo ficticio') -and (Solicitar $descarga).StatusCode -eq 403) 'Alerta dirigida sin documentos'
Verificar ((Solicitar $ruta).StatusCode -eq 200) 'Enlace a asistencia'
$aplicar=@{__RequestVerificationToken=(Token $alerta)}
Verificar ((Solicitar "/fut/decidir/$idFut" $aplicar).StatusCode -eq 403) 'Docente no decide'
$null=ConsultarCopia "UPDATE Matriculas SET Activa=0 WHERE GrupoId=902 AND EstudianteId=9203"
Verificar ((Solicitar "/fut/aplicar/$idFut" $aplicar).StatusCode -eq 403) 'Matricula revocada bloquea FJ'
$null=ConsultarCopia "UPDATE Matriculas SET Activa=1 WHERE GrupoId=902 AND EstudianteId=9203"
$antes=ContarAuditoria
$null=ConsultarCopia "UPDATE Sesiones SET EstadoRegistro='Historica' WHERE Id=902; ALTER TABLE NotificacionesDocentes ADD CONSTRAINT EnsayoFallo CHECK(AtendidaUtc IS NULL)"
Verificar ((Solicitar "/fut/aplicar/$idFut" $aplicar).StatusCode -eq 409 -and (ContarAuditoria) -eq $antes -and (ConsultarCopia "SELECT Estado FROM Asistencias WHERE SesionId=902 AND EstudianteId=9203") -eq 'F') 'Rollback al fallar cierre de alerta'
$null=ConsultarCopia 'ALTER TABLE NotificacionesDocentes DROP CONSTRAINT EnsayoFallo'
Verificar ((Solicitar "/fut/aplicar/$idFut" $aplicar).StatusCode -eq 302) 'Aplicacion historica'
Verificar ((Solicitar "/fut/aplicar/$idFut" $aplicar).StatusCode -eq 302 -and [int](ContarAuditoria) -eq (1+[int]$antes)) 'Reintento unico'
Verificar ((ConsultarCopia "SELECT COUNT(*) FROM JustificacionesFUT f JOIN AuditoriaAsistencias a ON a.Id=f.Aplicacion JOIN NotificacionesDocentes n ON n.FutId=f.Id WHERE f.Id=$idFut AND f.Administrador IS NOT NULL AND f.Estado='Aplicada' AND a.EstadoAntes='F' AND a.EstadoDespues='FJ' AND n.AtendidaUtc IS NOT NULL") -eq '1') 'Auditoria y alerta atendida'
$xlsx=LeerExcel '/docente/reportes/902/1' (Solicitar '/docente/reportes/902/1')
Verificar ($xlsx.Celdas.D9 -eq 'FJ') 'Excel rectificado'
Verificar ((Solicitar $ruta).Content -notmatch 'name="marca_9203"') 'Sin edicion ordinaria historica'
$null=Entrar estudiante7
$personal=[Net.WebUtility]::HtmlDecode((Solicitar '/alumno/asistencias/902/1').Content)
Verificar ($personal.Contains('FJ · Justificada') -and !$personal.Contains('100 %') -and (Solicitar '/fut').Content.Contains('Aplicada por el docente')) 'Historial y riesgo actualizados'
$null=Entrar admin
$decision.__RequestVerificationToken=Token (Solicitar '/fut')
Verificar ((Solicitar "/fut/decidir/$idFut" $decision).StatusCode -eq 409) 'Aplicada irreversible'


