#requires -Version 7.4
$ErrorActionPreference='Stop'
$root=(Resolve-Path "$PSScriptRoot\..").Path
$lista=Get-Content "$root\MANIFIESTO-ARCHIVOS.json" -Raw | ConvertFrom-Json
$archivos=Get-ChildItem $root -Recurse -Force -File
if($archivos.Count -ne $lista.archivos.Count+1){throw 'Cantidad de archivos inesperada'}
foreach($a in $lista.archivos){
 $p=[IO.Path]::GetFullPath((Join-Path $root $a.ruta))
 if(!$p.StartsWith("$root\",[StringComparison]::OrdinalIgnoreCase) -or (Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash -ne $a.sha256){throw "Revisar $($a.ruta)"}
}
"OK SHA-256 de $($lista.archivos.Count) archivos. Contraste el hash del ZIP con la entrega original."
