# SQL Server · Instalación, actualización y servicio

El único .bak de esta entrega se creó con SQL Server 2025 Express LocalDB 17.0.4025.3 x64 RTM-CU3 KB5077896. Requiere un motor que admita restaurar esa versión, nunca una versión anterior. Se probó con la misma compilación. Para servidores anteriores use la ruta de scripts y pruebe compatibilidad antes de planificar el traslado. No use LocalDB en producción.

## Base vacía

Use identidad de instalación integrada con permiso para crear la base o un catálogo vacío preaprovisionado. Los scripts exigen nombres AURA_ seguidos de al menos dos letras, números o guiones bajos. BD_AURA queda excluida. La conexión a SQL fuera de LocalDB usa cifrado y validación del certificado. Se requiere que el DNS coincida con el certificado. Ejecute desde la raíz de la entrega.

    $sql='tcp:sql.instituto.example,1433'
    $base='AURA_Instituto'
    .\04-INSTALACION\Base.ps1 -Servidor $sql -Base $base -Modo Nueva
    .\04-INSTALACION\Base.ps1 -Servidor $sql -Base $base -Modo Verificar
    .\04-INSTALACION\PrimerAdministrador.ps1 -Servidor $sql -Base $base -Correo direccion@instituto.example

El alta inicial pregunta la contraseña sin eco, utiliza el mismo BCrypt mejorado con coste 12 que Identity y se bloquea en cuanto existen cuentas. No use correo de ejemplo en producción. Compruebe el control del buzón antes del alta. No inserte directamente contraseñas ni roles por SQL. Una recuperación de administrador requiere intervención autorizada del responsable de sistemas.

Nueva usa 000_Inicial y 001, 002, 004, 006 a 013. No carga 003 ni 005. Esquema.sql es el archivo de clase con parámetros y datos de prueba. No ejecutarlo aisladamente. El instalador adapta la comprobación del catálogo en memoria. Si ya existe AURA 009 o posterior, haga copia y ensayo de recuperación y ejecute Base.ps1 con -Modo Actualizar. Reaplica 010, 011, 012 y 013 dentro de una transacción sin borrar filas. No admite otra aplicación o etapas anteriores a 009. Valide el destino con el DBA antes de ejecutar. La verificación exige tablas, vistas, procedimientos, índices y claves de referencia. Para más detalle ejecute 03-BASE-DE-DATOS/Verificar.sql en SSMS en la base elegida.

## Identidad de la aplicación

El DBA crea una identidad Windows exclusiva sin privilegios de servidor. Ejemplo SQL en master una vez que la cuenta de dominio existe

    CREATE LOGIN [INSTITUTO\svc_aura] FROM WINDOWS;

Después, con un DBA autorizado a comprobar el login por impersonación

    .\04-INSTALACION\ServicioSQL.ps1 -Servidor $sql -Base $base -Login 'INSTITUTO\svc_aura' -Conceder
    .\04-INSTALACION\ServicioSQL.ps1 -Servidor $sql -Base $base -Login 'INSTITUTO\svc_aura'

El usuario solo necesita AuraWeb. No lo agregue a sysadmin, db_owner, db_datawriter o db_datareader. 011 incluye lectura de tablas Identity y UPDATE sobre AspNetUsers para el almacén de Identity, además de IMPERSONATE de seis usuarios de alcance limitado para las consultas y procedimientos existentes. 012 agrega consultas y operaciones académicas. 013 añade la vista PanelGestion de roles y auditoría sin permisos directos para escribir en las tablas. Las copias de la demo 012 deben actualizarse antes de usar la web actual. El verificador exige 28 tablas y 10 vistas. Revise permisos heredados. La comprobación detecta permisos de riesgo concretos, no demuestra el mínimo matemático de privilegios. Someta UPDATE sobre AspNetUsers a revisión adicional antes de producción.

En AURA_SQL use Data Source=tcp:sql.instituto.example,1433;Initial Catalog=AURA_Instituto;Integrated Security=True;Encrypt=True;TrustServerCertificate=False;Persist Security Info=False. Nunca coloque credenciales en la solución. Consulte 07 para restauración. Los resultados se registran en %LOCALAPPDATA%\AURA\Instalacion\acciones.log.



