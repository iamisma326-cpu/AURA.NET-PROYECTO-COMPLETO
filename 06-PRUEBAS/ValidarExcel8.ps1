param([Parameter(Mandatory)][string]$Archivo)
$ErrorActionPreference='Stop'
$zip=[IO.Compression.ZipFile]::OpenRead($Archivo)
try {
 function LeerParte($nombre){
  $reader=[IO.StreamReader]::new($zip.GetEntry($nombre).Open())
  try{[xml]$reader.ReadToEnd()}finally{$reader.Dispose()}
 }
 $book=LeerParte 'xl/workbook.xml'
 if(($book.workbook.sheets.sheet.name -join ',') -cne 'PORTADA,ASISTENCIA'){throw 'Hojas incorrectas'}
 $shared=LeerParte 'xl/sharedStrings.xml'
 $tabla=LeerParte 'xl/worksheets/sheet2.xml'
 $textos=@($shared.SelectNodes("//*[local-name()='si']") | ForEach-Object {$_.InnerText})
 $filas=foreach($row in $tabla.SelectNodes("//*[local-name()='row']")){
  $valores=foreach($c in $row.SelectNodes("*[local-name()='c']")){
    if($c.GetAttribute('t') -eq 's'){$textos[[int]$c.InnerText]}else{$c.InnerText}
  }
  if($valores -ccontains 'FJ' -and $valores -ccontains 'P' -and $valores -ccontains 'T'){$row.GetAttribute('r')}
 }
 if(!$filas){throw 'Ninguna fila contiene P, FJ y T'}
 Write-Host "OK PORTADA y ASISTENCIA, fila $filas con P, FJ y T"
}finally{$zip.Dispose()}
