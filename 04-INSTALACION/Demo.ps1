[CmdletBinding(SupportsShouldProcess)]
param([Parameter(Mandatory)][string]$Servidor,[Parameter(Mandatory)][string]$Base)
. "$PSScriptRoot\Comun.ps1"
if($Servidor -notmatch '^\(localdb\)\\[\w-]+$' -or $Base -notmatch '^AURA_Demo_[A-Za-z0-9_]+$'){throw 'Solo se admite AURA_Demo_ en LocalDB'}
if(!$PSCmdlet.ShouldProcess($Base,'Crear nueva base de datos ficticios')){return}
& "$PSScriptRoot\Base.ps1" -Servidor $Servidor -Base $Base -Modo Nueva
$cn=AbrirBase $Servidor $Base
try{
 EjecutarSQL $cn "SET XACT_ABORT ON; BEGIN TRAN;
 INSERT dbo.Usuarios(Id,CuentaWindows,Activo) VALUES (1,'AURA-FICTICIO\docente1',1),(2,'AURA-FICTICIO\docente2',1);
 INSERT dbo.Docentes(Id,UsuarioId,Activo) VALUES(1,1,1),(2,2,1);
 INSERT dbo.UnidadesDidacticas(Id,Nombre) VALUES(101,N'Programación I'),(202,N'Gestión de bases de datos');
 INSERT dbo.AsignacionesDocentes(DocenteId,UnidadId) VALUES(1,101),(2,202);"
 foreach($f in '003_Demo.sql','005_DemoMatriculas.sql'){
  $lote=(Get-Content "$PSScriptRoot\..\03-BASE-DE-DATOS\$f" -Raw -Encoding UTF8).Replace("'BD_AURA'","'$Base'")
  $null=EjecutarSQL $cn $lote
 }
 EjecutarSQL $cn "UPDATE dbo.Usuarios SET Activo=1 WHERE Id IN (SELECT EstudianteId FROM dbo.PerfilesEstudiantes); COMMIT"
 Registrar 'Datos ficticios listos, sin cuentas Identity. Ejecute PrimerAdministrador.ps1'
}finally{$cn.Dispose()}
