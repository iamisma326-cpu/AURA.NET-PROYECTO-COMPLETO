CREATE TABLE dbo.Usuarios (
    Id int NOT NULL PRIMARY KEY,
    CuentaWindows nvarchar(256) NOT NULL UNIQUE,
    Activo bit NOT NULL
);
CREATE TABLE dbo.Docentes (
    Id int NOT NULL PRIMARY KEY,
    UsuarioId int NOT NULL UNIQUE REFERENCES dbo.Usuarios(Id),
    Activo bit NOT NULL
);
CREATE TABLE dbo.UnidadesDidacticas (
    Id int NOT NULL PRIMARY KEY,
    Nombre nvarchar(150) NOT NULL
);
CREATE TABLE dbo.AsignacionesDocentes (
    DocenteId int NOT NULL REFERENCES dbo.Docentes(Id),
    UnidadId int NOT NULL REFERENCES dbo.UnidadesDidacticas(Id),
    PRIMARY KEY (DocenteId, UnidadId)
);

INSERT dbo.Usuarios (Id, CuentaWindows, Activo)
VALUES (1, @docenteUno, 1), (2, @docenteDos, 1);
INSERT dbo.Docentes (Id, UsuarioId, Activo) VALUES (1, 1, 1), (2, 2, 1);
INSERT dbo.UnidadesDidacticas (Id, Nombre)
VALUES (101, N'Programación I'), (202, N'Gestión de bases de datos');
INSERT dbo.AsignacionesDocentes (DocenteId, UnidadId) VALUES (1, 101), (2, 202);
