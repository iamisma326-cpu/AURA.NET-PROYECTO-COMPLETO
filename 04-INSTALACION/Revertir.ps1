#requires -Version 7.4
[CmdletBinding(SupportsShouldProcess,ConfirmImpact='High')]
param([Parameter(Mandatory)][string]$DescriptorAnterior,[Parameter(Mandatory)][string]$Dominio,
 [Parameter(Mandatory)][string]$Huella,[switch]$Autorizar,[switch]$Institucional)
. "$PSScriptRoot\Comun.ps1"
$d=Get-Content -LiteralPath $DescriptorAnterior -Raw | ConvertFrom-Json
$ruta=(Resolve-Path -LiteralPath $d.Ruta).Path
if(!(Test-Path "$ruta\bin\AURA.Presentacion.dll")){throw 'Falta la versión anterior'}
[xml]$cfg=Get-Content "$ruta\Web.config" -Raw
if($cfg.configuration.'system.web'.compilation.debug -ne 'false' -or $cfg.configuration.'system.web'.customErrors.mode -ne 'On'){throw 'Versión no protegida'}
$b=[Data.SqlClient.SqlConnectionStringBuilder]::new($d.AURA_SQL)
ExigirDestino $b.InitialCatalog
if(!$b.Encrypt -or $b.TrustServerCertificate -or !$b.IntegratedSecurity -or !$b.DataSource.StartsWith('tcp:')){throw 'Se requiere SQL integrado cifrado'}
Registrar "Plan de retorno IIS a $ruta, catálogo $($b.InitialCatalog). No modifica datos."
if(!$Autorizar){return}
if(!$PSCmdlet.ShouldProcess($Dominio,'Recuperar configuración anterior de AURA-Net')){return}
& "$PSScriptRoot\SitioIIS.ps1" -Descriptor $DescriptorAnterior -Dominio $Dominio -Huella $Huella -Actualizar -Autorizar -Institucional:$Institucional -Confirm:$false
Registrar 'Recicle el pool AURA-Net, compruebe el sitio y valide las tres sesiones antes de abrir el tráfico.'
