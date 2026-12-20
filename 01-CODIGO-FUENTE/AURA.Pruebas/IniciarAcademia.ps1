#requires -Version 7.4
param([switch]$Comprobar)
$ErrorActionPreference='Stop'
$servidor='(localdb)\MSSQLLocalDB'
$qa='AURA_AdminQA'
sqlcmd -S $servidor -E -d $qa -b -Q "IF DB_NAME()<>'AURA_AdminQA' OR OBJECT_ID('dbo.CodigoVigente') IS NULL THROW 51500,'Se requiere la copia QA con 012',1;"
if($LASTEXITCODE){throw 'Base QA no preparada'}
if([Net.NetworkInformation.IPGlobalProperties]::GetIPGlobalProperties().GetActiveTcpListeners().Port -contains 44363){throw 'Puerto ocupado'}
$fuente=(Resolve-Path "$PSScriptRoot\..\AURA.Presentacion").Path
if(!(Test-Path "$fuente\bin\AURA.Presentacion.dll")){throw 'Compile primero'}
$dir=Join-Path $env:LOCALAPPDATA 'AURA\SitioAdminQA'
$web=Join-Path $dir 'sitio'
robocopy $fuente $web /E /IS /IT /XD obj .vs /XF *.cs *.csproj *.user /NFL /NDL /NJH /NJS /NP |Out-Null
if($LASTEXITCODE -ge 8){throw 'No se pudo copiar el sitio'}
[xml]$xml=Get-Content "$web\Web.config" -Raw
$entrada=$xml.configuration.connectionStrings.add
if($entrada.name -ne 'Aura' -or !$entrada.connectionString.Contains('Initial Catalog=BD_AURA;')){throw 'Configuración inesperada'}
$entrada.connectionString=$entrada.connectionString.Replace('Initial Catalog=BD_AURA;', "Initial Catalog=$qa;")
if($xml.configuration.appSettings.add.key -contains "AuraProduccion"){throw "No se permite configuración de producción"}
$verificar=[System.Data.SqlClient.SqlConnectionStringBuilder]::new([string]$entrada.connectionString)
if($verificar.InitialCatalog -cne $qa -or $verificar.DataSource -ine $servidor -or !$verificar.IntegratedSecurity -or $verificar.AttachDBFilename){throw "Conexión fuera de QA"}
$xml.Save("$web\Web.config")
foreach($vista in Get-ChildItem "$web\Views\*\*.cshtml"){
 $html=Get-Content $vista.FullName -Raw
 $html -replace '(<main[^>]*>)','$1<p role="status">PRUEBAS · AURA_AdminQA</p>' | Set-Content $vista.FullName -Encoding utf8BOM
}
if($Comprobar){
 # Solo en la copia de verificación, contar coincidencias sin guardar ni exponer tokens.
 $prueba='@{ int coincidencias=0; for(int i=0;i<2000;i++){if(Html.AntiForgeryToken().ToString().IndexOf("DNI",StringComparison.OrdinalIgnoreCase)>=0){coincidencias++;}} }<span hidden id="muestra">@coincidencias</span>'
 Add-Content "$web\Views\Alumno\Index.cshtml" $prueba -Encoding utf8BOM
}
$iis="$env:ProgramFiles\IIS Express"
[xml]$cfg=Get-Content "$iis\config\templates\PersonalWebServer\applicationhost.config" -Raw
$site=$cfg.configuration.'system.applicationHost'.sites.site
$site.application.virtualDirectory.physicalPath=$web
$site.bindings.binding.protocol='https'
$site.bindings.binding.bindingInformation=':44363:localhost'
$archivo=Join-Path $dir 'applicationhost.config'
$cfg.Save($archivo)
$url='https://localhost:44363'
if(!$Comprobar){
 Write-Host "Pruebas · $url/academia · Use una ventana privada. Ctrl+C para detener"
 & "$iis\iisexpress.exe" "/config:$archivo" /site:WebSite1 /systray:false
 return
}
$proc=Start-Process "$iis\iisexpress.exe" -ArgumentList "/config:""$archivo"" /site:WebSite1 /systray:false" -PassThru -WindowStyle Hidden
try {
 Start-Sleep -Seconds 3
 if($proc.HasExited){throw 'No inició IIS Express'}
 $login=Invoke-WebRequest "$url/cuenta/login" -NoProxy -SessionVariable navegador
 if(!$login.Content.Contains('AURA_AdminQA')){throw 'Falta distintivo QA'}
 $token=[regex]::Match($login.Content,'name="__RequestVerificationToken"[^>]*value="([^"]+)"').Groups[1].Value
 $cuenta=Import-Clixml "$env:LOCALAPPDATA\AURA\Demo\admin.xml"
 $panel=Invoke-WebRequest "$url/cuenta/login" -NoProxy -WebSession $navegador -Method Post -Body @{correo=$cuenta.UserName;clave=$cuenta.GetNetworkCredential().Password;__RequestVerificationToken=$token}
 if(!$panel.Content.Contains('/academia')){throw 'No se abrió el panel'}
 $vista=Invoke-WebRequest "$url/academia" -NoProxy -WebSession $navegador
 if(!$vista.Content.Contains('name="revision"')){throw 'No se abrió gestión'}
 'OK acceso administrativo HTTPS en QA'
 $entrada=Invoke-WebRequest "$url/cuenta/login" -NoProxy -SessionVariable alumno
 $tok=[regex]::Match($entrada.Content,'name="__RequestVerificationToken"[^>]*value="([^"]+)"').Groups[1].Value
 $est=Import-Clixml "$env:LOCALAPPDATA\AURA\Demo\estudiante7.xml"
 $null=Invoke-WebRequest "$url/cuenta/login" -NoProxy -WebSession $alumno -Method Post -Body @{correo=$est.UserName;clave=$est.GetNetworkCredential().Password;__RequestVerificationToken=$tok}
 $titular=Invoke-WebRequest "$url/alumno?estudianteId=9201&usuarioId=9102" -WebSession $alumno -NoProxy
 $sinToken=$titular.Content -replace 'name="__RequestVerificationToken"[^>]*value="[^"]+"',''
 if(!$sinToken.Contains('Gloria') -or $sinToken -match 'Alma|Bruno|Celia|Diego|Elena|Fabio|Hugo|DNI|00123456|00234567'){throw 'Revisar privacidad'}
 $muestra=[regex]::Match($sinToken,'id="muestra">(\d+)</span>')
 if(!$muestra.Success){throw 'Sin muestra'}
 Write-Host "OK titular 7. Coincidencias DNI en 2000 tokens MVC generados: $($muestra.Groups[1].Value)"
} finally {
 if(!$proc.HasExited){$proc.Kill();$proc.WaitForExit()}
}


