# AURA.NET · Etapa 8 · Validación local

**No autorizar todavía el paso a producción.** El artefacto se preparó para una aplicación IIS Windows. No se instaló en un servidor público, no se contrataron servicios y no hay URL pública verificada. Esta guía sustituye las instrucciones de publicación anteriores.

## Instalación prevista

1. Reserve un Windows Server compatible con .NET Framework 4.8, IIS con ASP.NET 4.x, extensibilidad .NET, ISAPI, contenido estático y autenticación anónima para OWIN. Use un pool propio con CLR v4.0, modo integrado e identidad de servicio sin privilegios administrativos. Otra opción es [Azure App Service Windows con .NET Framework 4.8](https://learn.microsoft.com/en-us/azure/app-service/quickstart-dotnetcore). No se preparó una ejecución en Vercel. Consulte las [opciones del pool de IIS](https://learn.microsoft.com/en-us/iis/configuration/system.applicationhost/applicationpools/add/).
2. Reserve un dominio o subdominio institucional, por ejemplo asistencia.example.edu. Publique el registro DNS hacia el servidor o balanceador autorizado y obtenga un certificado válido para ese nombre. Exponga HTTPS en 443. Redirija HTTP antes de que llegue a MVC o bloquéelo. Use HSTS tras verificar los certificados. No exponga el puerto SQL en Internet.
3. Utilice SQL Server persistente en red privada, con nombre DNS y certificado confiable. Para restauraciones físicas use una versión igual o posterior a la del respaldo. Los ensayos usaron LocalDB 17.x. La organización debe entregar un esquema de partida aprobado hasta 009 con vistas, procedimientos, usuarios sin login y roles. No restaure las copias de clase ni ejecute los scripts de demo en producción. Una instalación institucional desde cero con aprovisionamiento inicial sigue pendiente de validación.
4. Antes de migrar, cierre las escrituras. Haga una copia completa con COPY_ONLY y CHECKSUM. Ejecute RESTORE VERIFYONLY, RESTORE FILELISTONLY y una restauración en un catálogo nuevo con MOVE para cada archivo. Ejecute DBCC CHECKDB, revise claves externas y pruebe los tres roles. Conserve la versión anterior del sitio y el respaldo cifrado fuera del host. Ensaye la recuperación periódica y acuerde retención y pérdida máxima de datos. Si falla el cambio, bloquee nuevas escrituras, concilie las posteriores al respaldo, restaure en otro catálogo y vuelva al binario y conexión anteriores.
5. Con la cuenta de migración y con el destino comprobado, ejecute en orden los scripts pendientes en el catálogo de preproducción. El siguiente ejemplo usa PowerShell y autenticación integrada. Reemplace los nombres de ejemplo.

       $servidor='tcp:sql.example.edu,1433'
       $base='AURA_Preproduccion'
       foreach($f in '010_Gestion.sql','011_Permisos.sql','012_Academia.sql'){
         sqlcmd -S $servidor -d $base -E -N -b -I -i ".\BaseDatos\$f"
         if($LASTEXITCODE){throw $f}
       }

6. El DBA debe crear un inicio de sesión exclusivo sin roles administrativos y un usuario en el catálogo. Para una identidad Windows de dominio ya autorizada, use en el servidor y la base adecuados

       CREATE LOGIN [DOMINIO\svc_aura] FROM WINDOWS;
       GO
       USE [AURA_Preproduccion];
       GO
       CREATE USER [DOMINIO\svc_aura] FOR LOGIN [DOMINIO\svc_aura];
       ALTER ROLE AuraWeb ADD MEMBER [DOMINIO\svc_aura];

   Asegure que el proceso IIS se ejecuta con esa identidad. Nunca use la cuenta de migración en la aplicación. Revise los permisos efectivos incluidos los heredados. 010 instala auditoría y gestión previa. 011 concede lectura de Identity, UPDATE en AspNetUsers e impersonación de los seis usuarios funcionales. 012 agrega vistas y operaciones de academia y códigos de recuperación. Son permisos funcionales probados localmente, no una certificación de mínimo absoluto. En particular queda por restringir el UPDATE general de Identity y evaluar la separación de sus operaciones.
7. Configure **AURA_SQL** como variable privada del proceso en IIS o referencia de secreto en App Service. Para Windows integrado la forma es Data Source=tcp:sql.example.edu,1433, con Initial Catalog del entorno, Integrated Security=True, Encrypt=True, TrustServerCertificate=False y Persist Security Info=False. Separe las propiedades con punto y coma. No incluya claves en Git, ZIP, capturas, comandos compartidos o registros. El arranque de producción exige TCP y cifrado con validación de certificado, rechaza adjuntos de base, dbo, db_owner, sysadmin, CONTROL de base, alta directa de roles y borrado directo de asistencias. Requiere AuraWeb y ejecución de Administrar. Se debe comprobar ese arranque con el servidor TLS real.
8. Verifique el SHA-256 del ZIP y extráigalo a una carpeta nueva, por ejemplo C:\Sitios\AURA\version8. La raíz debe contener Web.config y bin. Conceda lectura y ejecución al pool, sin escritura en la raíz. Cree un sitio IIS en la raíz o convierta la carpeta virtual /aura en aplicación con el pool dedicado. Un simple directorio virtual no ejecuta una aplicación MVC independiente. Configure enlace HTTPS, nombre de host y certificado. Recicle el pool. En granja, coordine las claves de protección de cookies de forma segura.
9. Ejecute la prueba externa únicamente con autorización. Desde la solución use `pwsh -File .\AURA.Pruebas\Publicacion.ps1 -Url https://asistencia.example.edu/aura/` o la URL raíz correspondiente. Exija login con antifalsificación y API anónima 401 JSON. Repita el recorrido completo con perfiles de prueba sin datos institucionales, compruebe Excel y auditoría, certificado, cookies y navegación desde otra red. Habilite registro de errores sin contraseñas, códigos, cookies, motivos ni adjuntos. Configure supervisión, límites de intentos, alertas y un mecanismo privado de entrega de códigos. No abra acceso al alumnado hasta la aprobación institucional.

## Reproducción local

Desde Developer PowerShell de VS 2026 en AURA.NET, con PowerShell 7.4+, SQLCMD, LocalDB, IIS Express, Node, Playwright y Edge. Se requieren los perfiles ficticios protegidos del usuario Windows y el certificado local confiable. Node solo ejecuta pruebas. Los perfiles de clase y las bases QA no forman parte del ZIP.

    msbuild AURA.NET.sln /restore /p:Configuration=Debug
    pwsh -File .\AURA.Pruebas\EnsayoRegistro.ps1 -Completo
    pwsh -File .\AURA.Pruebas\IniciarAcademia.ps1 -Comprobar
    msbuild AURA.NET.sln /p:Configuration=Release /p:DeployOnBuild=true /p:PublishProfile=Windows /p:PublishUrl="$PWD\Publicacion8"
    pwsh -File .\AURA.Pruebas\Empaquetar.ps1
    pwsh -File .\AURA.Pruebas\Preproduccion.ps1 -Playwright "RUTA_ABSOLUTA_AL_MODULO_PLAYWRIGHT"

Use una carpeta Publicacion8 nueva al regenerar. La publicación FileSystem solo escribe en disco local. No use el paquete Publicacion de la etapa anterior. El lanzador manual sin -Comprobar usa https://localhost:44363/academia y solo permite AURA_AdminQA, integrada, sin archivo adjunto, en MSSQLLocalDB. La regresión usa copias AuraEnsayo en el puerto 44361. Preproduccion.ps1 crea una instancia separada AuraValidacion8, una base de nombre aleatorio por intento y un inicio de sesión SQL temporal. Se retiran las credenciales al salir. Los respaldos y catálogos QA quedan locales y deben gestionarse como copias privadas. No los suba al alojamiento.

## Seguridad, privacidad y trazabilidad

La identidad integrada original de LocalDB era dbo, sysadmin y db_owner. El ensayo de navegador usa una conexión inicial propia de AuraWeb con ambas pertenencias administrativas en cero. Se usa una copia local de los binarios Release bajo /aura con conexión de ensayo y AuraProduccion deshabilitada únicamente allí. No acredita el arranque de producción TLS. La configuración del ZIP mantiene AuraProduccion=1, debug=false, customErrors=On y no incluye LocalDB ni credenciales.

Se mantiene Identity con OWIN, cookie Secure, HttpOnly y SameSite Lax, validación del sello y cuenta activa, antifalsificación y autorización. El código de recuperación es de un uso, expira a los 20 minutos y se invalida al rotar el sello. Los adjuntos PNG de FUT se conservan en SQL y se descargan con autorización por recurso. Deben acordarse conservación, protección de respaldos y revisión de archivos.

El caso del estudiante 7 buscaba también DNI en el valor aleatorio del token. En el ensayo se generaron 2.000 tokens antifalsificación reales en la copia de verificación, con 8 coincidencias insensibles a mayúsculas. Al excluir solo el valor del token, el titular fue Gloria aun pasando identificadores ajenos, sin los otros nombres ni DNI. Se reprodujo el mecanismo de falso positivo. Sin el HTML del incidente original no se puede afirmar que esa fuera su causa exacta. La instrumentación no se incluye en el paquete.


## Resultado y evidencia · 17 de diciembre de 2026

**Aprobado para continuar en preproducción local. No aprobado para producción pública.** ZIP AURA-Windows-Release.zip, 66 entradas comparadas una por una contra el artefacto Release, sin símbolos PDB. SHA-256 `DA842BB95D93B304C075BA2B730B3FAD8271EFC288F268CE1B094DE851D1FD7A`. Use el ZIP, no las copias de IIS Express ni el repositorio.

| Área | Resultado comprobado |
|---|---|
| Regresión inicial y final | Ambas con 362 aprobadas. Última ejecución con 40 de consola, 226 HTTPS y 96 de registro. Salida 0. Registros etapa8.log y etapa8-verificada.log en la carpeta superior. |
| Administración | Dos altas mediante formularios y canje de los códigos. Periodo, unidad, asignación, grupo, matrícula, tres horarios y tres sesiones de la primera semana. Parte de las altas se realizó mediante Fetch desde Edge contra los mismos POST MVC con antifalsificación y revisión. El grupo usa un programa ficticio existente. |
| Docente | API y consumo Fetch desde Dashboard, P/F/T en tres sesiones de la misma fecha con horarios diferentes. Se verificó el guardado y la lectura posterior. |
| Estudiante y FUT | Historial propio, solicitud sin adjunto en este caso, aprobación administrativa y aplicación por docente. El porcentaje de inasistencia pasó del 33,33 % al 0 %. Las pruebas de adjuntos y privacidad se ejecutaron en la regresión separada. |
| Reportes | Descarga XLSX con PORTADA y ASISTENCIA y marcas P, FJ, T en la matriz. Envío y recepción en bandeja. El JSON SQL del reporte de semana 1 tiene FJ igual a 1. |
| SQL | Grupo 881201. Marcas A, FJ y T. Cuatro eventos de asistencia, incluidas las tres altas y el cambio F a FJ. FUT Aplicada, 15 eventos de gestión, un reporte, ningún código pendiente. CHECKDB sin errores y ninguna clave foránea desactivada o no confiable. |
| Compatibilidad de rutas | Regresión bajo raíz y recorrido en aplicación IIS Express /aura, puerto 44364. Se corrigieron enlaces Razor, formularios, redirecciones y Fetch. No se probó un sitio IIS de Windows Server. |
| Navegador | Microsoft Edge 159.0.4402.55 sin interfaz gráfica. Nueve vistas por cuatro anchos CSS (320, 375, 768 y 1366). Ingreso, administración, gestión, docente, resultado de API, estudiante, asistencias, FUT y reportes. Se generaron 36 capturas. Sin desbordamiento global superior a 1 px, imágenes rotas, enlaces de la muestra fuera de la aplicación ni controles visibles sin nombre según la comprobación DOM. Se probó la validación de correo obligatorio. El menú móvil y las tablas admiten desplazamiento interno. No equivale a certificación WCAG ni a pruebas con lector de pantalla o dispositivos físicos. |

La galería AURA-Validacion-Edge.html y el resumen AURA-visual.json están en la carpeta superior. Los archivos del último ensayo se encuentran en %LOCALAPPDATA%\AURA\Validacion8\QA_fd45caa529b5427384fd01daee85a994. La evidencia no se distribuye con el sitio.

**Fallos intermedios y alcance de la repetición.** Hubo esperas agotadas, una revisión obsoleta tras el canje de credenciales y un selector de API en la pantalla equivocada. Se corrigieron en el ensayo. La regresión detectó el enlace FUT y problemas de caracteres. Las vistas usan ahora UTF-8 explícito y las rutas dinámicas se resuelven en la aplicación. La regresión final pasó. El último recorrido Edge llegó a la bandeja sin errores JavaScript. Después, el comando general terminó con error al leer InnerText del documento XML de Excel. Se corrigió el verificador en ValidarExcel8.ps1 y pasó por separado sobre el archivo exacto descargado. No se repitió todo el comando tras ese último cambio. Para comprobar el mismo libro ejecute

    pwsh -File .\AURA.Pruebas\ValidarExcel8.ps1 -Archivo "$env:LOCALAPPDATA\AURA\Validacion8\QA_fd45caa529b5427384fd01daee85a994\reporte.xlsx"

**Pendiente de infraestructura o autorización.** IIS completo o App Service Windows, dominio, certificados y SQL persistente con TLS real, arranque del ZIP sin sustitución de conexión, pruebas desde Internet y recuperación en el servidor destino. No hubo publicación. No se probó rendimiento bajo carga ni accesibilidad exhaustiva. Los avisos de demostración de las vistas de docente, alumno y reportes deben revisarse al habilitar datos institucionales, después de excluir fixtures, cuentas de prueba y bases QA. No reutilizar el catálogo restaurado para producción.

## Inventario de cambios

- AURA.Presentacion. Startup.cs, Web.config, redirecciones de Controllers, rutas y codificación de Views, Scripts/mis-unidades.js.
- AURA.Pruebas. IniciarAcademia.ps1, Publicacion.ps1, Preproduccion.ps1, Preproduccion.cjs, ValidarExcel8.ps1 y Empaquetar.ps1.
- .gitignore, PREPRODUCCION.md, salida Publicacion8 y ZIP. No se cambió el esquema original de BD_AURA ni se reemplazaron MVC 5, ADO.NET o LINQ to SQL. Las migraciones 010 a 012 se ejecutaron sobre restauraciones, sin una migración nueva.

