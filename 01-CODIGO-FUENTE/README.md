# AURA.NET · MVC 5 y servicios web

ASP.NET MVC 5.2.9 sobre .NET Framework 4.8. Acceso local por HTTPS con ASP.NET Identity 2 y cookie OWIN.

## Organización MVC en Visual Studio 2026

Inventario final verificado con MSBuild. En el Explorador de soluciones expande AURA.Presentacion. Las seis carpetas tienen archivos incluidos en el proyecto. El inventario previo y los movimientos se describen en [Organización MVC](ORGANIZACION-MVC.md).

```text
AURA.NET.sln
├── AURA.Entidades
│   └── Administracion.cs, Calendario.cs, EstudianteMatriculado.cs, Marca.cs, UnidadDidactica.cs
├── AURA.Negocio
│   └── ConsultaDocente.cs, PanelAlumno.cs, RegistroManual.cs, RelojLima.cs, Reporte.cs
├── AURA.Datos
│   ├── AuraDataContext.cs, CalendarioFilas.cs, Identidad.cs, DemoTransaccion.cs
│   ├── AdministracionSql.cs, AlumnoSql.cs, CalendarioSql.cs, FutSql.cs
│   └── NominaSql.cs, RegistroSql.cs, ReportesSql.cs, UnidadesSql.cs
├── AURA.Presentacion
│   ├── App_Start/RouteConfig.cs
│   ├── Controllers/
│   │   ├── AdminController.cs, AlumnoController.cs, CuentaController.cs, FutController.cs
│   │   └── MisUnidadesController.cs, ReportesController.cs, UnidadesController.cs
│   ├── Models/LoginViewModel.cs
│   ├── Views/
│   │   ├── Admin/Index.cshtml, Admin/Error.cshtml
│   │   ├── Alumno/Index.cshtml, Alumno/Error.cshtml
│   │   ├── Cuenta/Login.cshtml, Fut/Index.cshtml, Reportes/Index.cshtml
│   │   └── Unidades/Index.cshtml, Unidades/Error.cshtml, Web.config
│   ├── Content/admin.css, alumno.css, aura.css, fut.css, panel.css, reportes.css, logo.png
│   ├── Scripts/alumno.js, fut.js, login.js, mis-unidades.js, panel.js
│   └── ClosedXML-LICENSE.txt, ExcelSemanal.cs, Global.asax, MvcApplication.cs, Startup.cs, Web.config
└── AURA.Pruebas
    ├── Cuentas.cs, Program.cs, Consumidor.cjs
    ├── Alumno.ps1, Api.ps1, CasosRegistro.ps1, EnsayoRegistro.ps1, Fut.ps1, IIS.ps1, Reportes.ps1
    └── ../BaseDatos/005_DemoMatriculas.sql (recurso incrustado)
```

### Cómo explicar el Laboratorio 12

1. Abre AURA.Entidades/UnidadDidactica.cs y Calendario.cs. El modelo académico conserva las unidades y la información de calendario. Para ver un modelo exclusivo de la interfaz abre AURA.Presentacion/Models/LoginViewModel.cs. Contiene destino, correo y error, sin contraseña. Controllers/CuentaController.cs lo entrega a Views/Cuenta/Login.cshtml.
2. En AURA.Presentacion abre App_Start/RouteConfig.cs y sigue /docente/unidades hasta Controllers/UnidadesController.cs. Index delega en Mostrar. El controlador coordina la petición y devuelve el modelo a Views/Unidades/Index.cshtml.
3. Abre AURA.Negocio/ConsultaDocente.cs. Valida la identidad y utiliza el contrato ILectorUnidades. AURA.Datos/UnidadesSql.cs implementa ese contrato. UnidadesDe compone la consulta y AuraDataContext.cs mapea las tablas de BD_AURA. Datos usa LINQ to SQL en las lecturas académicas y ADO.NET en las escrituras transaccionales.
4. Abre AURA.Pruebas/Program.cs para mostrar la consulta parametrizada y AURA.Pruebas/IIS.ps1 para las verificaciones HTTP. Pruebas es el quinto proyecto, independiente de la ejecución de las páginas.

### Laboratorio 14 y alcance de la demostración

