# AURA.NET · Guion de demostración 6.1

## Activar y desactivar

La instalación ya está preparada en este equipo. En Visual Studio 2026 abre AURA.NET.sln. Si cambiaste código, recompila Debug. En una terminal PowerShell 7.4 o superior situada en la carpeta que contiene AURA.NET.sln ejecuta:

```powershell
.\Demo\Iniciar.ps1
```

Deja esa terminal abierta. Entra en https://localhost:44362/cuenta/login y confirma el distintivo DEMO · BD_AURA_DEMO · Datos ficticios. Si no aparece, detente. No uses F5 para introducir datos ficticios. IIS Express puede tardar al compilar Razor por primera vez. Pulsa Ctrl+C en la terminal para detener la demo. Las escrituras se conservan en BD_AURA_DEMO. F5 en Visual Studio continúa usando BD_AURA por el puerto 44361. No se cambia el Web.config del proyecto.

La copia de sitio se genera en %LOCALAPPDATA%\AURA\Demo61\sitio. La cookie de demostración es __Host-AuraDemo61. Usa perfiles de navegador diferentes para cada rol o cierra sesión al cambiar de cuenta. No publiques la carpeta ni compartas archivos de credenciales o respaldos.

Para obtener una contraseña ficticia ya aprovisionada desde el mismo perfil de Windows ejecuta en otra terminal, cambiando el alias según el rol. Pega la contraseña en la página y limpia el portapapeles.

```powershell
$alias='docente1'
(Import-Clixml "$env:LOCALAPPDATA\AURA\Demo\$alias.xml").GetNetworkCredential().Password | Set-Clipboard
# Tras pegarla
Set-Clipboard -Value ''
```

El correo es el alias seguido de @aura.test. Administrador usa admin. Docentes usan docente1 y docente2. Los alias estudiantiles son estudiante (Alma), estudiante2 (Bruno), estudiante3 (Celia), estudiante4 (Diego), estudiante5 (Elena), estudiante6 (Fabio), estudiante7 (Gloria) y estudiante8 (Hugo). Celia y Hugo tienen matrícula inactiva.

## Exposición de los tres roles

1. Entra como docente1. En el Dashboard pulsa Consultar unidades y muestra GET /api/mis-unidades en F12 → Red. Se recibe Programación I, id 101. Docente2 recibe Gestión de bases de datos, id 202.
2. Abre Mis unidades → Programación I → I-A → 2026-II. Muestra las 15 semanas. En la semana 1 hay dos horarios el primer día y tres fechas. Las marcas históricas están protegidas. En Reportes → Consolidado muestra a Alma con 5 % (3 T equivalen a una falta), Bruno con 25 % y Diego con 30 %. Diego tiene 6 F y 1 FJ entre 20 evaluadas.
3. En Reportes → I-A → semana 6 descarga el Excel inicial y guárdalo por separado. Comprueba PORTADA y ASISTENCIA, el DNI de Diego 00003104 y su F del lunes 12/10/2026 a las 08:00, sesión 61106. El porcentaje semanal difiere del consolidado.
4. Como estudiante4 abre Mis solicitudes FUT. Semanas 2, 3, 4 y 5 tienen, respectivamente, pendiente, rechazada, aprobada y aplicada. Para el flujo nuevo abre Mis asistencias → I-A → semana 6 → Solicitar justificación. Escribe un motivo ficticio y envía. No se exige archivo. Si adjuntas un PNG ficticio debe tener como máximo 2 MiB y 3000 × 3000 píxeles.
5. Como admin revisa el panel, docentes, estudiantes y los dos reportes iniciales (I-A semana 5 e III-B semana 7). En Solicitudes FUT aprueba la nueva de Diego de la semana 6 con una respuesta. La aprobación no cambia F por sí sola.
6. Como docente1 abre Alertas académicas. Elige la semana 6, sesión 61106, no la alerta preparada de semana 4. Abre Ver asistencia, vuelve y confirma Aplicar FJ. Descarga el Excel de la misma semana y compara la celda de Diego. Pulsa Mandar reporte. Como admin comprueba la nueva captura.
7. Como estudiante4 abre Mis asistencias → I-A → 2026-II sin filtro semanal. Diego pasa de 6/20 a 5/20, del 30 % al 25 %. Mis solicitudes FUT muestra Aplicada por el docente. No edites la asistencia de I-A antes de este paso porque cambiaría el denominador.
8. Para P/F/T usa docente2 → Agenda de hoy → III-B. Marca P para Elena, F para Fabio y T para Gloria con una observación, guarda y recarga. El 15/12/2026 corresponde a la sesión 212 de las 14:00. En SQL P visual se guarda como A. También hay una sesión de hoy para docente1 a las 08:00. Las sesiones sin registro no cuentan en el denominador.

