[CmdletBinding(SupportsShouldProcess)]
param([Parameter(Mandatory)][string]$Servidor,[Parameter(Mandatory)][string]$Base,
 [Parameter(Mandatory)][string]$Correo,[securestring]$Clave)
. "$PSScriptRoot\Comun.ps1"
if($Base -notmatch '^[a-zA-Z0-9_-]{2,100}$' -or $Base -in 'master','msdb','tempdb','model','BD_AURA'){throw 'Destino no admitido'}
if($Servidor -notmatch '^tcp:[a-zA-Z0-9.-]+(,[0-9]{1,5})?$'){throw 'Indique tcp:servidor,puerto'}
$Correo=$Correo.Trim().ToLowerInvariant()
if($Correo.Length -gt 256 -or [Net.Mail.MailAddress]::new($Correo).Address -ne $Correo){throw 'Correo inválido'}
if(!$PSCmdlet.ShouldProcess("$Servidor / $Base",'Crear el único administrador inicial')){return}
if(!$Clave){$Clave=Read-Host 'Contraseña nueva de 16 a 128 caracteres' -AsSecureString}
if($Clave.Length -lt 16 -or $Clave.Length -gt 128){throw 'Longitud no permitida'}
$null=[Reflection.Assembly]::LoadFrom((Resolve-Path "$PSScriptRoot\..\02-APLICACION-WEB\bin\BCrypt.Net-Next.dll").Path)
$hash=[BCrypt.Net.BCrypt]::EnhancedHashPassword([Net.NetworkCredential]::new('',$Clave).Password,12)
$cred=Get-Credential -Message 'Cuenta SQL de instalación temporal. No utilice el correo de AURA.'
if(!$cred){throw 'Cancelado'}
$b=[Data.SqlClient.SqlConnectionStringBuilder]::new()
$b['Data Source']=$Servidor
$b['Initial Catalog']=$Base
$b['Encrypt']=$true
$b['TrustServerCertificate']=$false
$b['Pooling']=$false
$cred.Password.MakeReadOnly()
$cn=[Data.SqlClient.SqlConnection]::new($b.ConnectionString,[Data.SqlClient.SqlCredential]::new($cred.UserName,$cred.Password))
$cn.Open()
if($cn.Database -ne $Base){$cn.Dispose();throw 'Catálogo incorrecto'}
try{
 $sql=@"
SET XACT_ABORT ON;
BEGIN TRAN;
IF EXISTS(SELECT 1 FROM dbo.AspNetUsers WITH(UPDLOCK,HOLDLOCK)) THROW 51720,'Se requiere una base nueva sin cuentas',1;
DECLARE @id nvarchar(128)=NEWID(),@rol nvarchar(128)=(SELECT Id FROM dbo.AspNetRoles WHERE Name='Administrador');
IF @rol IS NULL THROW 51721,'Falta el rol',1;
INSERT dbo.AspNetUsers(Id,UserName,Email,EmailConfirmed,PasswordHash,SecurityStamp,PhoneNumberConfirmed,TwoFactorEnabled,LockoutEnabled,AccessFailedCount,Activo)
VALUES(@id,@email,@email,0,@hash,NEWID(),0,0,1,0,1);
INSERT dbo.AspNetUserRoles(UserId,RoleId) VALUES(@id,@rol);
INSERT dbo.AuditoriaGestion(Actor,Modulo,Recurso,Despues) VALUES(@id,'cuentas',@id,'alta inicial');
COMMIT;
"@
 EjecutarSQL $cn $sql @{email=$Correo;hash=$hash}
 Registrar "Alta inicial completada en $Base"
}finally{$cn.Dispose();$hash=$null}

