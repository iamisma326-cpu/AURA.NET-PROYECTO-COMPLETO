param([switch]$Alumnos)
$ErrorActionPreference = 'Stop'
$cuentas = @('admin','docente1','docente2','estudiante')
$modo = '--crear'
if ($Alumnos) {
    $cuentas = @('estudiante') + @(2..8 | ForEach-Object { "estudiante$_" })
    $modo = '--alumnos'
}
$dir = Join-Path $env:LOCALAPPDATA 'AURA\Demo'
New-Item -ItemType Directory -Force -Path $dir | Out-Null
$exe = Join-Path $PSScriptRoot '..\AURA.Pruebas\bin\Debug\net48\AURA.Pruebas.exe'
if (!(Test-Path $exe)) { throw 'Primero compila en Debug' }
$rng = [Security.Cryptography.RandomNumberGenerator]::Create()
try {
    & {
        foreach ($nombre in $cuentas) {
            $archivo = Join-Path $dir "$nombre.xml"
            if (!(Test-Path $archivo)) {
                $bytes = New-Object byte[] 24
                $rng.GetBytes($bytes)
                $clave = ConvertTo-SecureString ([Convert]::ToBase64String($bytes)) -AsPlainText -Force
                [PSCredential]::new("$nombre@aura.test",$clave) | Export-Clixml $archivo -NoClobber
            }
            (Import-Clixml $archivo).GetNetworkCredential().Password
        }
    } | & $exe $modo
    if ($LASTEXITCODE) { throw 'No se completo el aprovisionamiento' }
} finally { $rng.Dispose() }

