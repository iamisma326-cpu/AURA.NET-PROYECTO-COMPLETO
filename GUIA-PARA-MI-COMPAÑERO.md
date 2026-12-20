# AURA.NET · Guía para mi compañero

**Si solo quieres probar la aplicación, empieza por el apartado 2. Si el proveedor solo admite SQL y subida de archivos, sigue los apartados 4 a 7.** No necesitas Visual Studio en el servidor.

## 1. Qué recibes y cómo verificarlo

Extrae todo en una ruta corta, por ejemplo C:\Entrega. Abre PowerShell 7.4 o superior dentro de AURA.NET-PROYECTO-COMPLETO. Ejecuta antes de compilar o modificar archivos

    .\04-INSTALACION\VerificarEntrega.ps1
    .\04-INSTALACION\ValidarWeb.ps1

01 contiene los cinco proyectos en C#, Razor, MVC 5 y .NET Framework 4.8, con LINQ to SQL y ADO.NET para gestión académica, ASP.NET Identity y Web API 2. 02 contiene la web Release con DLL, vistas, recursos y Web.config. 03 contiene SQL y la única copia DEMO. 04 incluye instaladores, 05 manuales y 06 pruebas con capturas. Guarda el original intacto. Trabaja en otra copia si vas a modificar el código.

## 2. Probar en Windows sin compilar

Instala .NET Framework 4.8, PowerShell 7.4+, IIS Express con certificado de desarrollo confiable, SQL Server 2025 Express LocalDB 17.x y sqlcmd clásico. Selecciona LocalDB en el instalador de SQL Server Express. Para administrar bases instala SQL Server Management Studio (SSMS). Comprueba los comandos en una consola nueva.

    sqllocaldb versions
    sqlcmd -?
    .\06-PRUEBAS\Recorrido.ps1 -Interactivo

Elige una contraseña temporal de entre 16 y 128 caracteres. Abre https://localhost:44364/aura/cuenta/login y entra como admin@aura.test. Conserva la consola abierta. Intro detiene el sitio. Cada lanzamiento interactivo restaura otra base. Para comprobar persistencia usa el recorrido automático de 06-PRUEBAS/RESULTADOS.md o reinicia un sitio con catálogo fijo. El modo interactivo no se ensayó manualmente.

## 3. Abrir y reconstruir

Instala Visual Studio con desarrollo web ASP.NET, herramientas de compilación web, SDK y targeting pack de .NET Framework 4.8. Abre 01-CODIGO-FUENTE\AURA.NET.sln y restaura paquetes NuGet. Las referencias se declaran en los proyectos. La primera restauración necesita acceso a los paquetes o una caché adecuada. Elige AURA.Presentacion como proyecto de inicio. Para compilar desde Developer PowerShell usa una copia de trabajo

    cd .\01-CODIGO-FUENTE
    MSBuild.exe AURA.NET.sln /restore /p:Configuration=Debug
    MSBuild.exe AURA.NET.sln /restore /p:Configuration=Release
    cd ..

Para desplegar esta entrega utiliza los binarios verificados de 02. No subas la salida Debug ni los archivos de proyecto.

## 4. Instalar una sola base

**Opción A · SQL compartido, sin PowerShell en el servidor ni restauración de .bak.** Solicita un catálogo vacío exclusivo y acceso SQL desde tu PC. Autoriza temporalmente solo tu IP. En SSMS elige Motor de base de datos, servidor y puerto indicados por el proveedor, autenticación autorizada, cifrado obligatorio y certificado válido. Selecciona el catálogo correcto en el desplegable.

1. Abre 03-BASE-DE-DATOS\InstalarDemo.sql. En una copia sustituye únicamente el valor inicial de @destino por el nombre exacto del catálogo. Confirma el destino con SELECT DB_NAME(). Ejecuta el archivo completo en una consulta nueva. Incluye esquema, datos ficticios, roles SQL y actualizaciones hasta 013. No ejecutes después los archivos numerados.
2. Ejecuta Verificar.sql en ese mismo catálogo. Se esperan 28 tablas, 10 vistas, 7 procedimientos, 39 relaciones, 56 índices y 21 restricciones CHECK. Comprueba también SELECT COUNT(*) FROM dbo.AspNetUsers y SELECT COUNT(*) FROM dbo.Matriculas. Antes de crear el administrador se esperan 0 y 8 respectivamente.
3. Si falla una creación de usuario, permiso o suplantación, detente y consulta al proveedor. No elimines los controles de seguridad. El lote se probó en SQL Server LocalDB, sin certificar Azure SQL ni un hosting específico.

