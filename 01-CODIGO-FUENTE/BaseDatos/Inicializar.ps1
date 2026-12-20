param(
    [string] $DocenteUno = [Security.Principal.WindowsIdentity]::GetCurrent().Name,
    [string] $DocenteDos = 'AURA-FICTICIO\docente2'
)

$ErrorActionPreference = 'Stop'
if ([string]::IsNullOrWhiteSpace($DocenteUno) -or [string]::IsNullOrWhiteSpace($DocenteDos) -or
    $DocenteUno.Length -gt 256 -or $DocenteDos.Length -gt 256 -or $DocenteUno -eq $DocenteDos) {
    throw 'Indica dos cuentas distintas y válidas para las filas docentes.'
}

$servidor = 'Server=(localdb)\MSSQLLocalDB;Integrated Security=True;Connect Timeout=5'
$master = New-Object System.Data.SqlClient.SqlConnection "$servidor;Database=master"
try {
    $master.Open()
    $comando = $master.CreateCommand()
    $comando.CommandText = "IF DB_ID(N'BD_AURA') IS NOT NULL THROW 50001, 'BD_AURA ya existe', 1;"
    [void] $comando.ExecuteNonQuery()
    $comando.CommandText = 'CREATE DATABASE [BD_AURA];'
    [void] $comando.ExecuteNonQuery()
} finally {
    $master.Dispose()
}

$base = New-Object System.Data.SqlClient.SqlConnection "$servidor;Database=BD_AURA"
try {
    $base.Open()
    $tx = $base.BeginTransaction()
    try {
        $comando = $base.CreateCommand()
        $comando.Transaction = $tx
        $comando.CommandText = [IO.File]::ReadAllText((Join-Path $PSScriptRoot 'Esquema.sql'))
        $comando.Parameters.Add('@docenteUno', [Data.SqlDbType]::NVarChar, 256).Value = $DocenteUno
        $comando.Parameters.Add('@docenteDos', [Data.SqlDbType]::NVarChar, 256).Value = $DocenteDos
        [void] $comando.ExecuteNonQuery()
        $tx.Commit()
    } finally {
        $tx.Dispose()
    }
} finally {
    $base.Dispose()
}
Write-Output 'BD_AURA creada con dos docentes y asignaciones independientes.'
