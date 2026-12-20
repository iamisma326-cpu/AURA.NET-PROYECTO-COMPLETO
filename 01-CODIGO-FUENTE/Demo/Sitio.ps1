# Configura solo una copia privada, nunca el proyecto web original.
function ConfigurarSitioDemo([string]$Directorio,[string]$Catalogo) {
    $ruta=(Resolve-Path -LiteralPath $Directorio).Path
    $raiz=Join-Path $env:LOCALAPPDATA 'AURA'
    if($Catalogo -cnotmatch '^(BD_AURA_DEMO|AuraEnsayo_[a-f0-9]{32})$'){throw 'Catalogo no permitido'}
    $carpeta=if($Catalogo -eq 'BD_AURA_DEMO'){'Demo61'}else{$Catalogo}
    if($ruta -ne (Join-Path $raiz "$carpeta\sitio")){throw 'Sitio no permitido'}
    $p=Join-Path $ruta 'Web.config'
    [xml]$xml=Get-Content $p -Raw
    $cadena=$xml.configuration.connectionStrings.add
    if($cadena.name -ne 'Aura' -or !$cadena.connectionString.Contains('Initial Catalog=BD_AURA;')){throw 'Conexion original inesperada'}
    $cadena.connectionString=$cadena.connectionString.Replace('Initial Catalog=BD_AURA;', "Initial Catalog=$Catalogo;")
    $flag=$xml.CreateElement('add')
    $flag.SetAttribute('key','AuraDemo')
    $flag.SetAttribute('value','61')
    $null=$xml.configuration.appSettings.AppendChild($flag)
    $xml.Save($p)
    $aviso='<div style="background:#713d00;color:white;padding:6px 10px;border-radius:6px;font-size:14px;text-align:center">DEMO · BD_AURA_DEMO · Datos ficticios</div>'
    foreach($vista in Get-ChildItem "$ruta\Views\*\*.cshtml"){
        $html=Get-Content $vista.FullName -Raw
        if($html -match '<main[^>]*>'){$html=$html -replace '(<main[^>]*>)',('$1'+$aviso)}
        else{$html=$html -replace '(<body[^>]*>)',('$1'+$aviso)}
        Set-Content $vista.FullName $html -Encoding utf8BOM
    }
}