**Opción B · Restaurar la demo.** En SQL Server 2025 compatible sigue [las instrucciones de restauración](05-DOCUMENTACION/07-Respaldos-y-restauracion.md). Demo012.bak incluye datos ficticios de 2026 sin cuentas de acceso. Ejecuta Base.ps1 -Modo Actualizar como indica ese manual para añadir la vista de 013. Verifica el esquema. La actualización no es opcional.

**Opción C · Crear desde PowerShell.** Para una demo local independiente ejecuta

    sqllocaldb create AuraSocio
    sqllocaldb start AuraSocio
    $sql='(localdb)\AuraSocio'
    .\04-INSTALACION\Demo.ps1 -Servidor $sql -Base AURA_Demo_Socio
    .\04-INSTALACION\Base.ps1 -Servidor $sql -Base AURA_Demo_Socio -Modo Verificar

Para uso institucional crea una base nueva sin ejemplos mediante Base.ps1 -Modo Nueva siguiendo [el manual SQL](05-DOCUMENTACION/02-SQL.md). No conviertas esta demo en una base real. Los scripts PowerShell tradicionales usan autenticación integrada y nombres AURA_.

## 5. Administrador y cuenta de servicio

Para la opción C ejecuta desde la raíz

    .\04-INSTALACION\PrimerAdministrador.ps1 -Servidor $sql -Base AURA_Demo_Socio -Correo admin@aura.test

Para la opción A con autenticación SQL abre pwsh en tu PC. Cambia el host, puerto y catálogo de ejemplo por los del proveedor. Usa el correo autorizado del administrador.

    .\04-INSTALACION\AdministradorRemoto.ps1 -Servidor 'tcp:sql.example.org,1433' -Base 'AURA_DemoCompartida' -Correo 'admin@aura.test'

El primer aviso pide la nueva contraseña de AURA. El segundo pide credenciales SQL de instalación. El instalador solo admite una base sin cuentas y genera el hash localmente. El acceso remoto requiere TLS válido y conectividad desde tu equipo. Este adaptador remoto se revisó sin servidor externo. Si el proveedor bloquea clientes externos y tampoco ofrece una consola autorizada para esta operación, no continúes con ese plan.

La web debe usar otra identidad, sin permisos administrativos. Solicita al DBA un usuario exclusivo vinculado a un login limitado. Si el usuario ya existe, el DBA puede ejecutar en el catálogo, sustituyendo el nombre de ejemplo

    ALTER ROLE [AuraWeb] ADD MEMBER [usuario_web];

Conéctate como ese usuario y comprueba

    SELECT DB_NAME(), USER_NAME(), IS_MEMBER('AuraWeb'), IS_MEMBER('db_owner'), IS_SRVROLEMEMBER('sysadmin');

Se espera la base elegida, un usuario distinto de dbo y valores 1, 0, 0 en SQL Server. Revisa permisos heredados. En Windows administrado usa ServicioSQL.ps1 según el manual SQL. Cierra el acceso temporal del instalador una vez verificado el servicio.

## 6. Elegir hosting y publicar

Antes de subir archivos confirma que el plan gratuito permite IIS Windows, CLR v4 integrado, ASP.NET MVC 5 sobre Framework 4.8, DLL propias, Razor, cookies seguras, HTTPS, variables de proceso privadas y SQL Server persistente con los permisos anteriores. Comprueba cuotas, caducidad, suspensiones, respaldos, límites de adjuntos y salida hacia SQL. Un plan que solo admita sitios estáticos o ASP.NET Core no ejecuta esta entrega. Ningún proveedor gratuito fue validado.

