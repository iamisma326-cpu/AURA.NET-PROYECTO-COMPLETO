#requires -Version 7.4
param([switch]$Comprobar)
$ErrorActionPreference='Stop'
. "$PSScriptRoot\Sitio.ps1"
$dir=Join-Path $env:LOCALAPPDATA 'AURA\Demo61'
$fuente=(Resolve-Path "$PSScriptRoot\..\AURA.Presentacion").Path
if(!(Test-Path "$fuente\bin\AURA.Presentacion.dll")){throw 'Recompile la solucion en Debug'}
if([Net.NetworkInformation.IPGlobalProperties]::GetIPGlobalProperties().GetActiveTcpListeners().Port -contains 44362){throw 'Puerto 44362 en uso'}
sqlcmd -S '(localdb)\MSSQLLocalDB' -E -d BD_AURA_DEMO -b -I -f 65001 -i "$PSScriptRoot\Hoy.sql"
if($LASTEXITCODE){throw 'No se pudo preparar el calendario de la demo'}
$web=Join-Path $dir 'sitio'
robocopy $fuente $web /E /IS /IT /XD obj .vs /XF *.cs *.csproj *.user /NFL /NDL /NJH /NJS /NP |Out-Null
if($LASTEXITCODE -ge 8){throw 'Fallo al copiar el sitio'}
ConfigurarSitioDemo $web 'BD_AURA_DEMO'
$iis="$env:ProgramFiles\IIS Express"
[xml]$cfg=Get-Content "$iis\config\templates\PersonalWebServer\applicationhost.config" -Raw
$site=$cfg.configuration.'system.applicationHost'.sites.site
$site.application.virtualDirectory.physicalPath=$web
$site.bindings.binding.protocol='https'
$site.bindings.binding.bindingInformation=':44362:localhost'
$archivo=Join-Path $dir 'applicationhost.config'
$cfg.Save($archivo)
if($Comprobar){
    $proc=Start-Process "$iis\iisexpress.exe" -ArgumentList "/config:""$archivo"" /site:WebSite1 /systray:false" -PassThru -WindowStyle Hidden
    try {
        Start-Sleep -Seconds 3
        if($proc.HasExited){throw 'No se pudo iniciar IIS Express'}
        $url='https://localhost:44362'
        $login=Invoke-WebRequest "$url/cuenta/login" -NoProxy -SessionVariable navegador
        if(!$login.Content.Contains('BD_AURA_DEMO')){throw 'Distintivo ausente'}
        $token=[regex]::Match($login.Content,'name="__RequestVerificationToken"[^>]*value="([^"]+)"').Groups[1].Value
        $cuenta=Import-Clixml "$env:LOCALAPPDATA\AURA\Demo\docente1.xml"
        $panel=Invoke-WebRequest "$url/cuenta/login" -NoProxy -WebSession $navegador -Method Post -Body @{correo='docente1@aura.test';clave=$cuenta.GetNetworkCredential().Password;__RequestVerificationToken=$token;returnUrl='/docente/dashboard'}
        if(!$panel.Content.Contains('BD_AURA_DEMO') -or !$panel.Content.Contains('Agenda de hoy') -or !$navegador.Cookies.GetCookies([uri]$url)['__Host-AuraDemo61']){throw 'Revise la sesion de demo'}
        $datos=Invoke-RestMethod "$url/api/mis-unidades" -WebSession $navegador -NoProxy
        if(($datos.unidades.id -join ',') -ne '101'){throw 'Unidades inesperadas'}
        $hist=Invoke-WebRequest "$url/docente/reportes/1/5" -WebSession $navegador -NoProxy
        if(!$hist.Content.Contains('FJ')){throw 'No se encontro FJ'}
        Write-Host 'OK HTTPS 44362, login, cookie aislada, dashboard, API y reporte'
    } finally {
        if(!$proc.HasExited){$proc.Kill();$proc.WaitForExit()}
    }
    return
}
Write-Host 'DEMO | https://localhost:44362/cuenta/login | Ctrl+C para detener'
& "$iis\iisexpress.exe" "/config:$archivo" /site:WebSite1 /systray:false

