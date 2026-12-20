# Administración académica de AURA.NET

## Cómo abrir la copia de pruebas

En Developer PowerShell de Visual Studio 2026, desde la carpeta AURA.NET, con IIS Express y PowerShell 7.4 o superior, ejecute

    msbuild AURA.NET.sln /restore /p:Configuration=Debug
    pwsh -NoProfile -File .\AURA.Pruebas\IniciarAcademia.ps1

Abra https://localhost:44363/academia en una ventana privada. Ingrese con la cuenta administrativa de prueba ya aprovisionada. Verifique el aviso PRUEBAS · AURA_AdminQA. Si no aparece, cierre el sitio. No introduzca datos reales. El lanzador crea una copia web local, requiere la base restaurada de esta entrega y mantiene el proceso hasta pulsar Ctrl+C. Los cambios realizados manualmente quedan en esa copia SQL. No use F5 para probar altas sobre BD_AURA. El Web.config original continúa apuntando a la base original, donde no se instaló 012.

## Manual de operación

Desde Administración abra **Gestión académica y cuentas**. Cada módulo permite buscar por código o texto y navegar por páginas de 30 registros. Los códigos son números positivos elegidos por el administrador. Al editar, vuelva a introducir los datos completos indicados. Para activar y desactivar indique solo el código o ambos códigos de la relación. Seleccione la operación, marque la confirmación y guarde. Si otro administrador guardó primero, revise la lista actualizada antes de reintentar.

1. **Programas y unidades.** Use los catálogos existentes del panel principal. Anote los códigos.
2. **Docentes y estudiantes.** Registre nombre, apellidos para estudiantes y correo verificado. El código del estudiante comparte el espacio de códigos de Usuarios. Si ya está ocupado elija otro. El código docente corresponde al perfil docente. Para un perfil que indique Sin cuenta, elija Crear cuenta para perfil existente e indique el código y correo. La edición de perfil permite cambiar nombres. Activar y desactivar afecta al acceso Identity.
3. **Primer acceso y recuperación.** Verifique la identidad del titular antes de generar y entregar el código por un canal privado. Nunca envíe una contraseña. El titular abre Primer acceso o recuperación en la pantalla de ingreso y elige una contraseña de 12 a 128 caracteres. El código caduca a los 20 minutos, se invalida con el siguiente y solo se canjea una vez. Para recuperarlo, el administrador usa Recuperar acceso. La contraseña anterior se sustituye al canjear el código. Desactivar una cuenta invalida el código y la sesión. El rol se determina por el perfil. No hay promoción a administrador, cambio libre de rol ni recuperación de administradores por esta vía.
4. **Periodos y horarios.** Defina el inicio del periodo y franjas con hora inicial anterior a la final. No cambie un horario ya usado. Cree otro. Los periodos con días registrados conservan su inicio por integridad referencial.
5. **Asignaciones.** Vincule el código de docente con el de unidad. La clave es el par. Si el par ya existe y está inactivo, use Activar. Revise el impacto antes de desactivar, pues condiciona el acceso a los cursos.
6. **Grupos.** Registre código, nombre de sección, programa, periodo, docente y unidad con asignación activa. Se conserva la restricción original de un grupo por docente, unidad y periodo. Con matrícula o calendario solo se permite renombrarlo.
7. **Matrículas.** Use el par grupo y estudiante. Para cambiar de sección desactive el vínculo anterior y registre o reactive el nuevo. El sistema rechaza una segunda matrícula activa de la misma unidad y periodo o un cruce de horas.
8. **Sesiones.** Indique código, tema, grupo, fecha y horario. La semana se calcula desde la fecha de inicio, días 0 a 104. Máximo tres fechas por grupo y semana. Se admite otro horario no superpuesto para una fecha existente. Solo se edita el tema de una sesión programada sin asistencias. Desactivarla la deja cerrada, conserva la fecha y no libera el cupo ni la clave día y horario. Una sesión histórica no se reabre desde esta interfaz. Los grupos con días o matrículas activas, periodos con grupos y horarios usados no se desactivan.

## Implementación y alcance

La consulta se realiza con AuraDataContext y LINQ to SQL sobre ListadoAcademico y RevisionAcademica. Las escrituras ADO.NET parametrizadas usan Administrar y Canjear. El control de concurrencia compara la revisión global de AuditoriaGestion dentro de la transacción. Un cambio independiente puede exigir refrescar el formulario. Los módulos previos de 010 conservan su flujo original. PausaAcademica registra bajas lógicas. AccesoTemporal guarda huella SHA-256 de un secreto aleatorio de 256 bits, vencimiento y sello. La contraseña utiliza el mismo hash de Identity que el login. La auditoría consigna actor, fecha, módulo, recurso y operación. Para perfiles no guarda copia de nombres ni contraseñas.

