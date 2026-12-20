# AURA.NET · Auditoría general del 15 de diciembre de 2026

**Dictamen.** Apto para demostrar los flujos locales con datos preparados. Pendiente de habilitar la operación institucional en Windows/IIS. No se publicaron archivos ni se aplicaron migraciones.

## Evidencia reproducida

- MSBuild de Visual Studio 2026 compiló los cinco proyectos en Debug y Release. Release se compiló con OutDir temporal. Las pruebas de ejecución se hicieron en Debug, con IIS Express HTTPS en localhost:44361.
- Pasaron 333 comprobaciones. AURA.Pruebas.exe registró 40, IIS.ps1 registró 197 y EnsayoRegistro.ps1 registró 96. Las 327 de ER-06 están incluidas, más seis de la reorganización MVC. Los cinco scripts de presentación pasaron node --check.
- SQL Server 17.00.4025 LocalDB, BD_AURA con 25 tablas, 7 vistas y 3 procedimientos. Ninguna FK ni CHECK deshabilitada o sin validar. La consulta LINQ generó JOIN de AsignacionesDocentes, UnidadesDidacticas, Docentes y Usuarios con filtro docente parametrizado.
- Se verificó y restauró una copia de ensayo para las escrituras académicas. Las pruebas ordinarias utilizan cuentas ficticias, operaciones reversibles y una cuenta temporal de Identity en la base local. No ejecutar la suite contra producción. Tras la suite quedaron 11 cuentas, 8 matrículas, cero asistencias, cero reportes recibidos, cero FUT y ninguna base AuraEnsayo.
- Código, configuración, scripts y módulos SQL revisados sin referencias activas a AURUS ni integración con Google. No se hizo revisión visual interactiva, certificación WCAG, auditoría de infraestructura externa ni ensayo de carga.

## Matriz de riesgos y acciones

| Funcionalidad | Estado real | Problema o límite observado | Prioridad | Acción |
|---|---|---|---|---|
| MVC y capas | Operativo | 5 proyectos, 7 controladores, 9 vistas, LoginViewModel y 6 carpetas de presentación | Baja | Conservar estructura y pruebas |
| Identidad y tres paneles | Operativo en local | 1 administrador, 2 docentes y 8 estudiantes ficticios. Sin ciclo institucional de gestión de cuentas | Alta | Altas, recuperación, bajas lógicas, roles y trazabilidad |
| Docente y calendario | Operativo | 2 grupos, 7 sesiones en semanas 1 y 15. Solo la 212 del grupo 2 coincide con el 15/12/2026 de Lima | Alta para demo | Preparar copia con sesión del día de exposición y marcas de ejemplo |
| Matrículas y panel personal | Operativo | 6 activas y 2 inactivas. Sin mantenimiento web | Alta | Gestión de matrículas por periodo y grupo |
| Registro P/F/T | Operativo en ensayo | La edición manual depende del día y del estado. Las marcas locales están vacías | Alta para demo | Probar en copia y no relajar la regla de fecha |
| Reportes y Excel | Operativo | Las capturas enviadas conservan la instantánea. Una FJ posterior se refleja en nuevas consultas y archivos | Media | Explicar la diferencia entre captura y reporte actual |
| Administración | Parcial | Catálogos de consulta, búsquedas, detalle, paginación, bandeja y decisiones FUT. Sin mantenimiento de oferta, horarios ni padrones | Alta | Implementar gestión validada, auditada y reversible |
| Indicador de riesgo | Parcial | AdministracionSql.Panel rotula como riesgo el total desde 25 %. Reporte.cs define riesgo desde 30 %. La consulta agrega grupos activos sin selector de periodo y agrupa en memoria | Alta | Separar prevención y riesgo, delimitar periodo, agregar en SQL y probar límites |
| FUT y FJ | Operativo en ensayo | PNG hasta 2 MiB y 3000 × 3000. Aplicación definitiva. Sin revocación web | Media | Validar política documental, retención y procedimiento de corrección |
| API y Fetch | Operativo | 200 para cada docente, 401 anónimo, 403 para otros roles y 400 con parámetros. Fetch real en Node con DOM mínimo | Media | Confirmar en navegador. WCF solo si lo exige el laboratorio |
| Formularios y controles | Parcial | 17 formularios con token. Sin botones ficticios evidentes. Hay respuestas de error en texto plano y códigos sin vista | Media | Unificar mensajes y reintentos. Comprobar doble envío y navegación atrás |
| Responsive y accesibilidad | Parcial | Viewport, media queries, foco, etiquetas y estados presentes. FUT depende del CSS común. Sin medición de contraste ni prueba de teclado | Media | Validar 320, 375, 768 y 1366 px, zoom 200 %, teclado y lector de pantalla |
| SQL y despliegue | Bloqueado para producción | La cuenta de Windows probada es sysadmin y db_owner. Web.config usa LocalDB e Integrated Security. Los usuarios restringidos no sustituyen una identidad inicial de mínimos permisos | Crítica | Instancia de servidor, identidad de aplicación y permisos acotados. Validar el cambio de contexto e Identity |
| IIS | Pendiente | debug=true, sin transformación Release ni perfil de publicación encontrado. IIS Express probado. No se detectaron W3SVC ni appcmd localmente | Crítica | Preparar IIS de preproducción, HTTPS, configuración externa, logs y recuperación. Revisar rutas absolutas si se aloja en subcarpeta |
| Google Login y Sheets | Ausentes | Identity local y descarga XLSX | Opcional | Confirmar alcance antes de desarrollar |
| AURUS | Excluido | Sin referencias activas encontradas | Ninguna | Mantener excluido |