1. Crea el sitio o aplicación IIS en el panel con el dominio temporal autorizado. Activa el certificado administrado para ese dominio. Para dominio propio configura los registros DNS indicados por el proveedor, valida la propiedad, espera la emisión y habilita redirección a HTTPS. Verifica primero que el navegador confíe en el certificado.
2. Configura el secreto de proceso AURA_SQL con el usuario web restringido. Ejemplo de estructura con marcadores que debes sustituir en el panel privado

       Server=tcp:sql.example.org,1433;Initial Catalog=AURA_DemoCompartida;User ID=<usuario_web>;Password=<secreto>;Encrypt=True;TrustServerCertificate=False;Persist Security Info=False;

   Si usas identidad Windows autorizada sustituye User ID y Password por Integrated Security=True. El proceso debe recibir AURA_SQL como variable de entorno exacta. Añadir una entrada de connectionStrings con otro nombre no basta. Para la demo deja AURA_DATOS_REALES sin definir. Conserva Web.config con AuraProduccion=1, debug=false, errores seguros y cookies HTTPS. Nunca escribas secretos en el ZIP, repositorio ni directorio público.
3. Detén el sitio durante la carga. Con el administrador de archivos privado o FTPS sube exclusivamente el contenido de 02-APLICACION-WEB, manteniendo bin, Content, Scripts, Views, Global.asax y Web.config al nivel de la raíz de la aplicación. Si el panel admite ZIP, comprime únicamente el interior de 02 y extráelo allí. Nunca subas el paquete completo. Reinicia el proceso para que lea la variable.
4. Con IIS propio sigue [Windows e IIS](05-DOCUMENTACION/01-Windows-IIS.md). El panel de hosting sustituye las operaciones de administración del servidor cuando el proveedor no permite PowerShell. Conserva copias de la base y de la versión anterior fuera de la web.

## 7. Prueba de aceptación

- Abre /cuenta/login por HTTPS. Si el sitio está bajo /aura añade ese prefijo a cada ruta. Usa tres perfiles de navegador independientes.
- Como administrador registra un docente y un estudiante con correos ficticios diferentes. Entrega cada código una sola vez en privado. Cada persona entra por Primer acceso, fija su contraseña y vuelve al login. No compartas códigos en capturas.
- Usa un programa existente. Crea periodo con inicio al comienzo de la semana actual y una unidad. Asigna el docente, crea el grupo, matricula al alumno y registra tres horarios y sesiones válidas. Respeta 15 semanas y hasta tres fechas semanales.
- Como docente abre el curso y guarda P, F y T para el mismo estudiante. Completa la observación de tardanza. Revisa 33,33 % de inasistencia. En Consultar unidades verifica en Red que GET /api/mis-unidades responde JSON con sus unidades. Sin sesión espera 401 y con otro perfil 403.
- Como estudiante revisa las marcas y presenta una FUT para la falta con una imagen PNG ficticia. Comprueba el seguimiento. Como administrador revisa el adjunto y aprueba la solicitud. Como docente revisa la alerta y aplica FJ.
- Confirma 0 % de inasistencia en ese ejemplo, descarga Excel y revisa PORTADA y ASISTENCIA con P, FJ y T. Envía el reporte a Administración y ábrelo desde la bandeja. Comprueba el historial y la auditoría.
- Cierra sesiones, reinicia el sitio sin restaurar la base y entra otra vez. Verifica el mismo reporte, las marcas y la FUT. No habilites acceso público si se pierden datos o se puede entrar con perfiles ajenos.

## 8. Si algo falla

| Síntoma | Qué comprobar |
|---|---|
| Error 500 al iniciar | Variable AURA_SQL, prefijo tcp, certificado SQL, permisos AuraWeb, esquema 013 y logs privados del proveedor. |
| 404 o 500.19 | Raíz de aplicación, Web.config, CLR v4 integrado, componentes ASP.NET y secciones IIS bloqueadas. |
| Login en bucle o antifalsificación | HTTPS válido, cookies, dominio, ruta virtual y claves estables entre procesos. Reabre el formulario tras iniciar sesión. |
| Error al restaurar | Versión del motor y permisos sobre el archivo. Usa InstalarDemo.sql en otra base vacía si no se permite restaurar. |
| Catálogo con prefijo impuesto | Ajusta @destino y el catálogo de AURA_SQL. Si el instalador rechaza el nombre, consulta al DBA antes de continuar. |
| No aparece el curso | Verifica perfil activo, matrícula, docente, grupo, periodo y fechas de sesión. |
| No llegan cambios | Comprueba el catálogo efectivo y que se haya reiniciado el sitio correcto. Una nueva demo interactiva empieza desde cero. |

No adjuntes contraseñas, cadenas de conexión, códigos de acceso ni registros personales al pedir soporte.
