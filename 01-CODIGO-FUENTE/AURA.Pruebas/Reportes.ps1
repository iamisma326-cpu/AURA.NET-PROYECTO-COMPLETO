function LeerExcel($rutaInforme,$paginaInforme) {
    $descarga = Solicitar $rutaInforme @{accion='excel';__RequestVerificationToken=(Token $paginaInforme)}
    if ($descarga.StatusCode -ne 200 -or $descarga.Headers.'Content-Type' -notlike '*spreadsheetml*') { throw 'Falta respuesta XLSX' }
    if ($EjemploExcel -and !$Ensayo -and $rutaInforme -eq '/docente/reportes/1/1') {
        $ejemplo = Join-Path $env:LOCALAPPDATA ('AURA\AURA-Programacion-I-Semana-1-' + (Get-Date -Format yyyyMMdd-HHmmss) + '.xlsx')
        [IO.File]::WriteAllBytes($ejemplo, $descarga.Content)
        Write-Host "Ejemplo local $ejemplo"
    }
    $zip = [IO.Compression.ZipArchive]::new([IO.MemoryStream]::new([byte[]]$descarga.Content))
    try {
        function ParteXml($nombre) {
            $reader = [IO.StreamReader]::new($zip.GetEntry($nombre).Open())
            try { return [xml]$reader.ReadToEnd() } finally { $reader.Dispose() }
        }
        $libro=ParteXml 'xl/workbook.xml'
        $hojas=@($libro.SelectNodes("//*[local-name()='sheet']") | ForEach-Object { $_.GetAttribute('name') })
        $shared=ParteXml 'xl/sharedStrings.xml'
        $textos=@($shared.SelectNodes("//*[local-name()='si']") | ForEach-Object { $_.InnerText })
        function Celdas($xmlHoja) {
            $lista=@{}
            foreach ($cell in $xmlHoja.SelectNodes("//*[local-name()='c']")) {
                $value=$cell.InnerText
                if ($cell.GetAttribute('t') -eq 's') { $value=$textos[[int]$value] }
                $lista[$cell.GetAttribute('r')]=$value
            }
            return $lista
        }
        $portada=ParteXml 'xl/worksheets/sheet1.xml'
        $matriz=ParteXml 'xl/worksheets/sheet2.xml'
        return @{Hojas=($hojas -join ',');Celdas=(Celdas $matriz);Portada=(Celdas $portada);Xml=$matriz.OuterXml}
    } finally { $zip.Dispose() }
}
function FirmaAsistencia {
    $fila = sqlcmd -S '(localdb)\MSSQLLocalDB' -d $catalogo -E -b -W -h -1 -Q "SET NOCOUNT ON; SELECT COUNT(*),CHECKSUM_AGG(BINARY_CHECKSUM(*)) FROM Asistencias; SELECT COUNT(*),CHECKSUM_AGG(BINARY_CHECKSUM(*)) FROM AuditoriaAsistencias; SELECT COUNT(*),CHECKSUM_AGG(BINARY_CHECKSUM(*)) FROM ResumenSesion"
    if ($LASTEXITCODE) { throw 'Error de lectura en BD_AURA' }
    return ($fila -join '|')
}
function ProbarReportes($grupo,$dni,$ajeno) {
    $antes=FirmaAsistencia
    $raiz='/docente/reportes'
    $baseGrupo="$raiz/$grupo"
    $cursos=Solicitar $raiz
    Verificar ($cursos.Content.Contains('Mis cursos') -and $cursos.Content.Contains($baseGrupo)) "Cursos autorizados $grupo"
    $todo=Solicitar $baseGrupo
    Verificar ($todo.Content.Contains('Consolidado de 15 semanas') -and $todo.Content.Contains($dni) -and !$todo.Content.Contains($ajeno)) "Historial de grupo $grupo"
    $porNombre=Solicitar $baseGrupo @{buscar=$(if ($grupo -eq 1) {'Alma'} else {'Elena'});__RequestVerificationToken=(Token $todo)}
    Verificar ($porNombre.Content.Contains($dni) -and ([regex]::Matches($porNombre.Content,'class="estudiante"')).Count -eq 1) "Busqueda por nombre $grupo"
    $filtrado=Solicitar $baseGrupo @{buscar=$dni;__RequestVerificationToken=(Token $todo)}
    Verificar (([regex]::Matches($filtrado.Content,'class="estudiante"')).Count -eq 1) "Filtro DNI autorizado $grupo"
    foreach ($w in 1,5,15) {
        $urlInforme="$baseGrupo/$w"
        $p=Solicitar $urlInforme
        Verificar ($p.Content.Contains("Semana $w</h2>") -and !$p.Content.Contains($ajeno)) "Informe $grupo semana $w"
        $excel=LeerExcel $urlInforme $p
        Verificar ($excel.Hojas -ceq 'PORTADA,ASISTENCIA' -and $excel.Portada.B9 -eq "$w" -and $excel.Portada.B11 -eq '3') "Dos hojas y portada $grupo semana $w"
        Verificar ($excel.Celdas.Values -contains $dni -and $excel.Celdas.Values -notcontains $ajeno -and $excel.Xml -match 'r="C(9|10|11)"[^>]*t="s"') "DNI como texto $grupo semana $w"
        if ($w -eq 5) {
            Verificar ($excel.Portada.B12 -eq '0' -and $excel.Celdas.D9 -eq '0' -and $p.Content.Contains('Sin sesiones programadas')) "Semana vacia $grupo"
        }
        if ($grupo -eq 1 -and $w -eq 1) {
            Verificar ($excel.Xml.Contains('D7:E7') -and $excel.Celdas.D8 -match '08:00' -and $excel.Celdas.E8 -match '10:00') 'Fecha agrupada y dos horarios'
            Verificar ($excel.Celdas.D9 -eq 'Sin registrar' -and $excel.Celdas.M12 -eq '12') 'Resumen sin registros y sin faltas inventadas'
        }
    }
    $rutaAjena="$raiz/$(3-$grupo)/1"
    Verificar ((Solicitar $rutaAjena).StatusCode -eq 404 -and (Solicitar $rutaAjena @{accion='excel';__RequestVerificationToken=(Token $todo)}).StatusCode -eq 404) "Consulta y Excel ajenos $grupo"
    Verificar ((Solicitar "$baseGrupo/16").StatusCode -eq 404 -and (Solicitar "$baseGrupo/0").StatusCode -eq 404) "Semanas invalidas $grupo"
    Verificar ((Solicitar "$baseGrupo/1" @{accion='excel'}).StatusCode -eq 400) "Excel sin token $grupo"
    Verificar ((FirmaAsistencia) -eq $antes) "Consulta y exportacion sin escrituras $grupo"
}


