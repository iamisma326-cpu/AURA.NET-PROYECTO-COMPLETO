# AURA.NET · Etapa 5

## Arranque local

Abrir AURA.NET.sln con Visual Studio 2026. Elegir AURA.Presentacion como inicio e IIS Express con HTTPS. Cerrar IIS Express antes de ejecutar las pruebas en el mismo puerto. La migración 009 ya se aplicó a BD_AURA. Para otra instalación local que haya llegado a 4.2, ejecutar desde la raíz de la solución en PowerShell 7 el comando `./BaseDatos/AplicarReportes.ps1 -Fut`. El script crea una copia COPY_ONLY, verifica los checksums, restaura en otra base, ejecuta CHECKDB y elimina únicamente esa restauración antes de migrar.

Para copiar la contraseña de una cuenta de demostración con el mismo usuario de Windows que la aprovisionó, sustituir el alias según el rol.

```powershell
$alias='estudiante7'
(Import-Clixml "$env:LOCALAPPDATA\AURA\Demo\$alias.xml").GetNetworkCredential().Password | Set-Clipboard
# Después de pegarla en el formulario
Set-Clipboard -Value ''
```

## Demostración

El recorrido necesita una falta F. No se insertan faltas de ejemplo en BD_AURA. Para probar automáticamente sin tocar las asistencias locales, ejecutar `./AURA.Pruebas/EnsayoRegistro.ps1` después de recompilar en Debug. Restaura una copia, levanta el sitio aislado y utiliza cuentas ficticias por HTTPS. Elimina esa copia y el sitio al terminar. El grupo y sesión 902 son exclusivos del ensayo. Para ejecutar solo los casos FUT se puede definir AURA_SOLO_FUT=1 en el proceso de PowerShell y quitar la variable al finalizar.

1. En una sesión de prueba con falta F de Gloria, entrar como estudiante7@aura.test. En Mis asistencias abrir la unidad y semana, seleccionar Solicitar justificación y escribir el motivo. Adjuntar si corresponde una imagen PNG. Revisar Mis solicitudes FUT.
2. Entrar como admin@aura.test. En Solicitudes FUT consultar la evidencia, escribir la respuesta y aprobar o rechazar. El rechazo conserva el expediente y permite presentar otra solicitud. La aprobación genera una alerta sin modificar la falta.
3. Entrar como docente2@aura.test. En Alertas académicas abrir Ver asistencia y regresar a la alerta. Confirmar Aplicar FJ. La alerta pasa al historial atendido. Revisar el reporte de esa semana y descargar un nuevo Excel.
4. Volver a entrar como estudiante7. Comprobar la FJ en Mis asistencias y el estado Aplicada por el docente en Mis solicitudes FUT. En Administración también se ve el estado final.

## Controles y trazabilidad

- Una sola bandeja en /fut. El rol se obtiene de Identity y se comprueba de nuevo por cuenta en SQL. AuraFut solo recibe lectura sobre las vistas filtradas y ejecución del procedimiento. La conexión LocalDB inicial conserva los privilegios del propietario local. No utilizarla como configuración de producción.
- Web.config contiene FutAdjuntoObligatorio. Cambiar false a true exige adjunto. Solo PNG, máximo 2 MiB antes y después de recodificar y 3000 × 3000 píxeles. La imagen guardada es una copia recodificada. El hash corresponde a esa copia. AdjuntosFUT hereda el propietario mediante FutId. Descarga autenticada para titular y Administración. El docente no ve el documento, el motivo ni la respuesta.
- La clave de envío evita repetir una operación. El índice único protege la versión de la falta y la referencia a la auditoría. El procedimiento usa aislamiento serializable y XACT_ABORT. Una decisión queda registrada en JustificacionesFUT con cuenta, hora UTC y respuesta. La aplicación definitiva enlaza AuditoriaAsistencias y cierra NotificacionesDocentes en la misma transacción.
- Una marca cambiada invalida la autorización anterior aunque vuelva a F. Se conserva el historial. Una FJ aplicada no admite revocación, reapertura ni edición manual. Si se detecta un error, escalar a Administración y conservar el expediente. Una futura rectificación requerirá una operación compensatoria autorizada y auditada. No editar las tablas directamente.
- Las consultas y exportaciones nuevas reflejan FJ, evaluada sin sumar faltas. Las capturas de reportes ya enviados permanecen intactas.
