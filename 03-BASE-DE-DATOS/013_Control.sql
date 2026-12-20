SET XACT_ABORT ON;
BEGIN TRAN;
GO
CREATE OR ALTER VIEW dbo.PanelGestion AS
 SELECT Modulo,CONVERT(bigint,Codigo) Codigo,Vinculo,Detalle,Activo FROM dbo.ListadoAcademico
 UNION ALL
 SELECT 'roles',CONVERT(bigint,ISNULL(u.UsuarioId,0)),0,
 CONCAT(ISNULL(r.Name,N'Sin rol'),N' · ',u.UserName),u.Activo
 FROM dbo.AspNetUsers u LEFT JOIN dbo.AspNetUserRoles x ON x.UserId=u.Id LEFT JOIN dbo.AspNetRoles r ON r.Id=x.RoleId
 UNION ALL
 SELECT 'auditoria',a.Id,1,CONCAT(CONVERT(char(19),a.Fecha,120),N' UTC · ',u.UserName,N' · ',a.Modulo,N' · ',a.Recurso,N' · ',
 CASE WHEN a.Modulo IN ('programas','unidades') THEN N'Actualización de catálogo' ELSE a.Despues END),CONVERT(bit,1)
 FROM dbo.AuditoriaGestion a LEFT JOIN dbo.AspNetUsers u ON u.Id=a.Actor
 UNION ALL
 SELECT 'auditoria',a.Id,2,CONCAT(CONVERT(char(19),a.FechaUtc,120),N' UTC · ',u.UserName,N' · Sesión ',a.SesionId,N' · Estudiante ',a.EstudianteId,N' · ',ISNULL(a.EstadoAntes,'-'),N' → ',a.EstadoDespues),CONVERT(bit,1)
 FROM dbo.AuditoriaAsistencias a JOIN dbo.AspNetUsers u ON u.Id=a.CuentaId;
GO
GRANT SELECT ON dbo.PanelGestion TO AuraWeb;
COMMIT;