## Puntos de inspección

- AURA.Presentacion/App_Start/RouteConfig.cs registra /docente/dashboard, /docente/unidades, /docente/reportes, /admin, /alumno, /fut y /api/mis-unidades. Startup.cs revalida identidad, bloqueo, sello y roles. La cookie es Secure, HttpOnly y Lax, con 30 minutos de duración. Identidad.cs establece BCrypt, cinco fallos y bloqueo de 15 minutos.
- AURA.Datos/UnidadesSql.cs, AlumnoSql.cs y FutSql.cs usan AuraDataContext. Los contextos restringidos son AuraLectura, AuraAlumno, AuraRegistro, AuraEnvio, AuraBandeja y AuraFut. Los procedimientos son GuardarAsistencias, MandarReporte y TramitarFUT.
- AURA.Negocio/Reporte.cs calcula (F + parte entera de T/3) sobre A + F + T + FJ. P histórico y registros ausentes quedan fuera. Revisar el rótulo agregado de AURA.Datos/AdministracionSql.cs y Views/Admin/Index.cshtml.
- AURA.Pruebas/CasosRegistro.ps1, Fut.ps1, Reportes.ps1, Alumno.ps1, Api.ps1 y Consumidor.cjs recogen las pruebas HTTP invocadas por los dos scripts principales.

## Secuencia recomendada

1. Ensayar la demo en una copia reproducible con fecha de Lima, tres roles, curso propio y ajeno, F, T y una solicitud. Comprobar el XLSX antes y después de aplicar FJ. El ensayo automático elimina la copia al terminar.
2. Corregir el indicador del administrador y verificar periodos, formularios, móviles, accesibilidad y manejo de errores.
3. Habilitar administración por dependencias. Primero cuentas y perfiles, luego periodos, programas, unidades, grupos, asignaciones y horarios, por último matrículas, sesiones y cierres. Registrar actor, hora y cambios.
4. Preparar preproducción sin datos ficticios ni credenciales locales. Configurar IIS, SQL Server, permisos mínimos, TLS, registros, copias fuera del servidor y restauración probada.
5. Repetir regresión sobre datos de ensayo y validar en IIS con usuarios de prueba. Probar concurrencia, carga, restauración y reversión de versión. Autorizar producción solo después de la aceptación institucional.
