# Acta de pruebas sobre la entrega

**366 aprobadas, 0 fallidas en la regresión final.** Regresion.log contiene 40 comprobaciones de consola, 230 HTTPS y 96 de registro. Se conservaron 362 y se incorporaron cuatro de roles y auditoría. No se suman a esa cifra las siguientes pruebas adicionales.

- Debug.log y Release.log documentan la compilación desde la copia de entrega. Se normalizaron las rutas del compilador.
- Instalacion.log documenta base vacía, actualización repetida, administrador inicial, rechazo de segunda inicialización, permisos y restauración independiente. Esquema.log y Auditoria.log recogen consultas de la ejecución final. El lote independiente InstalarDemo.sql se probó en un catálogo vacío de LocalDB. Se corrigieron errores de transacciones entre lotes y de parámetros en la creación de objetos. La versión incluida pasó Verificar.sql y DBCC CHECKDB, con ocho matrículas, siete sesiones y cero cuentas Identity. Las sondas Sonda*.log proceden de la validación previa del mismo Release. El adaptador de acceso SQL remoto y el hosting externo no se ejecutaron.
- Recorrido.log corresponde a Edge real y una restauración nueva de Demo012.bak con la migración 013. Se utilizó un programa de ejemplo, se creó la unidad y se completaron las altas. La asignación precede al grupo por su relación SQL. Parte de los formularios se envió mediante Fetch autenticado con token. Se probaron tres sesiones del mismo día. Los límites del calendario se comprueban aparte.
- La presencia se almacena como A y se muestra como P. La falta pasó a FJ y la inasistencia de 33,33 % a 0 %. Se verificaron una imagen PNG válida, descarga autorizada, rechazo al docente, tres marcas, cuatro eventos de asistencia, 16 de gestión, un reporte recibido y cero códigos temporales restantes. Se comprobó el libro Edge/reporte.xlsx y se repitieron consultas tras cerrar sesiones, reiniciar IIS Express y autenticar los tres perfiles.
- Edge/visual.json y 172 PNG cubren 43 vistas a 320, 375, 768 y 1366 px. Los detectores aplicados no señalaron desbordamiento, controles sin nombre, imágenes incompletas, errores de codificación ni contraste insuficiente. Se probó Tab en acceso. No hubo revisión manual exhaustiva de todos los estados, modales, tecnologías asistivas o dispositivos.
- SondaExtendida.log y Recorrido.log comprueban configuración, HTTPS, API anónima y recursos privados. El login inicial de la web fue miembro de AuraWeb sin sysadmin ni db_owner. La prueba de privacidad podía encontrar el identificador del estudiante 7 por azar en un valor antifalsificación. Se excluye ese valor dinámico del análisis y se conservan los controles de acceso. Se corrigió el error 500 del informe sin riesgos y se repitió el recorrido completo.
- Bloqueados por infraestructura los ensayos de IIS completo, Windows independiente, SQL persistente remoto, DNS y TLS públicos. Sin ejecutar el modo interactivo manual, la reversión real de IIS ni una auditoría externa.

## Repetición desde la raíz en PowerShell 7.4 o posterior

Use las dependencias de LEEME-PRIMERO. Para recompilar añada MSBuild con herramientas web, paquetes NuGet y referencias 4.8. Para la automatización use Edge, Node compatible con --use-system-ca y Playwright instalado en una carpeta externa. Node solo ejecuta pruebas. Sustituya las rutas de herramientas por las instaladas.

    .\04-INSTALACION\VerificarEntrega.ps1
    .\06-PRUEBAS\Instalacion.ps1
    .\04-INSTALACION\Regresion.ps1 -MSBuild 'C:\ruta\MSBuild.exe'
    .\06-PRUEBAS\Recorrido.ps1 -Playwright 'C:\ruta\node_modules\playwright'

La corrida de regresión se realizó directamente con EnsayoRegistro.ps1 -Paquete -Completo tras compilar. El lanzador Regresion.ps1 hace una copia de trabajo para no alterar el manifiesto. Conserve los registros de cada ejecución fuera del sitio.

