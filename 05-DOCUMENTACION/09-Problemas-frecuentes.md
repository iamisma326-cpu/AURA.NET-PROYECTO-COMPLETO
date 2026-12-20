# Diagnóstico

| Síntoma | Comprobación y acción |
|---|---|
| Verificador de integridad falla | Extraiga de nuevo en carpeta vacía y verifique antes de compilar. Una compilación agrega bin y obj. |
| RESTORE falla | Compruebe versión del motor, permisos del servicio, nombres lógicos y que no existe el destino. No use REPLACE. |
| No se inicia el sitio | Revise .NET Framework, ASP.NET 4.x, modo integrado, certificados y registro de eventos. Compruebe AURA_SQL desde el pool sin imprimirla. |
| SQL rechaza la conexión | Verifique DNS, cadena de confianza del certificado, firewall privado, usuario mapeado y rol AuraWeb. No desactive el cifrado para resolverlo. |
| Error 401 o 403 | API sin sesión devuelve 401. Con rol distinto al docente o recurso ajeno puede devolver 403. Revise asignación y perfil activo. |
| Token inválido al cambiar de nodo | Compare configuración de protección, ruta y reloj. No desactive antifalsificación. |
| Sin cursos | Compruebe roles, perfil, matrícula, asignación y periodo. |
| No se puede marcar | La sesión debe estar habilitada hoy en Lima y la nómina activa. Recargue tras cambios concurrentes. |
| FUT sin FJ | Se necesitan aprobación y aplicación docente. Una decisión o marca obsoleta obliga a consultar otra vez. |
| Aviso de demostración | Solo habilite el indicador real después de aprobar la base y retirar todas las cuentas de ensayo. |
| Puerto de demo ocupado | Detenga únicamente su proceso de pruebas, compruebe certificado y vuelva a lanzar. No reutilice IIS Express como alojamiento público. |



## Comprobación de la entrega 013

Si faltan Roles o Auditoría, verifique que el catálogo configurado tenga PanelGestion y diez vistas. Una demo 012 requiere Actualizar. Ante un error al abrir un reporte sin alertas, confirme que el binario de presentación y las vistas procedan de la misma entrega.
