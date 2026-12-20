param([uri]$Url,[string]$Carpeta='02-APLICACION-WEB')
$ErrorActionPreference='Stop'
$dir=Join-Path $PSScriptRoot "../$Carpeta"
$raw=Get-Content "$dir/Web.config" -Raw
$config=([xml]$raw).configuration
if($raw -match 'localdb|connectionString=|AuraDemo' -or
   $config.'system.web'.compilation.debug -ne 'false' -or
   $config.'system.web'.customErrors.mode -ne 'On' -or
   $config.'system.web'.httpCookies.requireSSL -ne 'true' -or
   !($config.appSettings.add | Where-Object {$_.key -eq 'AuraProduccion' -and $_.value -eq '1'})){throw 'Configuración insegura'}
foreach($file in 'bin/AURA.Presentacion.dll','bin/AURA.Datos.dll','bin/AURA.Negocio.dll','bin/AURA.Entidades.dll','Views/Admin/Index.cshtml','Scripts/mis-unidades.js'){
 if(!(Test-Path "$dir/$file")){throw "Falta $file"}
}
if(Get-ChildItem $dir -Recurse -File | Where-Object Extension -in '.bak','.mdf','.ldf','.cs','.sql','.pfx','.user'){throw 'Archivo privado en el paquete'}
'OK paquete Release'
if($Url){
 if(!$Url.IsAbsoluteUri -or $Url.Scheme -ne 'https' -or $Url.UserInfo){throw 'Se requiere dominio HTTPS'}
 $api=Invoke-WebRequest ($Url.AbsoluteUri.TrimEnd('/')+'/api/mis-unidades') -SkipHttpErrorCheck -MaximumRedirection 0
 if($api.StatusCode -ne 401 -or $api.Headers.'Content-Type' -notmatch 'json'){throw 'API anónima inesperada'}
 $login=Invoke-WebRequest ($Url.AbsoluteUri.TrimEnd('/')+'/cuenta/login')
 if($login.StatusCode -ne 200 -or $login.Content -notmatch '__RequestVerificationToken'){throw 'Login inválido'}
 'OK login y API anónima HTTPS'
}


