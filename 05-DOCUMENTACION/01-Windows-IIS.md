# Instalación en Windows Server e IIS

## Preparación

Extraiga el paquete privado fuera de wwwroot. Verifique el ZIP con Get-FileHash y luego ejecute VerificarEntrega.ps1. El manifiesto comprueba integridad, no firma de autor. Use Windows Server con IIS 10, ASP.NET 4.x y .NET Framework 4.8 compatible, extensibilidad .NET 4.x, ISAPI Extensions y Filters, contenido estático y herramientas de administración. Active autenticación anónima de IIS para que OWIN maneje el ingreso. No active autenticación de Windows en el sitio. El servidor web no requiere Visual Studio ni Node.

Use PowerShell 7.4+, con permisos de administración solo para las tareas que lo requieran. Los scripts no instalan componentes del sistema ni compran recursos. Los ejemplos se ejecutan desde la raíz extraída. Sustituya los nombres por valores propios.

    $sql='tcp:sql.instituto.example,1433'
    $base='AURA_Instituto'
    .\04-INSTALACION\Requisitos.ps1 -Servidor $sql

Instale el catálogo según 02-SQL. El identificador de SQL del proceso debe corresponder al usuario mapeado a AuraWeb. Prepare una versión nueva, sin sobrescribir la anterior. PrepararWeb comprueba el manifiesto y solo copia la web.

    .\04-INSTALACION\PrepararWeb.ps1 -Destino C:\Sitios\AURA-v1 -SqlFqdn sql.instituto.example -Base $base
    $op=@{Descriptor='C:\Sitios\AURA-v1.aura.json';Dominio='asistencia.instituto.example';Huella='REEMPLAZAR_POR_HUELLA_DEL_CERTIFICADO'}
    .\04-INSTALACION\SitioIIS.ps1 @op -WhatIf

El descriptor externo emplea autenticación integrada sin contraseña. Proteja la carpeta del descriptor. Instale antes el certificado en Equipo local / Personal, con clave privada y el DNS exacto. El script no admite comodines. Confirme que el enlace 443 con SNI está disponible. Después de autorización ejecute

    .\04-INSTALACION\SitioIIS.ps1 @op -Autorizar

El sitio AURA-Net se crea sin inicio automático. El pool usa CLR v4 integrado y carga el perfil. Para SQL remoto utilice una identidad de dominio dedicada, preferiblemente administrada. Configure en IIS esa identidad y lectura y ejecución sobre la carpeta web. La identidad virtual predeterminada no representa por sí sola una cuenta dedicada en SQL remoto. El instalador no provisiona la identidad Windows, las ACL, el DNS ni el firewall. Compruebe el certificado, el almacén de claves y la variable de proceso AURA_SQL. Inicie el sitio en una red de ensayo y active el inicio automático cuando lo apruebe el responsable.

    .\04-INSTALACION\ComprobarSitio.ps1 -Url https://asistencia.instituto.example/

Para una ruta /aura, cree manualmente una aplicación IIS bajo un sitio HTTPS existente con pool exclusivo y el mismo contenido. Use la URL con /aura/ en las pruebas. Se ensayó una aplicación virtual local, no una simple carpeta IIS. Solo abra HTTPS. Configure HSTS tras comprobar el dominio y el certificado. Desde otro equipo verifique login, API, roles, reportes y cierre de sesión.

Para actualizar, respalde base y configuración IIS, detenga escrituras, prepare otra carpeta y descriptor y use -Actualizar -Autorizar. El script solo admite el sitio dedicado con la misma vinculación. Recicle el pool. Para habilitar la presentación institucional, use -Institucional únicamente después de verificar que no hay datos de prueba. Omítalo en ensayos. Se rechazan cuentas @aura.test en modo institucional.

## Claves y registro

OWIN y antifalsificación dependen de la protección de System.Web. No se distribuye una machineKey. En una sola instancia mantenga la identidad del pool y su perfil estable. Para varias instancias, configure las mismas claves de validación y descifrado de alta entropía mediante un almacén de secretos y configuración protegida fuera del ZIP. Mantenga el mismo nombre, ruta de aplicación y configuración de cookies. No copie claves de ejemplo. Aísle entornos y planifique rotaciones que invalidarán sesiones. Compruebe con una sesión de ensayo el reciclado y los cambios de nodo enviando un formulario con token obtenido antes. Repita después de la restauración del servidor. NO VERIFICADO en este equipo.

Habilite registros de IIS y configure un receptor protegido para System.Diagnostics.Trace. Los errores generales registran identificador y tipo. Evite guardar cuerpos, cookies, contraseñas, códigos o documentos. Consulte [MachineKeySection de Microsoft](https://learn.microsoft.com/dotnet/api/System.Web.Configuration.MachineKeySection).



## Comprobación de la entrega 013

En el servidor ejecute .\04-INSTALACION\VerificarServidor.ps1 -Url https://aura.instituto.example/ -RutaWeb C:\Sitios\AURA con la URL y carpeta reales. Compruebe después el ingreso de cada rol y repita tras reciclar el pool. No se ha probado IIS completo en el equipo de preparación.
