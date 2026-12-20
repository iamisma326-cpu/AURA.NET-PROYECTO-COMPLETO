# Azure App Service Windows

Se necesita una suscripción aprobada, plan Windows compatible con .NET Framework 4.8, conectividad privada hacia SQL, certificado TLS válido, DNS y acceso autorizado a un almacén de secretos. No se creó infraestructura. El backend requiere System.Web y no se debe desplegar como sitio estático.

1. Cree una aplicación Windows y una ranura de ensayo si el plan lo permite. Active HTTPS Only. Mantenga separados los ajustes y secretos de cada entorno.
2. Para SQL Server en máquina virtual Windows siga el manual 02. Para Azure SQL Database use una base vacía precreada o migración lógica compatible. No admite el RESTORE local de estos .bak. En Base.ps1 el parámetro -AzureSQL omite CREATE DATABASE para un catálogo precreado. El ejecutor utiliza seguridad integrada, así que un administrador con otra autenticación debe usar herramientas compatibles de Microsoft y adaptar los controles de DB_NAME al destino. No se validaron permisos de impersonación, roles de servidor ni la comprobación de arranque con Azure SQL Database. Pruebe esas diferencias antes de adoptar ese destino. No se incluye BACPAC.
3. Despliegue solo AURA.NET-WEB-DEPLOY.zip con Web.config en la raíz. No cargue el ZIP completo, respaldos o fuentes. Configure AURA_SQL como secreto externo disponible para Environment.GetEnvironmentVariable en el proceso .NET. Verifique cómo se exponen los ajustes en el host elegido y su prefijo. No registre valores. Si el entorno solo expone APPSETTING_AURA_SQL se requiere adaptar la inyección antes de arrancar. Exija Encrypt=True y TrustServerCertificate=False. No utilice LocalDB.
4. Verifique persistencia de claves de protección entre reinicios y nodos, red privada, HTTPS, copias, trazas, DNS y certificado. Use los pasos de instalación y pruebas de IIS. Compruebe acceso desde una red distinta. Solo después de autorización habilite el tráfico real y el indicador institucional.

Referencias de Microsoft [App Service para .NET](https://learn.microsoft.com/en-us/azure/app-service/quickstart-dotnetcore) y [migración a Azure SQL Database](https://learn.microsoft.com/en-us/azure/azure-sql/database/migrate-to-database-from-sql-server).



## Comprobación de la entrega 013

Para la aceptación use una aplicación Windows de ensayo y una base aparte. Valide TLS, identidad, persistencia, registros, archivos FUT y recompilación de vistas después de un reinicio. La compatibilidad de los scripts de servidor con Azure SQL Database no está verificada.
