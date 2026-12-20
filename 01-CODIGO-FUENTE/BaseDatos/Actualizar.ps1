param([switch]$Calendario,[switch]$Demo,[switch]$Matriculas,[switch]$Asistencias)
if ($Asistencias -and ($Calendario -or $Matriculas -or $Demo)) { throw 'Use -Asistencias sin datos demo' }
if ($Calendario -and $Matriculas) { throw 'Seleccione solo una etapa' }
$scripts = @('001_Identity.sql')
$identidad = ''
if ($Calendario -or $Matriculas -or $Asistencias) {
    $scripts = @('002_Calendario.sql')
    $identidad = 'SELECT CHECKSUM_AGG(BINARY_CHECKSUM(*)) FROM dbo.AspNetUsers; SELECT CHECKSUM_AGG(BINARY_CHECKSUM(*)) FROM dbo.AspNetUserRoles; SELECT CHECKSUM_AGG(BINARY_CHECKSUM(*)) FROM dbo.AspNetRoles'
    if ($Asistencias) { $scripts = @('006_Asistencias.sql') }
    elseif ($Matriculas) {
        $scripts = @('004_Matriculas.sql')
        if ($Demo) { $scripts += '005_DemoMatriculas.sql' }
    } elseif ($Demo) { $scripts += '003_Demo.sql' }
} elseif ($Demo) { throw 'Use -Calendario -Demo' }
$ErrorActionPreference = 'Stop'
$dir = Join-Path $env:LOCALAPPDATA 'AURA\Respaldos'
New-Item -ItemType Directory -Force -Path $dir | Out-Null
$bak = Join-Path $dir ("BD_AURA_{0}.bak" -f (Get-Date -Format yyyyMMdd_HHmmss_fff))
$server = '(localdb)\MSSQLLocalDB'
$path = $bak.Replace("'","''")
function LeerAcademico {
    sqlcmd -S $server -E -d BD_AURA -b -h -1 -Q "SET NOCOUNT ON; SELECT * FROM dbo.Usuarios ORDER BY Id; SELECT * FROM dbo.Docentes ORDER BY Id; SELECT * FROM dbo.UnidadesDidacticas ORDER BY Id; SELECT DocenteId,UnidadId FROM dbo.AsignacionesDocentes ORDER BY DocenteId,UnidadId; $identidad"
    if ($LASTEXITCODE) { throw 'Error de lectura' }
}
$antes = LeerAcademico
sqlcmd -S $server -E -d master -b -Q "BACKUP DATABASE BD_AURA TO DISK=N'$path' WITH COPY_ONLY,CHECKSUM; RESTORE VERIFYONLY FROM DISK=N'$path' WITH CHECKSUM;"
if ($LASTEXITCODE -or !(Test-Path $bak)) { throw 'Respaldo no verificado' }
Write-Output "Respaldo verificado: $bak"
foreach ($scriptSql in $scripts) {
sqlcmd -S $server -E -d BD_AURA -b -f 65001 -i (Join-Path $PSScriptRoot $scriptSql)
if ($LASTEXITCODE) { throw 'Error de migracion' }
}
$cambios = Compare-Object $antes (LeerAcademico) -CaseSensitive
if ($Matriculas -and $Demo) { $cambios = $cambios | Where-Object { $_.SideIndicator -ne '=>' -or $_.InputObject -notlike '*AURA-FICTICIO\alumno*' } }
if ($cambios) { throw 'Cambio en datos academicos' }
Write-Output 'Datos academicos conservados'



