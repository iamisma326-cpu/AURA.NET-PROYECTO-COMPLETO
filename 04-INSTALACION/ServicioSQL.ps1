[CmdletBinding(SupportsShouldProcess)]
param([Parameter(Mandatory)][string]$Servidor,[Parameter(Mandatory)][string]$Base,[Parameter(Mandatory)][string]$Login,[switch]$Conceder)
. "$PSScriptRoot\Comun.ps1"
ExigirDestino $Base
if($Login -notmatch '\A[\w.$-]+(\\[\w.$-]+)?\z' -or $Login.Length -gt 128 -or $Login -in 'sa','dbo','guest','public'){throw 'Use una identidad de servicio dedicada'}
$cn=AbrirBase $Servidor $Base
try{
 if($Conceder){
  if(!$PSCmdlet.ShouldProcess("$Servidor / $Base","Vincular $Login a AuraWeb")){return}
  EjecutarSQL $cn "SET XACT_ABORT ON; BEGIN TRAN"
  EjecutarSQL $cn "
  IF IS_SRVROLEMEMBER('sysadmin',@n)<>0 OR SUSER_SID(@n) IS NULL THROW 51722,'Login inválido',1;
  IF NOT EXISTS(SELECT 1 FROM sys.database_principals WHERE name=@n) CREATE USER [$Login] FOR LOGIN [$Login];
  IF NOT EXISTS(SELECT 1 FROM sys.database_principals WHERE name=@n AND sid=SUSER_SID(@n)) THROW 51723,'Identidad distinta',1;
  IF IS_ROLEMEMBER('AuraWeb',@n)=0 ALTER ROLE AuraWeb ADD MEMBER [$Login];" @{n=$Login}
 }
 $sql="EXECUTE AS LOGIN='$Login';
 SELECT CASE WHEN IS_SRVROLEMEMBER('sysadmin')=0 AND IS_MEMBER('db_owner')=0 AND IS_MEMBER('AuraWeb')=1 AND USER_NAME()<>'dbo'
 AND HAS_PERMS_BY_NAME(DB_NAME(),'DATABASE','CONTROL')=0
 AND HAS_PERMS_BY_NAME('dbo.Administrar','OBJECT','EXECUTE')=1
 AND ISNULL(HAS_PERMS_BY_NAME('dbo.AspNetUserRoles','OBJECT','INSERT'),0)=0
 AND ISNULL(HAS_PERMS_BY_NAME('dbo.Asistencias','OBJECT','DELETE'),0)=0
 AND ISNULL(HAS_PERMS_BY_NAME('dbo.AccesoTemporal','OBJECT','SELECT'),0)=0 THEN 1 ELSE 0 END; REVERT;"
 if((EjecutarSQL $cn $sql) -ne 1){throw 'No se cumplen los permisos requeridos'}
 if($Conceder){EjecutarSQL $cn 'COMMIT'}
 Registrar "Permisos verificados en $Base"
}finally{$cn.Dispose()}