El laboratorio usa WCF. AURA implementa el servicio con ASP.NET Web API 2 dentro del proyecto MVC. Abre Controllers/MisUnidadesController.cs y Scripts/mis-unidades.js. El contrato actual es GET /api/mis-unidades con JSON y sesión OWIN. El navegador usa Fetch. WCF define contratos de servicio y operaciones, endpoints y bindings. Puede exponer SOAP con metadatos WSDL o usar HTTP de otras formas. AURA no contiene un servicio WCF ni un proxy WCF. El ejemplo demuestra implementación y consumo HTTP, pero no acredita una exigencia específica de WCF.

Mantener la API para ER-06 mientras la consigna solo exija servicios web. Si el profesor exige específicamente WCF, planificar por separado un proyecto AURA.ServiciosWcf para .NET Framework 4.8. Definir un contrato de lectura con DTO mínimos, reutilizar ConsultaDocente y UnidadesSql, diseñar autenticación y propagación segura de identidad verificable antes de habilitar el servicio y probar autorización por recurso. Agregar un consumidor de prueba con referencia de servicio y validar en paralelo las dos interfaces bajo HTTPS. El contrato, el alojamiento y la autenticación adicionales requieren pruebas propias. Ninguno de esos cambios forma parte de esta reorganización.

Consulta el [guion de exposición ER-06](ER-06.md) y la [guía FUT](ETAPA5.md).

## Ejecutar en Visual Studio 2026

1. Instala ASP.NET y desarrollo web, el paquete de destino de .NET Framework 4.8, IIS Express con certificado local de confianza, SQL Server LocalDB y sqlcmd. Usa la cuenta Windows propietaria de la instancia.
2. Abre AURA.NET.sln y establece AURA.Presentacion como proyecto de inicio. Restaura NuGet y recompila en Debug.
3. En el equipo ya preparado basta con F5 (IIS Express) y https://localhost:44361/. Si Visual Studio conserva ajustes anteriores, habilita autenticación anónima de IIS y deshabilita Windows. MVC protege las rutas con autorización global.
4. Para copiar la contraseña local sin imprimirla, usa PowerShell en tu sesión de Windows. Cambia docente1 por docente2, admin o estudiante según corresponda.

```powershell
(Import-Clixml "$env:LOCALAPPDATA\AURA\Demo\docente1.xml").GetNetworkCredential().Password | Set-Clipboard
```

Pega la contraseña únicamente en el formulario local. Vacía el portapapeles después con Clear-Clipboard si está disponible o Set-Clipboard -Value ' '. Evita historial o sincronización del portapapeles para secretos.

| Correo | Acceso |
| --- | --- |
| docente1@aura.test | /docente/unidades/101 · Programación I |
| docente2@aura.test | /docente/unidades/202 · Gestión de bases de datos |
| admin@aura.test | Administrador · /admin |
| estudiante@aura.test | Alma · /alumno |

Abre /docente/unidades y prueba ambas direcciones de detalle. La unidad ajena debe responder 404. Agregar ?docenteId=2 no cambia el perfil. Cierra sesión, vuelve a intentar el listado y comprueba la redirección al login. Los otros roles reciben 403 en unidades.

## Preparar otra instalación local

Ejecuta desde AURA.NET después de compilar. Solo en una instancia sin BD_AURA se utiliza primero BaseDatos\Inicializar.ps1 para crear la base de la etapa 0. Nunca lo ejecutes sobre la base existente.

```powershell
powershell.exe -NoProfile -File .\BaseDatos\Actualizar.ps1
powershell.exe -NoProfile -File .\BaseDatos\Aprovisionar.ps1
powershell.exe -NoProfile -File .\BaseDatos\Actualizar.ps1 -Calendario -Demo
powershell.exe -NoProfile -File .\BaseDatos\Actualizar.ps1 -Matriculas -Demo
powershell.exe -NoProfile -File .\BaseDatos\Actualizar.ps1 -Asistencias
powershell.exe -NoProfile -File .\BaseDatos\AplicarReportes.ps1
powershell.exe -NoProfile -File .\BaseDatos\AplicarReportes.ps1 -Alumno
powershell.exe -NoProfile -File .\BaseDatos\Aprovisionar.ps1 -Alumnos
```

