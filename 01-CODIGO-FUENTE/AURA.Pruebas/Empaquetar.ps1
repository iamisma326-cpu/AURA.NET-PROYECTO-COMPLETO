#requires -Version 7.4
$ErrorActionPreference='Stop'
$raiz=(Resolve-Path "$PSScriptRoot\..").Path
$dir=Join-Path $raiz 'Publicacion8'
& "$PSScriptRoot\Publicacion.ps1"
$zip=Join-Path $raiz 'AURA-Windows-Release.zip'
$archivos=Get-ChildItem $dir -Recurse -File | Where-Object Extension -ne '.pdb'
if($archivos | Where-Object Extension -notin '.config','.cshtml','.dll','.css','.js','.png','.txt','.asax'){throw 'Revisar archivos adicionales'}
if(!(Test-Path "$dir\Views\Academia\Acceso.cshtml")){throw 'Faltan vistas'}
$temporal=Join-Path $raiz ("release-"+[guid]::NewGuid()+".zip")
$z=[IO.Compression.ZipFile]::Open($temporal,'Create')
try {
 foreach($f in $archivos){
  $ruta=[IO.Path]::GetRelativePath($dir,$f.FullName).Replace('\','/')
  $null=[IO.Compression.ZipFileExtensions]::CreateEntryFromFile($z,$f.FullName,$ruta)
 }
}finally{$z.Dispose()}
$z=[IO.Compression.ZipFile]::OpenRead($temporal)
try{
 if($z.Entries.Count -ne $archivos.Count -or !$z.GetEntry('Web.config') -or !$z.GetEntry('bin/AURA.Presentacion.dll')){throw 'ZIP incompleto'}
 foreach($item in $z.Entries){
  $stream=$item.Open()
  try{
   if((Get-FileHash -InputStream $stream).Hash -ne (Get-FileHash (Join-Path $dir $item.FullName)).Hash){throw 'Hash incorrecto'}
  }finally{$stream.Dispose()}
 }
 Write-Host "OK $($z.Entries.Count) entradas verificadas"
}finally{$z.Dispose()}
Move-Item -LiteralPath $temporal -Destination $zip -Force
Get-FileHash $zip | Select-Object -ExpandProperty Hash