El inicio usa la fecha de Lima. Hoy.sql reutiliza la fecha existente o añade una sesión por grupo si hay cupo. Nunca crea una cuarta fecha semanal. Si se alcanza el límite, el aviso de consola informa que no se añadió la fecha. Después del periodo original abre un periodo de práctica para la marcación actual. Para el historial y los porcentajes de referencia conserva la selección 2026-II. Los cambios de día futuros no se han ensayado en el reloj real.

## Verificación y ensayo sin consumir el escenario

Cierra IIS Express antes de las pruebas y ejecuta desde la raíz de la solución con la compilación Debug y Node.js instalado.

```powershell
.\Demo\Verificar.ps1
.\Demo\Iniciar.ps1 -Comprobar
.\AURA.Pruebas\EnsayoRegistro.ps1 -Completo
.\AURA.Pruebas\EnsayoRegistro.ps1 -Demo
.\Demo\Verificar.ps1
```

- Verificar compara las 25 huellas SHA-256 del contenido original, incluidos los datos Identity, contra la lectura actual de BD_AURA. Si usaste la aplicación habitual desde el respaldo puede haber diferencias legítimas. No restaura ni sobrescribe datos.
- Comprobar inicia y detiene el sitio local 44362, comprueba login, cookie, API y reporte. Completo redirige las 333 comprobaciones a una copia temporal del desarrollo. No ejecutes directamente IIS.ps1 ni el ejecutable sin --ensayo si buscas aislamiento.
- Demo crea una restauración temporal de BD_AURA_DEMO, ejecuta 39 comprobaciones (incluye las 16 de API también ejecutadas en la regresión) y elimina solo esa restauración. Usa el puerto 44361. Ejecuta este ensayo antes de consumir manualmente el escenario porque espera la semana 6 sin solicitar y los valores iniciales. Es repetible mientras la base de demostración conserve el escenario.
- En el ensayo del 15/12/2026 pasaron 40 de consola, 197 HTTPS, 96 de registro/FUT y las 39 de la demo. Se comprobaron nuevamente las huellas y no quedaron bases AuraEnsayo.

## Trazabilidad y recuperación

Demo/Crear.ps1 se ejecutó una sola vez. Verificó el respaldo COPY_ONLY con checksum y RESTORE VERIFYONLY, restauró BD_AURA_DEMO con archivos separados, ejecutó CHECKDB y comparó los datos. Rechaza una demo preexistente. Demo/Historia.sql se ejecutó con sqlcmd -b -I -f 65001 contra BD_AURA_DEMO. El procedimiento dbo.CargarHistoriaDemo61 comprueba catálogo, propietario y plantilla. Carga 102 marcas iniciales y registra la auditoría, luego usa TramitarFUT para la FJ y MandarReporte para las capturas. La propiedad AURA61 identifica el lote y evita recargarlo. La carga no modifica GuardarAsistencias. Reejecutar no revierte los cambios realizados durante la exposición.

El directorio privado %LOCALAPPDATA%\AURA\Demo61 contiene el respaldo original origen_49afaba3ab834071930b5242df4b2291.bak y escenario_inicial_61.bak con el escenario listo. Ambos pasaron RESTORE VERIFYONLY. Para repetir manualmente tras haber consumido el caso, conservar la demo usada y restaurar escenario_inicial_61.bak en otra base con archivos independientes mediante MOVE. Validar antes de configurar otra copia del sitio. No utilizar WITH REPLACE ni apuntar la restauración a BD_AURA.

## Para 6.2

Separar alertas del 25 % y riesgo del 30 % en Administración, incorporar filtro de periodo, uniformizar errores y completar revisión visual, teclado, contraste y móviles. La prueba del consumidor usa Fetch real con DOM mínimo en Node. No se certificó la interfaz en dispositivos físicos.