Actualizar crea una copia COPY_ONLY con CHECKSUM en %LOCALAPPDATA%\AURA\Respaldos, exige RESTORE VERIFYONLY y aplica 001_Identity.sql en una transacción. Compara los datos académicos antes y después. El respaldo contiene datos privados, guárdalo fuera del repositorio. VERIFYONLY no equivale a una restauración completa.

Aprovisionar genera 24 bytes aleatorios por cuenta ficticia y protege las credenciales con DPAPI de Windows en %LOCALAPPDATA%\AURA\Demo. Solo el mismo usuario en el mismo equipo puede abrirlas. No copies esos XML al repositorio. Repetir el comando reutiliza las credenciales y rechaza cuentas incompatibles. No borres los XML, no hay recuperación de contraseñas en esta etapa. El aprovisionamiento presupone los usuarios académicos ficticios 1 y 2 de la etapa 0.

## Arquitectura y pruebas

Identity 2.2.4 usa EF6 solo para su almacén de cuentas. La inicialización automática está desactivada. BCrypt.Net-Next Enhanced con coste 12 implementa IPasswordHasher. El bloqueo dura 15 minutos tras cinco errores. La cookie de sesión Secure, HttpOnly y SameSite=Lax caduca a los 30 minutos. En cada solicitud se comprueban estado, bloqueo y sello de seguridad y se vuelven a cargar roles. Ambos formularios POST requieren token antifalsificación.

ConsultaDocente.AutorizarInstitucional usa NameIdentifier y el rol Docente. UnidadesSql enlaza AspNetUsers.UsuarioId con Usuarios y Docentes activos mediante LINQ to SQL. AsignacionesDocentes limita los listados y detalles. La ruta Windows anterior se conserva para la demostración de integración original.

Con IIS Express detenido y el puerto 44361 libre, ejecuta desde la raíz de la solución:

```powershell
.\AURA.Pruebas\bin\Debug\net48\AURA.Pruebas.exe
pwsh -NoProfile -File .\AURA.Pruebas\IIS.ps1
```

El ejecutable realiza 40 comprobaciones de integración, incluidas las 15 anteriores. Las pruebas de restricciones, asignación inactiva y repetición del aprovisionamiento usan transacciones con reversión. El script requiere PowerShell 7.4+, certificado de confianza y las once cuentas de demostración. Inicia IIS Express con configuración temporal, realiza 175 comprobaciones HTTPS y lo cierra. Inserta una cuenta de prueba temporal con el hash del administrador ficticio para probar desactivación y bloqueo, y la elimina en finally. Úsalo solo con datos ficticios. Las pruebas HTTP no ejecutan JavaScript ni evalúan el diseño visual.

## Dashboard y calendario · Etapa 1.2

Tras el login desde la raíz, abre /docente/dashboard. Un enlace local protegido puede devolver al destino inicial después de autenticarse. Desde el menú Mis unidades abre la unidad, una semana, un día y una sesión. La edición requiere que la fecha de clase sea hoy en Lima y el estado permita registro manual.

- Lucía Ramos (docente1) tiene Programación I, grupo I-A. La semana 1 tiene clases el 7, 9 y 11 de septiembre de 2026. El día 7 tiene dos horarios, 08:00–09:30 y 10:00–11:30. La sesión 115 corresponde al 14 de diciembre.
- Mateo Vega (docente2) tiene Gestión de bases de datos, grupo III-B. Sus fechas son 8 de septiembre y 15 de diciembre a las 14:00.
- El periodo 2026-II comienza el 7 de septiembre. Las semanas 2 a 14 están vacías. La etiqueta HOY se calcula en America/Lima mediante SA Pacific Standard Time de Windows, sin desplazar las fechas de demostración.
- La agenda y los totales se consultan mediante AuraDataContext. Se cuentan estudiantes distintos con matrícula activa y el Dashboard lee las marcas individuales de Asistencias mediante LINQ to SQL. Sin registros se muestra Sin datos.
- Cada grupo representa una asignación en un periodo. DiasClase reserva tres posiciones por semana como máximo. Una fecha solo puede ocupar una posición y varias sesiones pueden compartirla con horarios diferentes. Las 15 semanas se calculan desde el inicio del periodo, sin crear clases.

### Migración y comprobación local del 14 de diciembre de 2026

