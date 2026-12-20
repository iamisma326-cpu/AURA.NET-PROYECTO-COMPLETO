#requires -Version 7.4
param([Parameter(Mandatory)][uri]$Url,[Parameter(Mandatory)][string]$RutaWeb)
. "$PSScriptRoot\Comun.ps1"
$ruta=(Resolve-Path -LiteralPath $RutaWeb).Path
$malos=Get-ChildItem -LiteralPath $ruta -Recurse -File -Force | Where-Object {$_.Extension -in '.bak','.mdf','.ldf','.ps1','.sql','.zip','.pfx','.user','.cs','.sln','.pdb','.env'}
if($malos){throw 'Archivo privado en el sitio'}
[xml]$xml=Get-Content "$ruta\Web.config" -Raw
if($xml.configuration.'system.web'.compilation.debug -ne 'false' -or $xml.configuration.'system.web'.customErrors.mode -ne 'On' -or
 $xml.configuration.'system.web'.httpCookies.requireSSL -ne 'true' -or !($xml.configuration.appSettings.add | Where-Object {$_.key -eq 'AuraProduccion' -and $_.value -eq '1'})){throw 'Revisar parámetros de producción'}
& "$PSScriptRoot\ComprobarSitio.ps1" -Url $Url
foreach($recurso in 'Web.config','BD_AURA_PRIVADO.bak','03-BASE-DE-DATOS/Demo012.bak'){
 $res=Invoke-WebRequest ($Url.AbsoluteUri.TrimEnd('/')+'/'+$recurso) -MaximumRedirection 0 -SkipHttpErrorCheck
 if($res.StatusCode -notin 403,404){throw 'Un recurso reservado no respondió con 403 o 404'}
}
Registrar 'OK controles de publicación y recursos privados'
