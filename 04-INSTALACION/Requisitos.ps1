param([Parameter(Mandatory)][string]$Servidor,[string]$Base='master',[switch]$SinIIS)
. "$PSScriptRoot\Comun.ps1"
if(!$IsWindows){throw 'Requiere Windows y PowerShell 7.4'}
$release=Get-ItemPropertyValue 'HKLM:\SOFTWARE\Microsoft\NET Framework Setup\NDP\v4\Full' Release
if($release -lt 528040){throw 'Falta .NET Framework 4.8'}
Registrar "Framework Release $release"
$cn=AbrirBase $Servidor $Base
try{Registrar "SQL $($cn.ServerVersion) conectado en $Base"}finally{$cn.Dispose()}
if(!$SinIIS){
 foreach($f in 'IIS-WebServerRole','IIS-ASPNET45','IIS-NetFxExtensibility45','IIS-ISAPIExtensions','IIS-ISAPIFilter','IIS-StaticContent','IIS-ManagementConsole'){
  $estado=Get-WindowsOptionalFeature -Online -FeatureName $f -ErrorAction Stop
  if($estado.State -ne 'Enabled'){throw "Falta $f o no se pudo comprobar"}
  Registrar "OK $f"
 }
 if(!(Test-Path "$env:windir\System32\inetsrv\Microsoft.Web.Administration.dll")){throw 'Falta administración IIS'}
}
