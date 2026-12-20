#requires -Version 7.4
param([ValidatePattern('^AuraEnsayo_[a-f0-9]{32}$')][string]$Ensayo,[switch]$EjemploExcel,[switch]$Regresion,[switch]$Demo)
if(($Regresion -or $Demo) -and !$Ensayo){throw 'Se requiere copia aislada'}
$catalogo=if($Ensayo){$Ensayo}else{'BD_AURA'}
$ErrorActionPreference = 'Stop'
$web = (Resolve-Path "$PSScriptRoot\..\AURA.Presentacion").Path
if ($Ensayo) {
    $web = Join-Path $env:LOCALAPPDATA "AURA\$Ensayo\sitio"
    if (!(Test-Path "$web\Web.config") -or !(Select-String -SimpleMatch "Initial Catalog=$Ensayo;" -Path "$web\Web.config")) { throw 'Sitio de prueba incorrecto' }
}
$base = 'https://localhost:44361'
$config = Join-Path $env:TEMP ("aura-" + [guid]::NewGuid() + ".config")
$iis = "$env:ProgramFiles\IIS Express"
[xml]$xml = Get-Content "$iis\config\templates\PersonalWebServer\applicationhost.config" -Raw
$site = $xml.configuration.'system.applicationHost'.sites.site
$site.application.virtualDirectory.physicalPath = $web
$site.bindings.binding.protocol = 'https'
$site.bindings.binding.bindingInformation = ':44361:localhost'
$xml.Save($config)
$ok = 0
function Verificar($condicion,$caso) {
    if (!$condicion) { throw "Fallo: $caso" }
    $script:ok++
    Write-Host "OK $caso"
}
function Solicitar($ruta,$formulario) {
    $opciones = @{ Uri="$base$ruta"; WebSession=$script:sesion; MaximumRedirection=0; SkipHttpErrorCheck=$true; NoProxy=$true }
    if ($formulario) { $opciones.Method='Post'; $opciones.Body=$formulario }
    $r = Invoke-WebRequest @opciones -ErrorAction SilentlyContinue
    if (!$r) { throw "No se recibio respuesta de $ruta" }
    if ($r.StatusCode -ge 500) {
        throw (($r.Content -replace '(?is)<style.*?</style>','' -replace '<[^>]+>',' ' -replace '\s+',' ') | ForEach-Object { $_.Substring(0,[Math]::Min(1100,$_.Length)) })
    }
    return $r
}
function Token($r) {
    $valor = [regex]::Match($r.Content,'name="__RequestVerificationToken"[^>]*value="([^"]+)"').Groups[1].Value
    if (!$valor) { throw "Sin token HTTP $($r.StatusCode)" }
    return $valor
}
function Entrar($nombre,$incorrecta=$false,$aliasCorreo=$nombre,$destino='https://example.invalid/') {
    $script:sesion = New-Object Microsoft.PowerShell.Commands.WebRequestSession
    $login = Solicitar '/cuenta/login'
    $clave = if ($incorrecta) { [guid]::NewGuid().ToString() } else {
        if($Ensayo -and $ClavesEnsayo){$ClavesEnsayo[$nombre]}else{(Import-Clixml "$env:LOCALAPPDATA\AURA\Demo\$nombre.xml").GetNetworkCredential().Password}
    }
    Solicitar '/cuenta/login' @{ correo="$aliasCorreo@aura.test"; clave=$clave; returnUrl=$destino;
        __RequestVerificationToken=(Token $login) }
}
. "$PSScriptRoot\Reportes.ps1"
. "$PSScriptRoot\Alumno.ps1"
$proceso = Start-Process "$iis\iisexpress.exe" -ArgumentList "/config:""$config"" /site:WebSite1 /systray:false" -PassThru -WindowStyle Hidden
try {
    Start-Sleep -Seconds 2
    if ($proceso.HasExited) { throw 'IIS Express no inicio. Cierra otras instancias de AURA.' }
    if ($Demo) {
        . "$PSScriptRoot\Demo61.ps1"
        Write-Host "$ok comprobaciones demo correctas"
        return
    }
    if ($Ensayo -and !$Regresion) {
        . "$PSScriptRoot\CasosRegistro.ps1"
        Write-Host "$ok comprobaciones de registro correctas"
        return
    }
    $script:sesion = New-Object Microsoft.PowerShell.Commands.WebRequestSession
    foreach ($js in 'login','alumno','fut','panel','mis-unidades') {
        $recurso = Solicitar "/Scripts/$js.js"
        Verificar ($recurso.StatusCode -eq 200 -and $recurso.Headers.'Content-Type' -match 'javascript' -and $recurso.RawContentLength -gt 0) "HTTPS Scripts/$js.js"
    }
    $entradaMvc=Solicitar '/cuenta/login?returnUrl=%2Fdocente%2Funidades'
    Verificar ($entradaMvc.Content.Contains('name="returnUrl" value="/docente/unidades"') -and $entradaMvc.Content.Contains('/Scripts/login.js')) 'LoginViewModel conserva destino y script'
    . "$PSScriptRoot\Api.ps1"
    $script:sesion = New-Object Microsoft.PowerShell.Commands.WebRequestSession
    Verificar ((Solicitar '/alumno').StatusCode -eq 302) 'Panel de alumno protegido'
    Verificar ((Solicitar '/').StatusCode -eq 200) 'IIS Express HTTPS y Razor'
    Verificar ((Solicitar '/docente/unidades').Headers.Location -like '*/cuenta/login*') 'Anonimo redirigido'
    Verificar ((Entrar 'desconocido' $true).Content -match 'role="alert"') 'Cuenta inexistente'
    Verificar ((Entrar 'docente1' $true).Content -match 'role="alert"') 'Clave incorrecta'
    Verificar ((Solicitar '/cuenta/login' @{correo='sin-token@aura.test'}).StatusCode -eq 400) 'Login sin token rechazado'
    $rutaUno = '/docente/unidades/101/grupo/1/semana/1/dia/11/sesion/111'
    $rutaDos = '/docente/unidades/202/grupo/2/semana/1/dia/21/sesion/211'
    $anonimo = Solicitar $rutaUno
    Verificar ($anonimo.StatusCode -eq 302 -and ([string]$anonimo.Content) -notmatch '00123456') "Nomina sin acceso anonimo HTTP $($anonimo.StatusCode)"
    foreach ($n in 1,2) {
        $r = Entrar "docente$n"
        Verificar ($r.StatusCode -eq 302 -and $r.Headers.Location -eq '/docente/unidades') "Ingreso $n y rechazo de retorno externo"
        $cookie = $r.Headers.'Set-Cookie' | Where-Object { $_ -match '__Host-Aura=' }
        Verificar ($cookie -match 'secure' -and $cookie -match 'httponly' -and $cookie -match 'samesite=lax') "Cookie $n"
        $propia = 101*$n
        $otra = 303-$propia
        $panel = Solicitar "/docente/dashboard?docenteId=$(3-$n)"
        $nombrePropio = if ($n -eq 1) { 'Ramos' } else { 'Vega' }
        Verificar ($panel.StatusCode -eq 200 -and $panel.Content -match $nombrePropio -and $panel.Content -match "/unidades/$propia" -and $panel.Content -notmatch "/unidades/$otra") "Dashboard propio $n"
        $cantidad = if ($n -eq 1) { 5 } else { 2 }
        $resumen = sqlcmd -S '(localdb)\MSSQLLocalDB' -E -d $catalogo -W -b -h -1 -Q "SET NOCOUNT ON; SELECT COALESCE(FORMAT(100.0*SUM(CASE WHEN r.Estado='A' THEN 1 ELSE 0 END)/NULLIF(COUNT(*),0),'0.#','es-PE')+' %','Sin datos') FROM Asistencias r JOIN Matriculas m ON m.GrupoId=r.GrupoId AND m.EstudianteId=r.EstudianteId JOIN Grupos g ON g.Id=m.GrupoId JOIN AsignacionesDocentes a ON a.DocenteId=g.DocenteId AND a.UnidadId=g.UnidadId WHERE g.DocenteId=$n AND a.Activa=1 AND m.Activa=1 AND r.Estado IN ('A','F','T','FJ')"
        Verificar ($panel.Content -match "programadas<strong>$cantidad</strong>" -and $panel.Content.Contains("Asistencia registrada<strong>$($resumen.Trim())</strong>")) "Indicadores $n"
        $curso = "/docente/unidades/$propia"
        $baseSemana = "$curso/grupo/$n/semana"
        $cal = Solicitar $curso
        Verificar (([regex]::Matches($cal.Content,"$baseSemana/[0-9]+")).Count -eq 15) "Quince enlaces $n"
        foreach ($w in 1..15) {
            $pagina = Solicitar "$baseSemana/$w"
            if ($pagina.StatusCode -ne 200 -or $pagina.Content -notmatch "Semana $w " -or
                ($w -gt 1 -and $w -lt 15 -and $pagina.Content -notmatch 'Sin sesiones programadas')) { throw "Semana $w de $n" }
        }
        Verificar ($true) "Recorrido de las 15 semanas y vacios $n"
        Verificar ((Solicitar "$baseSemana/16").StatusCode -eq 404) "Semana inexistente $n"
        $dia = 10*$n+1
        $urlDia = "$baseSemana/1/dia/$dia"
        $sesionId = 100*$n+11
        $horas = Solicitar $urlDia
        $hora = if ($n -eq 1) { '08:00' } else { '14:00' }
        Verificar ($horas.Content -match $hora -and $horas.Content -match "/sesion/$sesionId") "Dia y horario $n"
        if ($n -eq 1) {
            Verificar ($horas.Content -match '10:00' -and $horas.Content -match '/sesion/112') 'Dos horarios en la misma fecha'
        }
        Verificar ((Solicitar "$urlDia/sesion/$sesionId").Content -match 'Solo consulta') "Sesion propia $n"
        Verificar ((Solicitar "$urlDia/sesion/$(322-$sesionId)").StatusCode -eq 404) "Sesion cruzada $n"
        Verificar ((Solicitar "/docente/unidades/$otra/grupo/$(3-$n)/semana/1").StatusCode -eq 404) "Semana ajena $n"
        Verificar ((Solicitar "$baseSemana/2/dia/$dia").StatusCode -eq 404) "Dia fuera de semana $n"
        $url = "$urlDia/sesion/$sesionId"
        $ajena = if ($n -eq 1) { $rutaDos } else { $rutaUno }
        $propio = if ($n -eq 1) { '00123456' } else { '00234567' }
        $otro = if ($n -eq 1) { '00234567' } else { '00123456' }
        $alumno = if ($n -eq 1) { 'Alma' } else { 'Elena' }
        $apellido = if ($n -eq 1) { 'Campos' } else { 'Torres' }
        $pagina = Solicitar "${url}?docenteId=$(3-$n)&grupo=$(3-$n)"
        Verificar ($pagina.Content -match $propio -and $pagina.Content -notmatch $otro -and
            ([regex]::Matches($pagina.Content,'class="alumno"')).Count -eq 4) "Nomina aislada $n"
        Verificar ($pagina.Content -match 'Sin registrar' -and $pagina.Content -match '>Inactiva<' -and
            $panel.Content -match 'Estudiantes activos<strong>3</strong>') "Matricula inactiva y total activo $n"
        $tokenNomina = Token $pagina
        foreach ($texto in $alumno,$apellido,$propio) {
            $resultado = Solicitar $url @{buscar=$texto;__RequestVerificationToken=$tokenNomina}
            Verificar ($resultado.StatusCode -eq 200 -and $resultado.Content -match ">$propio<" -and
                ([regex]::Matches($resultado.Content,'class="alumno"')).Count -eq 1) "Busqueda autorizada $n"
        }
        $vacio = Solicitar $url @{buscar=$otro;__RequestVerificationToken=$tokenNomina}
        Verificar ($vacio.Content -match 'Sin coincidencias' -and $vacio.Content -notmatch $otro) "Busqueda ajena vacia $n"
        $denegada = Solicitar $ajena
        $denegadaPost = Solicitar $ajena @{buscar=$otro;__RequestVerificationToken=$tokenNomina}
        Verificar ($denegada.StatusCode -eq 404 -and $denegadaPost.StatusCode -eq 404 -and
            ([string]$denegada.Content + [string]$denegadaPost.Content) -notmatch $otro) "GET y POST ajenos sin DNI $n"
        Verificar ((Solicitar $url @{buscar='prueba'}).StatusCode -eq 400) "Busqueda sin token $n"
        $lista = Solicitar "/docente/unidades?docenteId=$(3-$n)"
        Verificar ($lista.Content -match "/unidades/$propia" -and $lista.Content -notmatch "/unidades/$otra") "Listado $n ignora docenteId"
        Verificar ((Solicitar "/docente/unidades/$propia").StatusCode -eq 200) "Detalle propio $n"
        Verificar ((Solicitar "/docente/unidades/$otra").StatusCode -eq 404) "Detalle ajeno $n"
        Verificar ((Solicitar '/cuenta/salir' @{prueba='sin-token'}).StatusCode -eq 400) "Salida sin token rechazada $n"
        Verificar ((Solicitar '/admin').StatusCode -eq 403 -and (Solicitar '/admin/reportes/1').StatusCode -eq 403) "Docente $n sin administracion"
        Verificar ((Solicitar '/alumno').StatusCode -eq 403) "Docente $n sin panel de alumno"
        ProbarReportes $n $propio $otro
        $salida = Solicitar '/cuenta/salir' @{__RequestVerificationToken=(Token $lista)}
        Verificar ($salida.StatusCode -eq 302 -and (Solicitar '/docente/unidades').StatusCode -eq 302) "Cierre $n"
    }
    Verificar ((Solicitar '/admin').StatusCode -eq 302) 'Administrador anonimo redirigido'
    $normal = Entrar 'docente1' $false 'docente1' ''
    Verificar ($normal.Headers.Location -eq '/docente/dashboard') 'Login normal al Dashboard'
    foreach ($nombre in 'admin','estudiante') {
        $r = Entrar $nombre
        if ($nombre -eq 'admin') {
            Verificar ($r.Headers.Location -eq '/admin') 'Ingreso al panel administrador'
            Verificar ((Solicitar '/alumno/asistencias/1').StatusCode -eq 403) 'Administrador sin panel de alumno'
            $inicio=Solicitar '/admin'
            Verificar ($inicio.StatusCode -eq 200 -and $inicio.Content.Contains('Docentes activos') -and $inicio.Content.Contains('Estudiantes en riesgo')) 'Indicadores administrativos'
            Verificar ($inicio.Content.Contains('Alerta preventiva') -and $inicio.Content.Contains('desde 30 %')) 'Umbrales administrativos separados'
            if ($Ensayo -and $Regresion) { . "$PSScriptRoot\Academia.ps1" }
            Verificar ((Solicitar '/admin/guardar' @{modulo='programas'}).StatusCode -eq 400) 'Gestion exige token'
            if ($Ensayo -and $Regresion) {
                foreach ($operacion in 'false','true') {
                    $nombreQA="PruebaQA$operacion"
                    $post=Solicitar '/admin/guardar' @{modulo='programas';codigo=999999;valor=$nombreQA;estado=$operacion;__RequestVerificationToken=(Token $inicio)}
                    $lista=Solicitar '/admin/programas' @{buscar=$nombreQA;__RequestVerificationToken=(Token $inicio)}
                    Verificar ($post.StatusCode -eq 302 -and $lista.Content.Contains("<td>$nombreQA")) "Guardar programa $operacion"
                }
            }
            foreach ($seccion in 'docentes','estudiantes','programas','unidades','grupos','asignaciones','reportes') {
                $vistaAdmin=Solicitar "/admin/$seccion"
                Verificar ($vistaAdmin.StatusCode -eq 200 -and $vistaAdmin.Content -notmatch '00123456|00234567|CuentaWindows|PasswordHash') "Lectura sin DNI en $seccion"
                $resultadoAdmin=Solicitar "/admin/$seccion" @{buscar='ZZZ-Inexistente';__RequestVerificationToken=(Token $vistaAdmin)}
                Verificar ($resultadoAdmin.Content.Contains('No hay coincidencias')) "Filtro administrativo $seccion"
            }
            $est=Solicitar '/admin/estudiantes' @{pagina=2;__RequestVerificationToken=(Token $inicio)}
            Verificar ($est.StatusCode -eq 200 -and $est.Content.Contains('2 de 2')) 'Segunda pagina de estudiantes'
            $est=Solicitar '/admin/estudiantes' @{buscar='Alma';__RequestVerificationToken=(Token $inicio)}
            Verificar ($est.Content.Contains('Campos Rojas') -and !$est.Content.Contains('Elena')) 'Busqueda y detalle de matricula'
            Verificar ((Solicitar '/admin/reportes' @{buscar='sin token'}).StatusCode -eq 400) 'Consulta administrativa sin token'
        } else {
            Verificar ((Solicitar '/admin').StatusCode -eq 403 -and (Solicitar '/admin/estudiantes').StatusCode -eq 403) 'Estudiante sin administracion'
        }
        Verificar ((Solicitar '/docente/reportes/1/1').StatusCode -eq 403) "Sin reportes para $nombre"
        $privada = Solicitar $rutaUno
        Verificar ($privada.StatusCode -eq 403 -and ([string]$privada.Content) -notmatch '00123456') "Nomina protegida de $nombre"
        Verificar ($r.StatusCode -eq 302 -and (Solicitar '/docente/unidades').StatusCode -eq 403) "Rol $nombre sin acceso docente"
    }
    # Solo la fila temporal usa el hash de una cuenta ficticia. Nunca se extrae el hash.
    ProbarAlumnos
    $id = [guid]::NewGuid().ToString()
    $aliasCorreo = "prueba-$id"
    function EjecutarTemporal($sql) {
        sqlcmd -S '(localdb)\MSSQLLocalDB' -d $catalogo -E -b -I -Q "SET NOCOUNT ON; $sql; IF @@ROWCOUNT <> 1 THROW 50010, 'Se esperaba una fila temporal', 1;"
        if ($LASTEXITCODE) { throw 'Error de datos temporales' }
    }
    EjecutarTemporal "INSERT dbo.AspNetUsers(Id,UserName,Email,EmailConfirmed,PasswordHash,SecurityStamp,PhoneNumberConfirmed,TwoFactorEnabled,LockoutEnabled,AccessFailedCount,Activo)
        SELECT '$id','$aliasCorreo@aura.test','$aliasCorreo@aura.test',0,PasswordHash,NEWID(),0,0,1,0,0 FROM dbo.AspNetUsers WHERE Email='admin@aura.test'"
    try {
        Verificar ((Entrar 'admin' $false $aliasCorreo).Content -match 'role="alert"') 'Cuenta desactivada'
        EjecutarTemporal "UPDATE dbo.AspNetUsers SET Activo=1 WHERE Id='$id'"
        Verificar ((Entrar 'admin' $false $aliasCorreo).StatusCode -eq 302) 'Cuenta temporal activa'
        EjecutarTemporal "UPDATE dbo.AspNetUsers SET Activo=0 WHERE Id='$id'"
        Verificar ((Solicitar '/cuenta/login').Content -match 'id="login"') 'Sesion revocada tras desactivar'
        EjecutarTemporal "UPDATE dbo.AspNetUsers SET Activo=1 WHERE Id='$id'"
        foreach ($intento in 1..5) {
            if ((Entrar 'admin' $true $aliasCorreo).Content -notmatch 'role="alert"') { throw 'Fallo de autenticacion esperado' }
        }
        Verificar ((Entrar 'admin' $false $aliasCorreo).Content -match 'role="alert"') 'Bloqueo tras cinco errores'
    } finally {
        EjecutarTemporal "DELETE dbo.AspNetUsers WHERE Id='$id' AND Email='$aliasCorreo@aura.test'"
    }
    Write-Host "$ok comprobaciones HTTPS correctas"
} finally {
    if (!$proceso.HasExited) { $proceso.Kill(); $proceso.WaitForExit() }
    Remove-Item -LiteralPath $config
}























