[CmdletBinding(SupportsShouldProcess)]
param([Parameter(Mandatory)][string]$Servidor,[Parameter(Mandatory)][string]$Base,
 [Parameter(Mandatory)][string]$Bak,[Parameter(Mandatory)][string]$Directorio,
 [string]$Datos='BD_AURA',[string]$Log='BD_AURA_log')
. "$PSScriptRoot\Comun.ps1"
ExigirDestino $Base
if(!$PSCmdlet.ShouldProcess("$Servidor / $Base","Restaurar en catálogo nuevo desde $Bak")){return}
$cn=AbrirBase $Servidor master
try{
 Registrar "Restaurar en $Servidor / $Base"
 if(EjecutarSQL $cn "SELECT DB_ID(@base)" @{base=$Base} | Where-Object {$_ -is [int]}){throw 'Ya existe el catálogo'}
 $b=$Bak.Replace("'","''")
 $ruta=$Directorio.TrimEnd('\').Replace("'","''")
 $d=$Datos.Replace("'","''");$l=$Log.Replace("'","''")
 EjecutarSQL $cn "RESTORE VERIFYONLY FROM DISK=N'$b' WITH CHECKSUM"
 EjecutarSQL $cn "RESTORE DATABASE [$Base] FROM DISK=N'$b' WITH MOVE N'$d' TO N'$ruta\$Base.mdf',MOVE N'$l' TO N'$ruta\$Base.ldf',CHECKSUM"
 EjecutarSQL $cn "DBCC CHECKDB([$Base]) WITH NO_INFOMSGS,ALL_ERRORMSGS"
 Registrar 'Restauración terminada. Revise también el informe de integridad.'
}finally{$cn.Dispose()}
