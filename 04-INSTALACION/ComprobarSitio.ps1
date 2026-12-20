param([Parameter(Mandatory)][uri]$Url)
. "$PSScriptRoot\Comun.ps1"
if(!$Url.IsAbsoluteUri -or $Url.Scheme -ne 'https' -or $Url.UserInfo -or $Url.Query){throw 'Use HTTPS sin credenciales'}
$base=$Url.AbsoluteUri.TrimEnd('/')
$pagina=Invoke-WebRequest "$base/cuenta/login" -MaximumRedirection 0
if($pagina.StatusCode -ne 200 -or !$pagina.Content.Contains('__RequestVerificationToken')){throw 'No se encontró login'}
$api=Invoke-WebRequest "$base/api/mis-unidades" -SkipHttpErrorCheck -MaximumRedirection 0
if($api.StatusCode -ne 401 -or $api.Headers.'Content-Type' -notmatch 'json'){throw 'La API pública debe devolver 401 JSON'}
Registrar 'Login HTTPS y API anónima comprobados'