En otra instalación con Identity ya preparado, ejecuta el comando de preparación con -Calendario -Demo para añadir el calendario de demostración. Omite -Demo para instalar solo el esquema. El script respalda y verifica antes de aplicar 002_Calendario.sql y, con -Demo, 003_Demo.sql. No uses el conjunto ficticio en bases institucionales.

En %LOCALAPPDATA%\AURA\Respaldos quedaron BD_AURA_20261214_230837_736.bak antes de la migración y BD_AURA_20261214_231238_437.bak antes de repetirla. Ambos pasaron RESTORE VERIFYONLY con CHECKSUM. La segunda ejecución insertó cero filas. Se confirmaron 18 tablas, 4 cuentas, 2 grupos, 6 fechas y 7 sesiones. Las pruebas de calendario requieren los datos de demostración.


## Nómina de sesión · Etapa 1.3

En esta instalación el esquema y las dos nóminas ya están cargados. En otra base de demostración con la etapa 1.2 instalada, ejecuta desde AURA.NET:

```powershell
powershell.exe -NoProfile -File .\BaseDatos\Actualizar.ps1 -Matriculas -Demo
powershell.exe -NoProfile -File .\BaseDatos\Actualizar.ps1 -Asistencias
powershell.exe -NoProfile -File .\BaseDatos\AplicarReportes.ps1
```

Sin -Demo se aplica solo 004_Matriculas.sql. La migración presupone la tabla Matriculas vacía de la etapa 1.2 o perfiles ya vinculados. La clave foránea rechaza filas sin perfil. El script 005_DemoMatriculas.sql reserva los identificadores 9101 a 9104 y 9201 a 9204. No habilita cuentas Windows ni crea credenciales Identity.

Abre una sesión desde el calendario. En la semana 1, el docente 1 puede abrir el 7 de septiembre a las 08:00 y buscar Alma, Campos o 00123456. El docente 2 puede abrir el 8 a las 14:00 y buscar Elena, Torres o 00234567. Cada grupo muestra cuatro filas, tres activas y una inactiva. Se cuenta solo alumnado activo en el Dashboard. La búsqueda admite parte del nombre o apellido y DNI completo. La búsqueda usa POST protegido en consulta. En modo editable se filtra localmente para preservar los cambios y se guarda el grupo completo.

GruposAutorizados comprueba docente, usuario y asignación activos. LeerNomina valida la ruta completa en la consulta LINQ to SQL. La asistencia individual se incorpora en la etapa 2.

El 14 de diciembre de 2026 se verificaron con RESTORE VERIFYONLY y CHECKSUM los respaldos BD_AURA_20261214_233047_806.bak (previo) y BD_AURA_20261214_233219_976.bak (antes de repetir), en %LOCALAPPDATA%\AURA\Respaldos. La segunda ejecución conservó ocho perfiles y ocho matrículas sin duplicados. El esquema tiene 19 tablas y conserva cuatro cuentas Identity.


## Etapa 2 · Registro manual

Para una base de etapa 1.3 basta con ejecutar desde AURA.NET el siguiente comando una vez. En este equipo ya se aplicó.

```powershell
powershell.exe -NoProfile -File .\BaseDatos\Actualizar.ps1 -Asistencias
powershell.exe -NoProfile -File .\BaseDatos\AplicarReportes.ps1
```

El 15/12/2026 se verificaron con CHECKSUM y RESTORE VERIFYONLY los archivos BD_AURA_20261215_003022_264.bak (antes de la migración) y BD_AURA_20261215_003523_453.bak (antes de restringir consultas) en %LOCALAPPDATA%\AURA\Respaldos. No se insertaron marcas de demostración en BD_AURA.

### Registro en Visual Studio

Inicia AURA.Presentacion con IIS Express HTTPS. En Agenda de hoy abre una sesión programada o manual. La sesión de prueba del 15 de diciembre de 2026 corresponde a docente2@aura.test, Gestión de bases de datos, semana 15, día 22, sesión 212, de 14:00 a 15:30. La edición abarca el día local completo. En otra fecha esa sesión es de consulta. Las fechas no se desplazan automáticamente.

