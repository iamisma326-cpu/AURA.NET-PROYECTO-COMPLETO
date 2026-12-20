function ProbarAlumnos {
    $nombres=@('Alma','Bruno','Celia','Diego','Elena','Fabio','Gloria','Hugo')
    for ($i=0;$i -lt 8;$i++) {
        $alias=if($i -eq 0){'estudiante'}else{"estudiante$($i+1)"}
        $entrada=Entrar $alias $false $alias ''
        Verificar ($entrada.StatusCode -eq 302 -and $entrada.Headers.Location -eq '/alumno') "Ingreso estudiantil $alias"
        $panel=Solicitar '/alumno?estudianteId=9201&usuarioId=9102'
        $otros=($nombres | Where-Object { $_ -ne $nombres[$i] }) -join '|'
        # El token CSRF aleatorio puede contener la secuencia DNI. Mantener el resto del HTML bajo prueba.
        $contenidoTitular=$panel.Content -replace '(name="__RequestVerificationToken"[^>]*value=")[^"]+"','$1"'
        Verificar ($panel.StatusCode -eq 200 -and $contenidoTitular.Contains($nombres[$i]) -and
            $contenidoTitular -notmatch $otros -and $contenidoTitular -notmatch '00123456|00234567|DNI') "Titular exclusivo $alias"
        $grupo=if($i -lt 4){1}else{2}
        if ($i -in 2,7) {
            Verificar ($panel.Content -match 'No tienes cursos' -and (Solicitar "/alumno/cursos/$grupo").StatusCode -eq 404 -and
                (Solicitar "/alumno/asistencias/$grupo").StatusCode -eq 404) "Sin acceso con matricula inactiva $alias"
            continue
        }
        $curso=Solicitar "/alumno/cursos/$grupo"
        Verificar ($curso.StatusCode -eq 200 -and ([regex]::Matches($curso.Content,'aria-label="Semana [0-9]+"')).Count -eq 15 -and
            $curso.Content -match '2026-II') "Quince semanas del titular $alias"
        Verificar ((Solicitar "/alumno/asistencias/$(3-$grupo)").StatusCode -eq 404 -and
            (Solicitar "/alumno/cursos/$(3-$grupo)/1").StatusCode -eq 404) "Curso ajeno rechazado $alias"
        $hist=Solicitar "/alumno/asistencias/$grupo/1?estudianteId=9102"
        Verificar ($hist.StatusCode -eq 200 -and $hist.Content -match 'Sin registrar' -and $hist.Content -match 'Sin datos' -and
            $hist.Content -notmatch 'Guardar asistencias|marca_|Solicitar justificación') "Historial personal sin marcas $alias"
        if ($i -eq 0) {
            Verificar ($hist.Content -match '08:00' -and $hist.Content -match '10:00' -and $hist.Content -match 'Ramos') 'Dos horarios y docente'
            Verificar ((Solicitar '/alumno/cursos/1/5').Content -match 'Sin sesiones programadas') 'Semana sin clases'
            Verificar ((Solicitar '/alumno/asistencias/1/16').StatusCode -eq 404) 'Semana fuera de rango'
            Verificar ((Solicitar '/alumno/asistencias/1' @{estado='F';__RequestVerificationToken=(Token $hist)}).StatusCode -in 404,405) 'Sin POST para asistencia estudiantil'
            Verificar ((Solicitar '/admin').StatusCode -eq 403 -and (Solicitar '/docente/unidades').StatusCode -eq 403) 'Separacion de roles'
            $salida=Solicitar '/cuenta/salir' @{__RequestVerificationToken=(Token $hist)}
            Verificar ($salida.StatusCode -eq 302 -and (Solicitar '/alumno').StatusCode -eq 302) 'Cierre de sesion estudiante'
        }
    }
}
function ProbarMarcasPersonales($historicas) {
    $anterior=$script:sesion
    try {
        $estados=if ($historicas) { @('FJ · Justificada','Pendiente histórico','F · Falta') } else { @('P · Presente','F · Falta','T · Tardanza') }
        for ($i=0;$i -lt 3;$i++) {
            $null=Entrar "estudiante$($i+5)"
            $h=Solicitar '/alumno/asistencias/902/1?estudianteId=9201'
            $html=[Net.WebUtility]::HtmlDecode($h.Content)
            Verificar ($html.Contains(">$($estados[$i])</span>") -and
                ([regex]::Matches($html,'class="marca tipo-[0-4]"')).Count -eq 1 -and $html -notmatch 'Transporte|00234567') "Marca exclusiva $($estados[$i]) en el mismo grupo"
            if ($estados[$i] -eq 'F · Falta') {
                Verificar ($html.Contains('100 %') -and $html.Contains('Riesgo de desaprobación') -and
                    $html -match '/fut/nueva/902">Solicitar justificación') 'Riesgo y FUT habilitado solo para falta'
            } else {
                Verificar (!$html.Contains('Solicitar justificación')) 'Sin FUT para otros estados'
            }
            if ($estados[$i] -eq 'Pendiente histórico') { Verificar ($html.Contains('Inasistencia · Sin datos')) 'P historica excluida del denominador' }
        }
    } finally { $script:sesion=$anterior }
}