Se conservan las cinco capas y la solución, sin cambios en el motor de asistencia, FUT, Excel o Web API. Se incorporaron estos archivos

- AURA.Datos/AcademiaSql.cs
- AURA.Presentacion/Controllers/AcademiaController.cs, Models/Academia.cs, Views/Academia/Index.cshtml y Acceso.cshtml
- BaseDatos/012_Academia.sql
- AURA.Pruebas/Academia.ps1, AcademiaSql.ps1, PermisosAcademia.sql e IniciarAcademia.ps1
- ADMINISTRACION.md

Se modificaron AURA.Presentacion/AURA.Presentacion.csproj, App_Start/RouteConfig.cs, Controllers/CuentaController.cs, Views/Admin/Index.cshtml, Views/Cuenta/Login.cshtml, Content/admin.css, AURA.Pruebas/EnsayoRegistro.ps1, IIS.ps1, Alumno.ps1 y ENTREGA.md.

## Recuperación y pruebas

Respaldo en %LOCALAPPDATA%\AURA\Gestion_111b7db7c76942b0928ad2394962ff33. El archivo codigo.zip excluye bin, obj, .vs y Publicacion. SHA-256 C5380C4BFF0A17BC4A78C0900120895BA683BC2CA0BC3B63791EA7BE14A18DDA. La copia a.bak usa COPY_ONLY y CHECKSUM. SHA-256 68458EC10357284322FF4A929E1B96B8176C6272FEFEF8F9E5A5AD7747BA8076. Se restauró en AURA_AdminQA con archivos nuevos y se ejecutó CHECKDB. Para recuperar, extraiga el ZIP en otra carpeta y restaure el BAK con otro nombre y MOVE a rutas libres. Compruebe CHECKDB y Demo/Huella.sql antes de usar la restauración. No sobrescriba BD_AURA.

Sobre la copia restaurada se aplicaron 010_Gestion, 011_Permisos y 012_Academia en ese orden. El ensayo completo crea su propia copia efímera. Para repetir las pruebas antes de introducir nuevos datos en QA

    msbuild AURA.NET.sln /p:Configuration=Release
    msbuild AURA.NET.sln /p:Configuration=Debug
    pwsh -NoProfile -File .\AURA.Pruebas\EnsayoRegistro.ps1 -Completo
    pwsh -NoProfile -File .\AURA.Pruebas\AcademiaSql.ps1
    sqlcmd -S "(localdb)\MSSQLLocalDB" -E -d AURA_AdminQA -b -I -i AURA.Pruebas\PermisosAcademia.sql
    pwsh -NoProfile -File .\AURA.Pruebas\IniciarAcademia.ps1 -Comprobar

Los casos SQL utilizan identificadores reservados para fixtures y revierten sus transacciones. Las pruebas web requieren credenciales de ensayo protegidas por Windows, el certificado local, Node y el puerto 44361 libre. El lanzador QA usa 44363. No comparta los registros de ensayo.

## Antes de publicar

No se publicó ni se regeneró la carpeta Publicacion anterior. No use aquel paquete para esta versión. Siguen pendientes la aprobación de los canales de recuperación y dominio de correo institucional, limitar intentos en el perímetro, revisar el permiso UPDATE de Identity heredado de 011, validar todos los roles con la cuenta SQL restringida en preproducción y revisar la interfaz en dispositivos reales. Configure SQL Server persistente y cifrado, secretos fuera del repositorio y alojamiento Windows HTTPS. Ensaye una base limpia sin fixtures, recuperación de respaldos y un nuevo paquete Release antes de solicitar la autorización de publicación.

## Evidencia final

El archivo academia-validado.log de la carpeta superior registra 362 resultados OK con salida 0. Pasaron 40 comprobaciones de consola, 226 HTTPS y 96 de registro. Se mantienen los 337 casos de referencia y se agregaron 25 comprobaciones HTTPS. Los nueve escenarios de rechazo SQL, permisos, huellas, integridad, acceso QA y compilaciones se verificaron aparte. No se incluyen en el total.

En ensayos intermedios se corrigió el manejo de CSRF (antes devolvía 500) y se añadió una marca transaccional para probar historial sobre una copia sin asistencias. Una ejecución falló en titular exclusivo del estudiante 7. Para evitar coincidencias accidentales con el texto DNI se excluyó únicamente el valor aleatorio antifalsificación de esa comparación. No se confirmó el motivo original. La repetición integral pasó.
