SET XACT_ABORT ON;
SET QUOTED_IDENTIFIER ON;
IF DB_NAME()<>'BD_AURA' OR OBJECT_ID('dbo.Matriculas') IS NULL THROW 50104,'Se requiere calendario AURA',1;
BEGIN TRAN;
IF OBJECT_ID('dbo.PerfilesEstudiantes') IS NULL
BEGIN
    CREATE TABLE dbo.PerfilesEstudiantes (
        EstudianteId int PRIMARY KEY REFERENCES dbo.Usuarios(Id),
        Nombres nvarchar(100) NOT NULL CHECK(LEN(LTRIM(Nombres))>0),
        Apellidos nvarchar(120) NOT NULL CHECK(LEN(LTRIM(Apellidos))>0),
        DNI varchar(8) NULL,
        RegistradoUtc datetime2(0) NOT NULL DEFAULT SYSUTCDATETIME(),
        CONSTRAINT CK_Perfil_DNI CHECK(DNI IS NULL OR
            (DATALENGTH(DNI)=8 AND DNI COLLATE Latin1_General_100_BIN2 NOT LIKE '%[^0-9]%'))
    );
    CREATE UNIQUE INDEX UX_Perfil_DNI ON dbo.PerfilesEstudiantes(DNI) WHERE DNI IS NOT NULL;
END;
IF COL_LENGTH('dbo.AsignacionesDocentes','Activa') IS NULL
    ALTER TABLE dbo.AsignacionesDocentes ADD Activa bit NOT NULL DEFAULT 1 WITH VALUES;
IF COL_LENGTH('dbo.Matriculas','Activa') IS NULL
    ALTER TABLE dbo.Matriculas ADD Activa bit NOT NULL DEFAULT 1 WITH VALUES;
IF COL_LENGTH('dbo.Matriculas','RegistradoUtc') IS NULL
    ALTER TABLE dbo.Matriculas ADD RegistradoUtc datetime2(0) NOT NULL DEFAULT SYSUTCDATETIME() WITH VALUES;
IF OBJECT_ID('dbo.FK_Matriculas_Perfil') IS NULL
    ALTER TABLE dbo.Matriculas WITH CHECK ADD CONSTRAINT FK_Matriculas_Perfil
        FOREIGN KEY(EstudianteId) REFERENCES dbo.PerfilesEstudiantes(EstudianteId);
COMMIT;
