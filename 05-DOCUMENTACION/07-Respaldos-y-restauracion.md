# Respaldo, recuperación y demostración

Demo012.bak se creó desde cero con los ejemplos académicos 003 y 005 y sin cuentas Identity. Es independiente. Use solo la demo para ensayos sin datos de origen. Ningún .bak va al directorio web.

El motor SQL, no solo el usuario que ejecuta PowerShell, debe poder leer el .bak y escribir en el directorio destino. Use rutas locales al servidor SQL y una carpeta de datos existente. Los ejemplos suponen un SQL Server de laboratorio compatible, instalado en el mismo equipo. Nunca restaure sobre un catálogo en uso.

    $sql='(localdb)\AuraValidacion8'
    $dir='C:\AURA-Lab\Datos'
    New-Item -ItemType Directory -Path $dir -Force
    $bak=(Resolve-Path .\03-BASE-DE-DATOS\Demo012.bak).Path
    .\04-INSTALACION\Restaurar.ps1 -Servidor $sql -Base AURA_Demo_Ensayo -Bak $bak -Directorio $dir -Datos AURA_Demo_d654e249 -Log AURA_Demo_d654e249_log
    .\04-INSTALACION\Base.ps1 -Servidor $sql -Base AURA_Demo_Ensayo -Modo Actualizar

La instancia de ejemplo se crea con sqllocaldb create AuraValidacion8 si aún no existe. También puede crear una demo desde SQL mediante Demo.ps1 -Servidor $sql -Base AURA_Demo_Otra y ejecutar PrimerAdministrador. Tras restaurar la demo ejecute Base.ps1 -Modo Actualizar. El script admite un archivo de datos y uno de log. Para otro diseño consulte RESTORE FILELISTONLY y prepare un MOVE por archivo con el DBA.

## Operación periódica

Antes de actualizar, suspenda escrituras. Mantenga los respaldos cifrados y con acceso restringido, fuera del servidor y del sitio web. Acuerde periodicidad, retención y pérdida máxima tolerable. Para una copia extraordinaria en SSMS, cambie los ejemplos por el catálogo aprobado y un nombre de archivo nuevo

    BACKUP DATABASE [AURA_Instituto] TO DISK=N'D:\Respaldo\aura_version01.bak' WITH COPY_ONLY,CHECKSUM;
    RESTORE VERIFYONLY FROM DISK=N'D:\Respaldo\aura_version01.bak' WITH CHECKSUM;
    RESTORE FILELISTONLY FROM DISK=N'D:\Respaldo\aura_version01.bak';

Restaure en un servidor aislado y verifique CHECKDB, Verificar.sql, huellas de tablas y los tres roles. Ante error mantenga cerrado el acceso, guarde evidencia, compare filas posteriores al respaldo y concilie cambios. Vuelva a la carpeta web anterior y dirija la conexión al catálogo recuperado. Confirme identidad, formularios, sesión y API antes de reabrir. Nunca automatice REPLACE sobre una base existente.




## Comprobación de la entrega 013

Para volver a la versión anterior ensaye .\04-INSTALACION\Revertir.ps1 -DescriptorAnterior C:\Sitios\Anterior.aura.json -Dominio aura.instituto.example -Huella HUELLAREAL -WhatIf con sus valores reales. Revise la compatibilidad del esquema, detenga escrituras y sustituya -WhatIf por -Autorizar solo con permiso. La reversión web no restaura SQL.

