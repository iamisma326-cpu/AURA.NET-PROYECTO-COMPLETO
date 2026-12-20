SET NOCOUNT ON;
DECLARE @t sysname,@sql nvarchar(max),@orden nvarchar(max);
DECLARE tablas CURSOR LOCAL FAST_FORWARD FOR SELECT name FROM sys.tables WHERE schema_id=SCHEMA_ID('dbo') ORDER BY name;
OPEN tablas;
FETCH NEXT FROM tablas INTO @t;
WHILE @@FETCH_STATUS=0
BEGIN
 SELECT @orden=STRING_AGG(QUOTENAME(c.name),',') WITHIN GROUP(ORDER BY k.key_ordinal)
 FROM sys.indexes i JOIN sys.index_columns k ON k.object_id=i.object_id AND k.index_id=i.index_id
 JOIN sys.columns c ON c.object_id=k.object_id AND c.column_id=k.column_id
 WHERE i.is_primary_key=1 AND i.object_id=OBJECT_ID('dbo.'+@t);
 IF @orden IS NULL THROW 50600,'Falta clave de ordenacion',1;
 SET @sql=N'SELECT @nombre, COUNT_BIG(*), CONVERT(varchar(64),HASHBYTES(''SHA2_256'',(SELECT * FROM dbo.'+QUOTENAME(@t)+' ORDER BY '+@orden+' FOR JSON PATH, INCLUDE_NULL_VALUES)),2) FROM dbo.'+QUOTENAME(@t);
 EXEC sp_executesql @sql,N'@nombre sysname',@t;
 FETCH NEXT FROM tablas INTO @t;
END;
CLOSE tablas;
DEALLOCATE tablas;
