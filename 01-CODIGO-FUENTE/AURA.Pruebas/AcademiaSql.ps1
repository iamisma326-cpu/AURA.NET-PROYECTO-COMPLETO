#requires -Version 7.4
param([ValidatePattern('^(AURA_AdminQA|AuraEnsayo_[0-9a-f]{32})$')][string]$Base='AURA_AdminQA')
$ErrorActionPreference='Stop'
$db=[System.Data.SqlClient.SqlConnection]::new("Server=(localdb)\MSSQLLocalDB;Database=$Base;Integrated Security=True")
$db.Open()
function ConsultarAcademia($sql){
 $cmd=$db.CreateCommand()
 $cmd.Transaction=$tx
 $cmd.CommandText=$sql
 try { $cmd.ExecuteScalar() } finally { $cmd.Dispose() }
}
function ProbarCambio($argsSql){
 $rev=ConsultarAcademia 'SELECT Revision FROM dbo.RevisionAcademica'
 ConsultarAcademia "DECLARE @a nvarchar(128)=(SELECT TOP 1 u.Id FROM dbo.AspNetUsers u JOIN dbo.AspNetUserRoles x ON x.UserId=u.Id JOIN dbo.AspNetRoles r ON r.Id=x.RoleId WHERE r.Name='Administrador' AND u.Activo=1); EXEC dbo.Administrar @a,$rev,$argsSql"
 if((ConsultarAcademia 'SELECT Revision FROM dbo.RevisionAcademica') -le $rev){throw 'Sin auditoría'}
}
$casos=@{
 'duplicado'=@(" 'asignaciones','crear',776601,101",51203)
 'semana16'=@("'sesiones','crear',778000,@grupo=776601,@horario=776601,@nombre='Fuera',@fecha='20310501'",51220)
 'cuarta'=@("'sesiones','crear',778000,@grupo=776601,@horario=776601,@nombre='Otra',@fecha='20310104'",51221)
 'sesion repetida'=@("'sesiones','crear',778000,@grupo=776601,@horario=776601,@nombre='Otra',@fecha='20310101'",2627)
 'matricula incompatible'=@("'matriculas','crear',776602,776610",51212)
 'grupo protegido'=@("'grupos','desactivar',776601",51214)
 'solapamiento'=@("'sesiones','crear',778000,@grupo=776601,@horario=776602,@nombre='Otra',@fecha='20310101'",51223)
 'historial'=@("'sesiones','editar',@hist,@nombre='No cambiar'",51213)
 'rol'=@("'estudiantes','desactivar',776610",51200)
}
try {
 foreach($caso in $casos.Keys){
  $tx=$db.BeginTransaction()
  try {
   ConsultarAcademia "INSERT dbo.Usuarios(Id,CuentaWindows,Activo) VALUES(776620,'qa776620',1); INSERT dbo.PerfilesEstudiantes(EstudianteId,Nombres,Apellidos) VALUES(776620,'Prueba','Perfil')"
   ProbarCambio "'estudiantes','vincular',776620,@correo='p776620@aura.test',@huella=0x04"
   foreach($item in @(
    "'docentes','crear',776601,@nombre='Uno',@correo='uno776601@aura.test',@huella=0x01",
    "'docentes','editar',776601,@nombre='Nuevo'",
    "'estudiantes','crear',776610,@nombre='Dos',@apellido='QA',@correo='dos776610@aura.test',@huella=0x02",
    "'estudiantes','editar',776610,@nombre='Cambio',@apellido='QA'",
    "'estudiantes','recuperar',776610,@huella=0x03",
    "'periodos','crear',776601,@nombre='QA2031',@fecha='20310101'",
    "'periodos','editar',776601,@nombre='QA2031B',@fecha='20310101'",
    "'horarios','crear',776601,@inicio='01:13',@fin='02:13'",
    "'horarios','editar',776601,@inicio='01:14',@fin='02:14'",
    "'horarios','crear',776602,@inicio='01:45',@fin='02:35'",
    "'asignaciones','crear',776601,101",
    "'grupos','crear',776601,@programa=1,@periodo=776601,@docente=776601,@unidad=101,@nombre='QA1'",
    "'grupos','editar',776601,@programa=1,@periodo=776601,@docente=776601,@unidad=101,@nombre='QA1B'",
    "'grupos','crear',776602,@programa=1,@periodo=776601,@docente=1,@unidad=101,@nombre='QA2'",
    "'matriculas','crear',776601,776610",
    "'sesiones','crear',776601,@grupo=776601,@horario=776601,@nombre='QA',@fecha='20310101'",
    "'sesiones','editar',776601,@nombre='Tema actualizado'",
    "'sesiones','crear',776602,@grupo=776601,@horario=776601,@nombre='QA',@fecha='20310102'",
    "'sesiones','crear',776603,@grupo=776601,@horario=776601,@nombre='QA',@fecha='20310103'"
   )){
    ProbarCambio $item
    $partes=$item.Split(',')
    if($partes[1] -eq "'crear'"){
     $clave=$partes[2]
     if($partes[0] -in "'matriculas'","'asignaciones'"){$clave+=','+$partes[3]}
     foreach($accion in 'desactivar','activar'){ProbarCambio "$($partes[0]),'$accion',$clave"}
    }
   }
   $prueba=$casos[$caso]
   $sql=$prueba[0]
   if($caso -eq 'historial'){
    $hist=ConsultarAcademia 'INSERT dbo.Asistencias(SesionId,EstudianteId,GrupoId,DiaId,Estado) SELECT Id,776610,776601,DiaId,''A'' FROM dbo.Sesiones WHERE Id=776601; SELECT 776601'
    if(!$hist){throw 'Se requiere historial'}
    $sql=$sql.Replace('@hist',"$hist")
   }
   try {
    if($caso -eq 'rol'){ConsultarAcademia "EXEC dbo.Administrar 'sin-rol',0,$sql"}
    else {ProbarCambio $sql}
    throw "Aceptó $caso"
   } catch {
    if($_.Exception.GetBaseException().Number -ne $prueba[1]){throw}
    "OK $caso"
   }
  } finally {if($tx.Connection){$tx.Rollback()}}
 }
} finally {$db.Dispose()}


