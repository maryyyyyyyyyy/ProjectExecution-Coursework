USE ProjectExecution;
GO

DECLARE @AssignmentID INT = (SELECT MIN(AssignmentID)
                             FROM dbo.ProjectAssignments);

PRINT N'ДО створення індексу';
SET STATISTICS IO ON;

SELECT COUNT(*) AS [Записів], SUM(HoursWorked) AS [Годин]
FROM dbo.WorkReports
WHERE AssignmentID = @AssignmentID;

SET STATISTICS IO OFF;

IF NOT EXISTS (
    SELECT 1 FROM sys.indexes
    WHERE object_id = OBJECT_ID(N'dbo.WorkReports')
      AND name = N'IX_WorkReports_Assignment_Date'
)
    CREATE INDEX IX_WorkReports_Assignment_Date
        ON dbo.WorkReports (AssignmentID, WorkDate)
        INCLUDE (HoursWorked);

PRINT N'ПІСЛЯ створення індексу';
SET STATISTICS IO ON;

SELECT COUNT(*) AS [Записів], SUM(HoursWorked) AS [Годин]
FROM dbo.WorkReports
WHERE AssignmentID = @AssignmentID;

SET STATISTICS IO OFF;

-- Індекси для пошуку призначень, рахунків та оплат
IF NOT EXISTS (
    SELECT 1 FROM sys.indexes
    WHERE object_id = OBJECT_ID(N'dbo.ProjectAssignments')
      AND name = N'IX_ProjectAssignments_Executor_Project'
)
    CREATE INDEX IX_ProjectAssignments_Executor_Project
        ON dbo.ProjectAssignments (ExecutorID, ProjectID);

IF NOT EXISTS (
    SELECT 1 FROM sys.indexes
    WHERE object_id = OBJECT_ID(N'dbo.Invoices')
      AND name = N'IX_Invoices_Project_Date'
)
    CREATE INDEX IX_Invoices_Project_Date
        ON dbo.Invoices (ProjectID, InvoiceDate)
        INCLUDE (InvoiceAmount);

IF NOT EXISTS (
    SELECT 1 FROM sys.indexes
    WHERE object_id = OBJECT_ID(N'dbo.Payments')
      AND name = N'IX_Payments_Invoice_Date'
)
    CREATE INDEX IX_Payments_Invoice_Date
        ON dbo.Payments (InvoiceID, PaymentDate)
        INCLUDE (PaymentAmount);