Selecciona una marca para cada matrícula activa, incluso si está oculta por el filtro. Las faltas justificadas se excluyen de la edición. El botón P guarda A. Una P almacenada indica pendiente histórico, sin preselección. F es falta y T admite una observación opcional de hasta 300 caracteres. Cambiar de T a P o F limpia la nota activa. Guarda con JavaScript habilitado. Ante un conflicto consulta la versión guardada en la nueva pestaña antes de recargar y conciliar las marcas.

El resumen de sesión cuenta por separado presentes, faltas, tardanzas, pendientes, justificadas y sin registrar. El indicador del Dashboard usa A sobre el total de A, F, T y FJ de matrículas activas. No adjudica una equivalencia a la tardanza ni asigna automáticamente FJ.

### Datos y seguridad

LeerNomina une las matrículas con Asistencias mediante LINQ to SQL. El POST verifica antifalsificación, cuenta, ruta protegida y versión por estudiante. RegistroSql usa parámetros tipados y el parámetro de tabla dbo.MarcasAula. dbo.GuardarAsistencias vuelve a validar la cuenta y el rol, asignación, grupo, fecha de Lima, estado, matrícula y versión. La transacción actualiza marcas, historial y resumen. El mismo reintento inmediato no duplica auditoría. Una versión obsoleta con cambios diferentes devuelve HTTP 409.

Las conexiones académicas web cambian sin reversión a AuraLectura (columnas necesarias) o AuraRegistro (procedimiento y tipo), sin reutilizar conexiones. La cuenta Windows propietaria de LocalDB sigue teniendo privilegios administrativos al conectar. Identity conserva su conexión previa. Para producción se requiere separar credenciales de servicio y administración.

### Ensayo aislado

Cierra IIS Express y ejecuta con PowerShell 7.4 o posterior tras compilar. Usa las cuentas de demostración y el certificado HTTPS de confianza.

```powershell
pwsh -NoProfile -File .\AURA.Pruebas\EnsayoRegistro.ps1
```

La suite restaura una copia temporal verificada con nombre único, configura una copia del sitio, crea allí un grupo de hoy, prueba las escrituras y elimina la copia al finalizar. La prueba de fallo de auditoría solo agrega una restricción en esa copia. No habilites la edición de fechas pasadas para probar el sistema. Los ensayos HTTP verifican HTML y persistencia sin automatizar clics del navegador.


## Etapa 3 · Reportes y estadísticas

No requiere migración. Con Visual Studio 2026 restaura NuGet y recompila AURA.NET.sln en Debug. Ejecuta AURA.Presentacion con IIS Express y abre /docente/reportes. El menú Mis cursos muestra los grupos con asignación activa. Selecciona el curso para ver las 15 semanas consolidadas o pulsa un número para analizar una semana. En Ver estudiantes se puede buscar por nombre, apellido o DNI completo. Expande el nombre para consultar su historial. La búsqueda solo filtra las filas visibles, sin cambiar los totales ni el Excel.

La consulta de reportes se ejecuta con AuraLectura y AuraDataContext. Los identificadores de docente proceden de la cuenta autenticada. Cada consulta de matrículas y marcas vuelve a filtrar los grupos por asignación, docente y usuario activos. Los DNI solo viajan en las respuestas autorizadas y en búsquedas POST con token. No compartas las descargas fuera de su ámbito autorizado.

### Cálculos

- Se muestra A como P · Presente. P histórica se muestra como Pendiente. Una fila inexistente se muestra como Sin registrar.
- Por estudiante, las marcas evaluadas son A + F + T + FJ. El porcentaje de inasistencia es 100 × (F + parte entera de T/3) / evaluadas. Una FJ participa en el denominador y aporta cero faltas injustificadas. Ninguna T se reescribe. La equivalencia se calcula sobre todo el intervalo seleccionado, sin sumar redondeos semanales ni mezclar estudiantes.
- La alerta preventiva empieza en 25 % y el riesgo de desaprobación en 30 %, antes de redondear para mostrar. Sin evaluaciones no se asigna porcentaje ni alerta.
- El gráfico de distribución divide cada categoría por las combinaciones de matrícula activa y sesión programada, incluidas las no marcadas. El Dashboard separa evaluadas, pendientes históricas y sin registrar. La presencia estricta es A / evaluadas. Los registros ausentes y P históricos no entran en el cálculo de riesgo ni de presencia. Las semanas sin clases no generan registros.
- Las matrículas inactivas son consultables solo como historial. Se excluyen de alertas, totales y Excel. La condición de activa corresponde al estado actual de la matrícula, ya que no existe historial de cambios de matrícula.

