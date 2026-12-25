USE master;
GO

IF DB_ID(N'ProjectExecutionDW') IS NULL
    EXEC(N'CREATE DATABASE [ProjectExecutionDW]');
GO

USE ProjectExecutionDW;
GO

CREATE TABLE dbo.DimDate (
    DateKey INT PRIMARY KEY,
    CalendarDate DATE NOT NULL UNIQUE,
    CalendarYear SMALLINT NOT NULL,
    CalendarQuarter TINYINT NOT NULL,
    MonthNumber TINYINT NOT NULL,
    DayOfMonth TINYINT NOT NULL,
    ISOWeekNumber TINYINT NOT NULL,
    DayOfWeekNumber TINYINT NOT NULL,
    IsWorkingDay BIT NOT NULL
);

CREATE TABLE dbo.DimCustomer (
    CustomerKey INT IDENTITY(1,1) PRIMARY KEY,
    SourceCustomerID INT NOT NULL UNIQUE,
    CustomerName NVARCHAR(200) NOT NULL
);

CREATE TABLE dbo.DimProject (
    ProjectKey INT IDENTITY(1,1) PRIMARY KEY,
    SourceProjectID INT NOT NULL UNIQUE,
    ProjectName NVARCHAR(200) NOT NULL,
    SourceCategoryID INT NOT NULL,
    CategoryName NVARCHAR(100) NOT NULL,
    StartDate DATE NOT NULL,
    EndDate DATE NULL
);

CREATE TABLE dbo.DimExecutor (
    ExecutorKey INT IDENTITY(1,1) PRIMARY KEY,
    SourceExecutorID INT NOT NULL UNIQUE,
    FullName NVARCHAR(200) NOT NULL
);

CREATE TABLE dbo.DimPosition (
    PositionKey INT IDENTITY(1,1) PRIMARY KEY,
    SourcePositionID INT NOT NULL UNIQUE,
    PositionName NVARCHAR(100) NOT NULL
);

SELECT name AS [Таблиця виміру]
FROM sys.tables
WHERE name IN (
    N'DimDate', N'DimCustomer', N'DimProject', N'DimExecutor', N'DimPosition'
)
ORDER BY name;