[CmdletBinding(SupportsShouldProcess)]
param([Parameter(Mandatory)][string]$Servidor,[Parameter(Mandatory)][string]$Base,
 [ValidateSet('Nueva','Actualizar','Verificar')][string]$Modo='Verificar',[switch]$AzureSQL)
. "$PSScriptRoot\Comun.ps1"
ExigirDestino $Base
$dir=Join-Path $PSScriptRoot '..\03-BASE-DE-DATOS'
Registrar "Base $Modo $Servidor / $Base"
if($Modo -ne 'Verificar' -and !$PSCmdlet.ShouldProcess("$Servidor / $Base","Instalación $Modo")){return}
if($Modo -eq 'Nueva' -and !$AzureSQL){
 $master=AbrirBase $Servidor master
 try{EjecutarSQL $master "IF DB_ID(N'$Base') IS NULL CREATE DATABASE [$Base]"}finally{$master.Dispose()}
}
$cn=AbrirBase $Servidor $Base
try{
 $n=EjecutarSQL $cn 'SELECT COUNT(*) FROM sys.tables'
 if($Modo -eq 'Nueva' -and $n -ne 0){throw 'Se requiere un catálogo vacío. Use Verificar o Actualizar para AURA existente.'}
 if($Modo -eq 'Actualizar'){
  EjecutarSQL $cn "IF OBJECT_ID('dbo.TramitarFUT','P') IS NULL OR OBJECT_ID('dbo.AuditoriaAsistencias','U') IS NULL OR OBJECT_ID('dbo.AlumnoSesiones','V') IS NULL OR OBJECT_ID('dbo.AspNetUsers','U') IS NULL THROW 51710,'Se requiere AURA 009 o posterior',1;"
 }
 if($Modo -ne 'Verificar'){
  $pasos=if($Modo -eq 'Nueva'){0,1,2,4,6,7,8,9,10,11,12,13}else{10,11,12,13}
  EjecutarSQL $cn 'SET QUOTED_IDENTIFIER ON; SET ANSI_NULLS ON; SET XACT_ABORT ON; BEGIN TRAN'
  foreach($i in $pasos){
   $archivo=if(!$i){'000_Inicial.sql'}else{(Get-Item "$dir\$($i.ToString('000'))_*.sql").Name}
   Registrar "Aplicando $archivo"
   $sql=(Get-Content "$dir\$archivo" -Raw -Encoding UTF8).Replace("'BD_AURA'","'$Base'")
   foreach($lote in ($sql -split '(?im)^\s*GO\s*$')){
    if($lote.Trim()){ $null=EjecutarSQL $cn $lote }
   }
  }
 }
 $null=EjecutarSQL $cn (Get-Content "$dir\Verificar.sql" -Raw)
 if($Modo -ne 'Verificar'){EjecutarSQL $cn "IF @@TRANCOUNT<>1 THROW 51711,'Transacción inesperada',1; COMMIT"}
 Registrar 'OK esquema 013'
}catch{
 if($cn.State -eq 'Open'){EjecutarSQL $cn 'IF @@TRANCOUNT>0 ROLLBACK'}
 Registrar 'ERROR en base. Operación interrumpida.'
 throw
}finally{$cn.Dispose()}