### Excel y comprobaciones

Descargar Excel semanal genera en memoria PORTADA y ASISTENCIA mediante ClosedXML 0.105.0, licencia MIT conservada en AURA.Presentacion/ClosedXML-LICENSE.txt. La hoja de asistencia agrupa fechas en la fila 7 y separa horarios en la fila 8. La columna C contiene DNI de texto. Los valores y el resumen representan el corte al descargar, sin fórmulas externas ni sincronización.

El script IIS.ps1 ejecuta Reportes.ps1 para ambos docentes y comprueba semanas 1, 5 y 15, contenido XML de XLSX, búsqueda, acceso cruzado y sumas de comprobación de asistencia, auditoría y resumen. Con -EjemploExcel guarda una muestra de la semana 1 del grupo I-A en %LOCALAPPDATA%\AURA. EnsayoRegistro.ps1 comprueba los cinco estados sobre la copia temporal. El envío a Administración se documenta en la etapa 4.1. No hay FUT ni integraciones externas.


## Etapa 4.1 · Administración y reportes recibidos

La base local ya está actualizada. Para una instalación de etapa 3 ejecuta desde la raíz de la solución:

```powershell
powershell.exe -NoProfile -File .\BaseDatos\AplicarReportes.ps1
```

El script crea un respaldo COPY_ONLY con CHECKSUM, verifica el archivo y restaura una base con nombre único y rutas de datos independientes. Comprueba DBCC CHECKDB y el esquema antes de retirar la copia y aplicar 007_Reportes.sql. El 15/12/2026 se recuperó %LOCALAPPDATA%\AURA\Respaldos\BD_AURA_20261215_010306_641.bak con 21 tablas, cuatro cuentas, ocho matrículas y siete sesiones. Se añadió solo dbo.ReportesAcademicos. Los respaldos contienen información privada.

### Probar el flujo

1. Inicia AURA.Presentacion en IIS Express. Entra con docente1@aura.test y abre /docente/reportes/1/1. Selecciona Mandar reporte. La búsqueda de un estudiante no limita la captura semanal.
2. Anota el número de recepción que aparece después de confirmar la transacción. La captura puede indicar que no hay evaluaciones. No se generan marcas. Un envío idéntico conserva el número. Si cambian los indicadores, recarga la página y utiliza el nuevo formulario.
3. Cierra sesión. Usa admin@aura.test con la credencial local admin.xml o un navegador independiente. Abre /admin/reportes y selecciona el número recibido. Compara docente, grupo, semana y alertas. La fecha se presenta en hora de Lima.
4. En /admin consulta los seis catálogos con filtros, páginas de cinco filas y detalles desplegables. Estudiantes muestra una fila por matrícula, incluidas las inactivas. El panel cuenta estudiantes distintos con matrícula activa. Las sesiones registradas tienen al menos una marca evaluable. Para riesgo se cuenta una sola vez a cada alumno con 25 % o más en al menos un grupo durante su periodo completo. El reporte recibido conserva el intervalo semanal.

### Controles técnicos

Solo el rol Administrador puede consultar la bandeja compartida. Las consultas usan LINQ to SQL con AuraLectura y AuraBandeja. La aplicación solo tiene lectura en la bandeja bajo ese contexto. El envío usa AuraEnvio, con ejecución del procedimiento dbo.MandarReporte. La cuenta propietaria de LocalDB conserva sus privilegios originales. El POST exige token antifalsificación y una clave protegida para la cuenta, grupo y semana. SQL revalida la asignación, calcula los indicadores y guarda la captura JSON sin DNI en una transacción. El identificador de solicitud y el hash del contenido son únicos. La vista comprueba SHA-256 y los datos de cabecera al abrir el reporte. Es una comprobación de integridad, no una firma digital.

Las 36 pruebas de integración, 129 comprobaciones HTTPS y 52 comprobaciones de la copia aislada incluyen rechazo por rol, búsquedas, paginación, envío cruzado, error transaccional provocado, reintentos y conservación de la alerta recibida después de corregir la asistencia. EnsayoRegistro.ps1 ejecuta los envíos sobre la copia. No se envía correo ni se modifica la asistencia desde Administración.



