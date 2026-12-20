#requires -Version 7.4
param([switch]$Completo,[switch]$Demo,[switch]$Paquete)
if($Completo -and $Demo){throw 'Selecciona una suite'}
$origen=if($Demo){'BD_AURA_DEMO'}else{'BD_AURA'}
$ErrorActionPreference = 'Stop'
$ensayo = 'AuraEnsayo_' + [guid]::NewGuid().ToString('N')
$raiz = Join-Path $env:LOCALAPPDATA 'AURA'
$dir = Join-Path $raiz $ensayo
New-Item -ItemType Directory -Path $dir | Out-Null
$seguro = $dir.Replace("'","''")
$server = '(localdb)\MSSQLLocalDB'
$creada = $false
try {
    if($Paquete){
        if($Demo){throw 'El paquete usa su propia demo'}
        Copy-Item "$PSScriptRoot\..\..\03-BASE-DE-DATOS\Demo012.bak" "$dir\copia.bak"
        sqlcmd -S $server -E -b -d master -Q "RESTORE VERIFYONLY FROM DISK=N'$seguro\copia.bak' WITH CHECKSUM;
        RESTORE DATABASE [$ensayo] FROM DISK=N'$seguro\copia.bak' WITH MOVE 'AURA_Demo_d654e249' TO N'$seguro\datos.mdf',MOVE 'AURA_Demo_d654e249_log' TO N'$seguro\log.ldf',CHECKSUM;"
        if($LASTEXITCODE){throw 'No se pudo restaurar Demo012'}
        $creada=$true
        $null=[Reflection.Assembly]::LoadFrom((Resolve-Path "$PSScriptRoot\..\..\02-APLICACION-WEB\bin\BCrypt.Net-Next.dll").Path)
        $ClavesEnsayo=@{}
        $cnQA=[Data.SqlClient.SqlConnection]::new("Server=$server;Database=$ensayo;Integrated Security=True;Pooling=false")
        $cnQA.Open()
        try{
            $cmd=$cnQA.CreateCommand()
            $cmd.CommandText="IF EXISTS(SELECT 1 FROM dbo.AspNetUsers) THROW 51901,'Demo no vacía',1;UPDATE dbo.Usuarios SET CuentaWindows=@usuario WHERE Id=1"
            $null=$cmd.Parameters.AddWithValue('@usuario',[Security.Principal.WindowsIdentity]::GetCurrent().Name)
            $null=$cmd.ExecuteNonQuery()
            foreach($nombre in 'admin','docente1','docente2','estudiante','estudiante2','estudiante3','estudiante4','estudiante5','estudiante6','estudiante7','estudiante8'){
                $rol=if($nombre -eq 'admin'){'Administrador'}elseif($nombre.StartsWith('docente')){'Docente'}else{'Estudiante'}
                $perfil=if($nombre -eq 'admin'){[DBNull]::Value}elseif($rol -eq 'Docente'){[int]$nombre.Substring(7)}else{
                    $n=if($nombre -eq 'estudiante'){1}else{[int]$nombre.Substring(10)}
                    @(9101,9102,9103,9104,9201,9202,9203,9204)[$n-1]
                }
                $ClavesEnsayo[$nombre]=[guid]::NewGuid().ToString()
                $cmd=$cnQA.CreateCommand()
                $cmd.CommandText="DECLARE @id nvarchar(128)=NEWID();
                INSERT dbo.AspNetUsers(Id,UserName,Email,EmailConfirmed,PasswordHash,SecurityStamp,PhoneNumberConfirmed,TwoFactorEnabled,LockoutEnabled,AccessFailedCount,Activo,UsuarioId)
                VALUES(@id,@email,@email,0,@hash,NEWID(),0,0,1,0,1,@perfil);
                INSERT dbo.AspNetUserRoles(UserId,RoleId) SELECT @id,Id FROM dbo.AspNetRoles WHERE Name=@rol"
                $null=$cmd.Parameters.AddWithValue('@email',"$nombre@aura.test")
                $null=$cmd.Parameters.AddWithValue('@rol',$rol)
                $cmd.Parameters.Add('@perfil',[Data.SqlDbType]::Int).Value=$perfil
                $null=$cmd.Parameters.AddWithValue('@hash',[BCrypt.Net.BCrypt]::EnhancedHashPassword($ClavesEnsayo[$nombre],12))
                $null=$cmd.ExecuteNonQuery()
            }
        }finally{$cnQA.Dispose()}
    }else{
    sqlcmd -S $server -E -b -d master -Q "BACKUP DATABASE [$origen] TO DISK=N'$seguro\copia.bak' WITH COPY_ONLY,CHECKSUM;
    RESTORE VERIFYONLY FROM DISK=N'$seguro\copia.bak' WITH CHECKSUM;
    RESTORE DATABASE [$ensayo] FROM DISK=N'$seguro\copia.bak' WITH MOVE 'BD_AURA' TO N'$seguro\datos.mdf', MOVE 'BD_AURA_log' TO N'$seguro\log.ldf',CHECKSUM;"
    if ($LASTEXITCODE) { throw 'No se pudo restaurar la copia' }
    $creada = $true
    }
    foreach ($archivo in "010_Gestion.sql","011_Permisos.sql","012_Academia.sql","013_Control.sql") {
        sqlcmd -S $server -E -b -I -d $ensayo -i "$PSScriptRoot\..\BaseDatos\$archivo"
        if ($LASTEXITCODE) { throw "Error de migración en ensayo $archivo" }
    }
    robocopy "$PSScriptRoot\..\AURA.Presentacion" "$dir\sitio" /E /XD obj .vs /NFL /NDL /NJH /NJS /NP | Out-Null
    if ($LASTEXITCODE -ge 8) { throw 'Error al copiar sitio' }
    $p = "$dir\sitio\Web.config"
    if($Demo){
        . "$PSScriptRoot\..\Demo\Sitio.ps1"
        ConfigurarSitioDemo "$dir\sitio" $ensayo
    } else {
        (Get-Content $p -Raw).Replace('Initial Catalog=BD_AURA;', "Initial Catalog=$ensayo;") | Set-Content $p
    }
    if($Completo){
        if($env:AURA_SOLO_FUT){throw 'Desactive AURA_SOLO_FUT'}
        & "$PSScriptRoot\bin\Debug\net48\AURA.Pruebas.exe" --ensayo $ensayo
        if($LASTEXITCODE){throw 'Fallo consola'}
        & "$PSScriptRoot\IIS.ps1" -Ensayo $ensayo -Regresion
    }
    & "$PSScriptRoot\IIS.ps1" -Ensayo $ensayo -Demo:$Demo
} finally {
    if ($creada) {
        sqlcmd -S $server -E -b -d master -Q "IF EXISTS(SELECT 1 FROM sys.master_files WHERE database_id=DB_ID('$ensayo') AND physical_name=N'$seguro\datos.mdf') DROP DATABASE [$ensayo]"
        if ($LASTEXITCODE) { throw "Revisar la copia temporal $dir" }
    }
    if ((Split-Path $dir -Parent) -eq $raiz -and (Split-Path $dir -Leaf) -match '^AuraEnsayo_[a-f0-9]{32}$' -and
        (Resolve-Path -LiteralPath $dir).Path -eq $dir) { Remove-Item -LiteralPath $dir -Recurse -Force }
}







