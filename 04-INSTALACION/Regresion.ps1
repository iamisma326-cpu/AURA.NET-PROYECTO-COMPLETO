#requires -Version 7.4
param([string]$MSBuild='MSBuild.exe')
$ErrorActionPreference='Stop'
$exe=(Get-Command $MSBuild -CommandType Application -ErrorAction Stop | Select-Object -First 1).Source
$root=(Resolve-Path "$PSScriptRoot\..").Path
$dir=Join-Path $env:LOCALAPPDATA ('AURA\Reconstruccion_'+[guid]::NewGuid().ToString('N'))
$null=New-Item -ItemType Directory -Path $dir
foreach($f in '01-CODIGO-FUENTE','02-APLICACION-WEB'){
 Copy-Item -LiteralPath "$root\$f" -Destination "$dir\$f" -Recurse
}
$null=New-Item -ItemType Directory "$dir\03-BASE-DE-DATOS"
Copy-Item "$root\03-BASE-DE-DATOS\Demo012.bak" "$dir\03-BASE-DE-DATOS"
Push-Location "$dir\01-CODIGO-FUENTE"
try{
 & $exe AURA.NET.sln /restore /p:Configuration=Debug /v:minimal
 if($LASTEXITCODE){throw 'Compilación'}
 pwsh -NoProfile -File AURA.Pruebas/EnsayoRegistro.ps1 -Paquete -Completo
 if($LASTEXITCODE){throw 'Regresión fallida'}
}finally{Pop-Location;Write-Host "Compilación local en $dir"}
