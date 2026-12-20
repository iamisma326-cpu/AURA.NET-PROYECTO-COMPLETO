# Arquitectura y mantenimiento

    Navegador HTTPS
      ├── Razor, formularios y Fetch
      └── /api/mis-unidades · JSON
                ↓
    IIS → OWIN Identity → AURA.Presentacion
                            ├── Controllers → Models → Views
                            ├── AURA.Negocio ↔ AURA.Entidades
                            └── AURA.Datos
                                  ├── LINQ to SQL → vistas y tablas
                                  ├── ADO.NET → procedimientos y auditoría
                                  └── almacén de Identity → SQL Server
    AURA.Pruebas → consola, HTTPS y SQL sobre copias

La solución incluye cinco proyectos. Entidades representa los datos y resultados. Negocio calcula totales y aplica reglas del registro. Datos ofrece consultas y escrituras. Presentacion aloja MVC 5 y Web API 2, Razor, autenticación, CSS y JavaScript. Pruebas queda fuera del sitio.

El controlador interpreta la petición y aplica autorización. El modelo de vista selecciona lo que necesita la pantalla. Razor genera HTML codificado. AuraDataContext construye consultas LINQ to SQL que se ejecutan como SQL. Las operaciones de cambio usan SqlCommand parametrizado, transacciones y procedimientos. El uso previo de Entity Framework queda acotado al almacén Identity.

Administrar verifica la cuenta y la revisión de AuditoriaGestion dentro de la transacción. Los conflictos se resuelven recargando la lista. La asistencia usa versión de fila y el servicio de FUT verifica la falta y la autorización antes de FJ. Las marcas históricas y las solicitudes se preservan. Los códigos temporales se almacenan como huellas, no como contraseñas reutilizables.

## Reconstrucción

Trabaje en una copia después de validar el manifiesto. Instale Visual Studio con desarrollo ASP.NET, MSBuild y targeting pack de .NET Framework 4.8. Se usó VS 2026. NuGet requiere acceso al origen de paquetes o una caché previa. No se incluye un repositorio NuGet sin conexión.

    Set-Location .\01-CODIGO-FUENTE
    msbuild AURA.NET.sln /restore /p:Configuration=Debug
    msbuild AURA.NET.sln /p:Configuration=Release /p:DeployOnBuild=true /p:PublishProfile=Windows /p:PublishUrl="C:\AURA-Build\WebNueva"

Utilice una ruta nueva de salida. Excluya PDB del paquete y verifique Web.config después de transformar. No copie el Web.config de desarrollo a un servidor. La estructura heredada de la solución conserva referencias a BD_AURA para uso local. No ejecute Inicializar, Aprovisionar ni otras herramientas históricas sobre un catálogo real.

En la copia de entrega se incorporó registro de errores sin mensajes sensibles, control de avisos de demostración y rechazo de cuentas @aura.test en modo institucional. La solución de origen se mantuvo sin sustituir.



## Comprobación de la entrega 013

La migración 013 incorpora PanelGestion para consultas LINQ to SQL. Los módulos roles y auditoria rechazan escrituras. Un informe sin riesgos admite que SQL omita el campo correspondiente. Para reconstruir y probar desde la entrega consulte 06-PRUEBAS/RESULTADOS.md.
