> Actualización de administración académica · Consulte [la guía vigente](ADMINISTRACION.md). Esta entrega anterior se conserva como referencia histórica. La suite actual registra 362 comprobaciones aprobadas y la migración 012 se instaló solo en copias de prueba.

# AURA.NET | Entrega técnica de preproducción · 17/12/2026

## Alcance y manual de uso

- Administrador. Ingrese en /cuenta/login y abra /admin. En Inicio, despliegue Administrar acceso, indique el usuario institucional exacto y elija activar o desactivar. La operación rota SecurityStamp. No admite cuentas administrativas. En Programas y Unidades busque primero el registro, anote el código y elija Registrar para un código libre o Editar para uno existente. El cambio de nombre afecta las consultas históricas en vivo. No existe borrado. Verifique el resultado buscando el código visualmente en la lista. En FUT revise la evidencia y apruebe o rechace. En Reportes consulte las capturas recibidas.
- Docente. Seleccione una unidad asignada, grupo, semana 1 a 15 y sesión. Guarde P (presente, almacenado A), F o T. Solo T admite observación. P interno indica pendiente. Revise las alertas FUT aprobadas y aplique la justificación sobre F. Exporte PORTADA y ASISTENCIA y compruebe el DNI como texto.
- Estudiante. Abra su historial, seleccione una falta y envíe el FUT con sustento. Consulte el estado en la bandeja. La solicitud sola no cambia la marca.
- El panel usa el máximo por estudiante entre matrículas activas de todos los periodos. Desde 25 % hasta menos de 30 % muestra prevención. Desde 30 % muestra riesgo. Tres tardanzas completas equivalen a una falta. FJ no suma falta injustificada.

## Arquitectura y cambios

AURA.Entidades contiene modelos, AURA.Negocio reglas y totales, AURA.Datos LINQ to SQL, ADO.NET e Identity, AURA.Presentacion MVC 5, Razor, OWIN y Web API 2, AURA.Pruebas consola y ensayos HTTPS. EF queda limitado a Identity. Sin metadatos Git para identificar cambios previos ni acceso a ediciones sin guardar del IDE.

Modificados .gitignore, AURA.Datos/AdministracionSql.cs, AURA.Presentacion/{AURA.Presentacion.csproj,Startup.cs,App_Start/RouteConfig.cs,Controllers/AdminController.cs,Views/Admin/Index.cshtml,Content/admin.css}, AURA.Pruebas/{EnsayoRegistro.ps1,IIS.ps1}.
Nuevos BaseDatos/{010_Gestion.sql,011_Permisos.sql}, AURA.Pruebas/{Gestion.sql,Publicacion.ps1}, AURA.Presentacion/{Web.Release.config,Properties/PublishProfiles/Windows.pubxml}, esta guía y salida Publicacion. En la carpeta superior quedan ZIP previo, registros ensayo.log y final.log y huellas principal.txt y copia.txt. Manténgalos privados.

## Instalación y recuperación

Desde Developer PowerShell de VS 2026 con ASP.NET, targeting pack 4.8, PowerShell 7.4+, sqlcmd, Node e IIS Express para pruebas locales, situado en AURA.NET, ejecute por separado y deténgase ante errores.

    msbuild AURA.NET.sln /restore /p:Configuration=Debug
    pwsh -File AURA.Pruebas/EnsayoRegistro.ps1 -Completo
    msbuild AURA.NET.sln /restore /p:Configuration=Release /p:DeployOnBuild=true /p:PublishProfile=Windows
    pwsh -File AURA.Pruebas/Publicacion.ps1

La suite requiere BD_AURA local ya aprovisionada con fixtures y copia automáticamente la base. Use una carpeta Publicacion vacía para cada nuevo build. El ensayo no actualiza la principal. Para usar la nueva administración en otra base aplique 010 y 011 antes de conectar la web.

Respaldo previo AURA-previo.zip SHA256 47C463CBD5253B4E32F645AE50C76525154D1AFE88FAF358A3250D689E2949E7 sin bin, obj ni .vs. Verifique con Get-FileHash y extraiga en otra carpeta.
SQL local en %LOCALAPPDATA%\AURA\Audit_94280575e6224df8b36057b3c63c36a4\a.bak SHA256 C7F100358E267989A2C98B816F4251AC1D57010F24B4E0C379002867C0BAA56C. Restaurado en AURA_QA1712 con CHECKSUM y DBCC CHECKDB. Se aplicaron 010 y 011 solo en QA, 010 también en ensayo efímero. Las 25 huellas originales coinciden. Solo se añadió AuditoriaGestion vacía en QA.

