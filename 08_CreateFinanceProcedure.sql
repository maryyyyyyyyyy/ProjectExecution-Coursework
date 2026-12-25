USE ProjectExecution;
GO

CREATE OR ALTER FUNCTION dbo.fn_ProjectFinance (@ProjectID INT)
RETURNS TABLE
AS
RETURN
(
    SELECT p.ProjectID,
           p.ProjectName,
           totals.BilledAmount,
           totals.PaidAmount,
           totals.BilledAmount - totals.PaidAmount AS OutstandingAmount,
           totals.PayrollCost
    FROM dbo.Projects AS p
    OUTER APPLY (
        SELECT SUM(i.InvoiceAmount) AS TotalBilled
        FROM dbo.Invoices AS i
        WHERE i.ProjectID = p.ProjectID
    ) AS invoices
    OUTER APPLY (
        SELECT SUM(pay.PaymentAmount) AS TotalPaid
        FROM dbo.Payments AS pay
        JOIN dbo.Invoices AS i ON i.InvoiceID = pay.InvoiceID
        WHERE i.ProjectID = p.ProjectID
    ) AS payments
    OUTER APPLY (
        SELECT SUM(pr.GrossAmount) AS TotalPayroll
        FROM dbo.Payroll AS pr
        JOIN dbo.ProjectAssignments AS a ON a.AssignmentID = pr.AssignmentID
        WHERE a.ProjectID = p.ProjectID
    ) AS payroll
    CROSS APPLY (VALUES (
        CAST(COALESCE(invoices.TotalBilled, 0) AS DECIMAL(19,2)),
        CAST(COALESCE(payments.TotalPaid, 0) AS DECIMAL(19,2)),
        CAST(COALESCE(payroll.TotalPayroll, 0) AS DECIMAL(19,2))
    )) AS totals(BilledAmount, PaidAmount, PayrollCost)
    WHERE p.ProjectID = @ProjectID
);
GO

CREATE OR ALTER PROCEDURE dbo.usp_GetProjectFinance
    @ProjectID INT
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM dbo.Projects WHERE ProjectID = @ProjectID)
    BEGIN
        THROW 51002, N'Проєкт із таким номером не знайдено.', 1;
    END;

    SELECT ProjectID AS [Код проєкту],
           ProjectName AS [Проєкт],
           BilledAmount AS [Виставлено],
           PaidAmount AS [Оплачено],
           OutstandingAmount AS [Залишок до оплати],
           PayrollCost AS [Витрати на зарплату]
    FROM dbo.fn_ProjectFinance(@ProjectID);
END;
GO

-- Перевірка на одному проєкті з частково оплаченим рахунком
DECLARE @TestProjectID INT;

SELECT TOP (1) @TestProjectID = i.ProjectID
FROM dbo.Invoices AS i
JOIN dbo.Payments AS pay ON pay.InvoiceID = i.InvoiceID
GROUP BY i.InvoiceID, i.ProjectID, i.InvoiceAmount
HAVING SUM(pay.PaymentAmount) < i.InvoiceAmount
ORDER BY i.ProjectID;

EXEC dbo.usp_GetProjectFinance @ProjectID = @TestProjectID;