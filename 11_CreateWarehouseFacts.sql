USE ProjectExecutionDW;
GO

-- Один рядок = один запис про виконану роботу
CREATE TABLE dbo.FactWorkReport (
    SourceWorkReportID INT PRIMARY KEY,
    WorkDateKey INT NOT NULL REFERENCES dbo.DimDate(DateKey),
    ProjectKey INT NOT NULL REFERENCES dbo.DimProject(ProjectKey),
    CustomerKey INT NOT NULL REFERENCES dbo.DimCustomer(CustomerKey),
    ExecutorKey INT NOT NULL REFERENCES dbo.DimExecutor(ExecutorKey),
    HoursWorked DECIMAL(4,2) NOT NULL,
    WorkDescription NVARCHAR(500) NOT NULL
);

-- Один рядок = один виставлений рахунок
CREATE TABLE dbo.FactInvoice (
    SourceInvoiceID INT PRIMARY KEY,
    InvoiceDateKey INT NOT NULL REFERENCES dbo.DimDate(DateKey),
    DueDateKey INT NOT NULL REFERENCES dbo.DimDate(DateKey),
    ProjectKey INT NOT NULL REFERENCES dbo.DimProject(ProjectKey),
    CustomerKey INT NOT NULL REFERENCES dbo.DimCustomer(CustomerKey),
    InvoiceAmount DECIMAL(12,2) NOT NULL
);

-- Один рядок = один платіж за рахунком
CREATE TABLE dbo.FactPayment (
    SourcePaymentID INT PRIMARY KEY,
    SourceInvoiceID INT NOT NULL,
    PaymentDateKey INT NOT NULL REFERENCES dbo.DimDate(DateKey),
    ProjectKey INT NOT NULL REFERENCES dbo.DimProject(ProjectKey),
    CustomerKey INT NOT NULL REFERENCES dbo.DimCustomer(CustomerKey),
    PaymentAmount DECIMAL(12,2) NOT NULL
);

-- Один рядок = нарахування виконавцю за проєкт і місяць
CREATE TABLE dbo.FactPayroll (
    SourcePayrollID INT PRIMARY KEY,
    PayrollMonthDateKey INT NOT NULL REFERENCES dbo.DimDate(DateKey),
    ProjectKey INT NOT NULL REFERENCES dbo.DimProject(ProjectKey),
    CustomerKey INT NOT NULL REFERENCES dbo.DimCustomer(CustomerKey),
    ExecutorKey INT NOT NULL REFERENCES dbo.DimExecutor(ExecutorKey),
    PositionKey INT NOT NULL REFERENCES dbo.DimPosition(PositionKey),
    GrossAmount DECIMAL(12,2) NOT NULL
);

SELECT name AS [Таблиця фактів]
FROM sys.tables
WHERE name IN (N'FactWorkReport', N'FactInvoice', N'FactPayment', N'FactPayroll')
ORDER BY name;