Para cada actualización detenga escrituras, haga BACKUP DATABASE con COPY_ONLY y CHECKSUM en ubicación cifrada restringida, verifique RESTORE VERIFYONLY y FILELISTONLY y restaure con nombre distinto y MOVE a archivos nuevos en servidor de versión igual o superior. Consulte el ejemplo en EnsayoRegistro.ps1. Ejecute DBCC CHECKDB, compare Demo/Huella.sql y pruebe los tres roles. Ante fallo vuelva al paquete anterior y apunte al catálogo recuperado tras conciliar escrituras posteriores. Conserve copias externas y ensaye restauraciones periódicas. No sustituya la base en uso.

## Publicación Windows

1. Use IIS en Windows Server con ASP.NET 4.8, aplicación raíz, pool CLR v4 integrado, autenticación anónima para OWIN, certificado válido y HTTPS obligatorio, o Azure App Service Windows .NET Framework 4.8 con HTTPS Only. Vercel no ofrece un runtime oficial System.Web. No suba la solución como sitio estático.
2. Prepare SQL Server persistente en red privada con certificado confiable. Para QA restaure el respaldo como arriba. Para producción transfiera solo esquema aprobado hasta 009, incluidos procedimientos, vistas, usuarios sin login y permisos. Revise scripts de origen que incluyen datos de ejemplo y referencias a BD_AURA. No ejecute las cargas demo ni copie cuentas de ensayo. Falta ensayar una instalación limpia institucional.
3. Con identidad de migración y destino explícito ejecute sqlcmd -S servidor -d catalogo -E -N -b -I -i BaseDatos/010_Gestion.sql,BaseDatos/011_Permisos.sql. Vincule una identidad dedicada sin privilegios de servidor a un usuario de esa base y ejecute ALTER ROLE AuraWeb ADD MEMBER [usuario_web]. No otorgue db_owner. 011 permite lectura Identity, actualización de AspNetUsers e impersonación de seis usuarios restringidos. Validar todavía el flujo completo con esa identidad y reducir permisos de actualización según las operaciones de Identity. Gestion.sql solo para copia QA con datos de prueba, usando sqlcmd -b.
4. Inyecte AURA_SQL en el proceso mediante configuración protegida o referencia a Key Vault. Use Data Source tcp:servidor,puerto, Initial Catalog del entorno, Encrypt=True, TrustServerCertificate=False y Persist Security Info=False. Prefiera identidad Windows de servicio en IIS. Nunca registre el valor. Separe secretos por entorno. Habilite registros IIS y Trace restringidos sin cookies ni cuerpos. Adjuntos FUT en SQL privado, opcionales por defecto. Defina retención, acceso y revisión de archivos antes de producción.
5. Publique únicamente el contenido de Publicacion, omitiendo símbolos PDB. Recicle el proceso. Pruebe primero preproducción con pwsh -File AURA.Pruebas/Publicacion.ps1 -Url https://dominio-asignado/ y después los tres recorridos anteriores, incluida la API autenticada. Verifique desde otra red antes de distribuir el enlace HTTPS.

## Límites

Faltan gestión integral de docentes, estudiantes, altas de cuentas, roles, permisos, periodos, grupos, matrículas, asignaciones, horarios y sesiones, desactivación de catálogos y recuperación de contraseña. Google queda fuera por falta de OAuth. No se validaron visualmente los tres tamaños ni la infraestructura remota. Se necesitan alojamiento autorizado, instancia SQL, identidad de servicio, secretos y dominio HTTPS. No habilitar producción hasta completar estas revisiones.

## Evidencia local

337 comprobaciones en final.log (40 consola, 201 HTTPS y 96 registro). Incluyen recorridos automatizados de los tres roles. Adicionalmente pasaron Gestion.sql en AURA_QA1712 y Publicacion.ps1 sin URL. La suite HTTPS usa IIS Express local con Debug. El paquete Release se inspeccionó sin iniciar un servidor remoto.

