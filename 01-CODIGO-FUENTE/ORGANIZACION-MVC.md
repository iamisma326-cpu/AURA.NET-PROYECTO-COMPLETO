# Inspección previa y propuesta · Laboratorios 12 y 14

Inventario de los elementos evaluados por MSBuild con -getItem:Compile,Content,None,EmbeddedResource antes de mover archivos. Se omiten referencias, archivos de usuario y salidas bin y obj. El árbol del Explorador se deduce de las inclusiones de proyecto. Los cuatro proyectos SDK incluyen los .cs por convención. Presentación es un proyecto web clásico con inclusiones explícitas.

## Árbol inicial

```text
AURA.NET.sln
├── AURA.Entidades (5 fuentes)
├── AURA.Negocio (5 fuentes)
├── AURA.Datos (12 fuentes)
├── AURA.Presentacion (10 fuentes y 25 contenidos)
│   ├── AdminController.cs, AlumnoController.cs, CuentaController.cs, FutController.cs
│   ├── MisUnidadesController.cs, ReportesController.cs, UnidadesController.cs
│   ├── ExcelSemanal.cs, MvcApplication.cs, Startup.cs, Web.config, Global.asax, ClosedXML-LICENSE.txt
│   ├── Content/ (6 CSS, logo.png y 5 JS)
│   └── Views/ (Admin, Alumno, Cuenta, Fut, Reportes, Unidades y Web.config)
└── AURA.Pruebas (2 fuentes, 8 archivos auxiliares y 1 recurso)
```

## Árbol propuesto antes de los movimientos

El detalle también identifica todos los archivos iniciales. Solo se añaden LoginViewModel.cs y RouteConfig.cs a Presentación. Los siete controladores salen de la raíz y los cinco scripts salen de Content. Las vistas y los demás proyectos conservan su distribución.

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

## Dependencias que deben conservarse

- Global.asax carga AURA.Presentacion.MvcApplication y OwinStartup referencia AURA.Presentacion.Startup. Se mantienen ambos nombres y la secuencia de filtros, Web API y rutas MVC. El controlador REST usa SeguridadApi, declarado en su mismo archivo.
- Razor localiza las vistas por nombre del controlador. Unidades usa Calendario con Curso, Clase, UnidadDidactica y la nómina. Admin usa Administracion. Alumno usa PanelAlumno y Reportes usa Reporte de Negocio. FUT usa la lista de FichaFut de Datos. Estas proyecciones existentes permanecen en sus capas.
- El login utiliza ViewBag para destino, correo y error. El nuevo modelo de presentación tipa esos tres valores. Se conservan POST, token antifalsificación y validación local del destino.
- Las referencias a scripts en las vistas, Api.ps1 y Consumidor.cjs dependen de la ruta física. Se actualizarán junto con el .csproj. Los nombres de rutas académicas, el endpoint y las referencias de proyecto no cambian.
- Las pruebas de integración deben solicitar los cinco recursos mediante HTTPS, además de comprobar autenticación, controladores, vistas y consumo JSON.

## Validación de la reorganización MVC

Los cinco proyectos recompilaron en Debug. Pasaron las 327 comprobaciones anteriores y seis adicionales, 333 en total (40 de consola, 197 HTTPS y 96 en la copia aislada). Se verificaron los cinco archivos JavaScript desde /Scripts y el destino del login tipado. MSBuild confirmó el árbol propuesto con 12 fuentes C# y 25 contenidos en Presentación. No se requirió migración.