## Etapa 4.2 · Panel del estudiante

Esta instalación ya tiene las vistas y las ocho cuentas de demostración. Para otra base con la etapa 4.1 ya instalada, recompila la solución en Debug y ejecuta desde AURA.NET:

```powershell
powershell.exe -NoProfile -File .\BaseDatos\AplicarReportes.ps1 -Alumno
powershell.exe -NoProfile -File .\BaseDatos\Aprovisionar.ps1 -Alumnos
```

Antes de aplicar 008_Alumno.sql se restauró el respaldo BD_AURA_20261215_011542_178.bak en una base aislada y se verificó con DBCC CHECKDB. El archivo permanece en %LOCALAPPDATA%\AURA\Respaldos. Se conservan las 22 tablas. AspNetUsers.UsuarioId y el índice único UX_Perfil permiten reutilizar Usuarios.Id y PerfilesEstudiantes.EstudianteId. No se crean perfiles ni matrículas. Las cuentas estudiantiles usan contraseñas aleatorias guardadas mediante DPAPI fuera del repositorio. El aprovisionamiento conserva la primera cuenta y habilita los perfiles de demostración al vincularlos. No reactiva perfiles previamente vinculados que se deshabiliten después.

| Correo | Titular | Grupo | Matrícula |
|---|---|---|---|
| estudiante@aura.test | Alma | I-A | Activa |
| estudiante2@aura.test | Bruno | I-A | Activa |
| estudiante3@aura.test | Celia | I-A | Inactiva |
| estudiante4@aura.test | Diego | I-A | Activa |
| estudiante5@aura.test | Elena | III-B | Activa |
| estudiante6@aura.test | Fabio | III-B | Activa |
| estudiante7@aura.test | Gloria | III-B | Activa |
| estudiante8@aura.test | Hugo | III-B | Inactiva |

Inicia con F5 y abre https://localhost:44361/. Para Alma copia la clave desde PowerShell y pégala en el formulario local. Cambia el nombre de archivo por estudiante2.xml, etc., para las demás cuentas. Limpia el portapapeles después.

```powershell
(Import-Clixml "$env:LOCALAPPDATA\AURA\Demo\estudiante.xml").GetNetworkCredential().Password | Set-Clipboard
```

Abre /alumno, Mis cursos y Calendario. Para Alma, /alumno/cursos/1/1 muestra cuatro sesiones y /alumno/asistencias/1/1 muestra sus marcas. El grupo 2 debe devolver 404. Para Elena usa /alumno/asistencias/2. Celia y Hugo pueden iniciar sesión y no ven cursos. La inactivación del perfil o de la cuenta bloquea el acceso. Solo las faltas F muestran Solicitar justificación deshabilitado. No existe alta de FUT.

AlumnoSql abre una conexión independiente sin pooling, establece AuraCuenta desde la identidad OWIN mediante ADO.NET parametrizado y fija el contexto de solo lectura. El usuario SQL AuraAlumno consulta únicamente las vistas AlumnoTitular, AlumnoCursos y AlumnoSesiones mediante AuraDataContext. Las vistas exigen rol, titular, usuario y cuenta activos y matrícula y asignación activas para los cursos. No incluyen DNI, observaciones ni registros de terceros. El historial corresponde al estado actual de matrícula. Los indicadores de riesgo reutilizan Totales por curso e intervalo para no combinar tardanzas de distintas unidades.

Resultados de esta etapa: 40 comprobaciones de integración, 175 HTTPS y 67 en la copia aislada. Esta última comprueba estados individuales en el mismo grupo y desactivación sin modificar las marcas de la base principal.


## Validación de la reorganización MVC

Los cinco proyectos recompilaron en Debug. Pasaron las 327 comprobaciones anteriores y seis adicionales, 333 en total (40 de consola, 197 HTTPS y 96 en la copia aislada). Se verificaron los cinco archivos JavaScript desde /Scripts y el destino del login tipado. MSBuild confirmó el árbol propuesto con 12 fuentes C# y 25 contenidos en Presentación. No se requirió migración.
