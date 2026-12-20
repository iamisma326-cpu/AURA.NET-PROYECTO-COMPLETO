SET XACT_ABORT ON;
SET NOCOUNT ON;
IF DB_NAME()<>'BD_AURA_DEMO' OR NOT EXISTS(SELECT 1 FROM sys.extended_properties WHERE class=0 AND name='AURA61')
 THROW 50610,'Se requiere la demo preparada',1;
SET TRANSACTION ISOLATION LEVEL SERIALIZABLE;
BEGIN TRAN;
DECLARE @hoy date=CONVERT(date,SYSDATETIMEOFFSET() AT TIME ZONE 'SA Pacific Standard Time'),
 @periodo int,@inicio date,@semana int,@g int,@dia int,@pos int,@num int=1;
SELECT TOP 1 @periodo=Id,@inicio=Inicio FROM dbo.PeriodosAcademicos WITH(UPDLOCK)
 WHERE DATEDIFF(day,Inicio,@hoy) BETWEEN 0 AND 104 ORDER BY Inicio DESC;
-- Después del semestre original, abrir una práctica de 15 semanas sin cambiar el historial.
IF @periodo IS NULL
BEGIN
 SET @inicio=@hoy;
 SET @periodo=70000+DATEDIFF(day,'20260101',@hoy);
 INSERT dbo.PeriodosAcademicos VALUES(@periodo,CONCAT('Demo ',CONVERT(char(10),@hoy,23)),@inicio);
 INSERT dbo.Grupos SELECT 10*@periodo+Id,Nombre,ProgramaId,@periodo,DocenteId,UnidadId FROM dbo.Grupos WHERE Id IN(1,2);
 INSERT dbo.Matriculas(GrupoId,EstudianteId,Activa) SELECT 10*@periodo+GrupoId,EstudianteId,Activa FROM dbo.Matriculas WHERE GrupoId IN(1,2);
END;
SET @semana=DATEDIFF(day,@inicio,@hoy)/7+1;
WHILE @num<=2
BEGIN
 SET @g=CASE WHEN @periodo=1 THEN @num ELSE @periodo*10+@num END;
 IF NOT EXISTS(SELECT 1 FROM dbo.DiasClase WHERE GrupoId=@g AND Fecha=@hoy)
 BEGIN
  SELECT @pos=MIN(n) FROM (VALUES(1),(2),(3)) AS posiciones(n)
  WHERE NOT EXISTS(SELECT 1 FROM dbo.DiasClase WHERE GrupoId=@g AND Semana=@semana AND Posicion=n);
  IF @pos IS NOT NULL
  BEGIN
   SET @dia=800000+DATEDIFF(day,'20260101',@hoy)*10+@num;
   INSERT dbo.DiasClase VALUES(@dia,@g,@periodo,@inicio,@hoy,@semana,@pos);
   INSERT dbo.Sesiones(Id,DiaId,HorarioId,Tema) VALUES(@dia,@dia,CASE WHEN @num=1 THEN 1 ELSE 3 END,N'Práctica de demostración');
  END
  ELSE PRINT 'Cupo semanal completo. No se crea una cuarta fecha.';
 END;
 SET @num+=1;
END;
COMMIT;
SELECT d.GrupoId,d.Semana,d.Fecha,d.Id Dia,s.Id Sesion FROM dbo.DiasClase d JOIN dbo.Sesiones s ON s.DiaId=d.Id WHERE d.Fecha=@hoy;
