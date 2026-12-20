$script:sesion=New-Object Microsoft.PowerShell.Commands.WebRequestSession
$api='/api/mis-unidades'
$anon=Solicitar $api
Verificar ($anon.StatusCode -eq 401 -and !$anon.Headers.Location -and $anon.Content -notmatch 'unidades') "API anonima sin redireccion HTTP $($anon.StatusCode)"
foreach($aliasApi in 'admin','estudiante'){
    $null=Entrar $aliasApi
    $denegado=Solicitar $api
    Verificar ($denegado.StatusCode -eq 403 -and $denegado.Content -notmatch 'unidades') "API rechaza $aliasApi"
}
foreach($n in 1,2){
    $null=Entrar "docente$n"
    $resp=Solicitar $api
    Verificar ($resp.StatusCode -eq 200 -and $resp.Headers.'Content-Type' -match 'application/json') "API HTTPS JSON docente $n HTTP $($resp.StatusCode)"
    Verificar ($resp.Headers.'Cache-Control' -match 'no-store') "API no almacenable $n"
    $jsonApi=$resp.Content|ConvertFrom-Json
    $propia=101*$n
    $ajena=303-$propia
    Verificar ($jsonApi.unidades.id -contains $propia -and $jsonApi.unidades.id -notcontains $ajena) "API asignaciones propias $n"
    Verificar (($jsonApi.PSObject.Properties.Name -join ',') -eq 'unidades' -and !($jsonApi.unidades|Where-Object {($_.PSObject.Properties.Name -join ',') -ne 'id,nombre'})) "API contrato minimo $n"
    Write-Host $resp.Content
    Verificar ((Solicitar ($api+'?docenteId='+(3-$n))).StatusCode -eq 400) "API rechaza sustitucion $n"
    $panelApi=Solicitar '/docente/dashboard'
    Verificar ($panelApi.Content.Contains('id="consultar-api"') -and $panelApi.Content.Contains('/Scripts/mis-unidades.js')) "Panel consumidor $n"
    if($n -eq 1){
        $script:sesion.Cookies.GetCookieHeader([uri]"$base$api") | node --use-system-ca "$PSScriptRoot/Consumidor.cjs"
        Verificar ($LASTEXITCODE -eq 0) 'fetch HTTPS real, enlaces, sesion vencida y error de red'
    }
}
