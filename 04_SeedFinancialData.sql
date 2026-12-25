USE ProjectExecution;
GO

SET XACT_ABORT ON;
BEGIN TRANSACTION;

-- Зарплата за проєкт і місяць на основі відпрацьованих годин
;WITH MonthlyHours AS (
    SELECT w.AssignmentID,
           DATEFROMPARTS(YEAR(w.WorkDate), MONTH(w.WorkDate), 1) AS PayrollMonth,
           SUM(w.HoursWorked) AS TotalHours
    FROM dbo.WorkReports AS w
    GROUP BY w.AssignmentID,
             DATEFROMPARTS(YEAR(w.WorkDate), MONTH(w.WorkDate), 1)
)
INSERT INTO dbo.Payroll (AssignmentID, PositionID, PayrollMonth, GrossAmount)
SELECT m.AssignmentID,
       e.PositionID,
       m.PayrollMonth,
       m.TotalHours * (180 + e.PositionID % 6 * 40)
FROM MonthlyHours AS m
JOIN dbo.ProjectAssignments AS a ON a.AssignmentID = m.AssignmentID
JOIN dbo.Executors AS e ON e.ExecutorID = a.ExecutorID
WHERE NOT EXISTS (
    SELECT 1
    FROM dbo.Payroll AS existing
    WHERE existing.AssignmentID = m.AssignmentID
      AND existing.PayrollMonth = m.PayrollMonth
);

-- Сума рахунку враховує зарплатні витрати й націнку
;WITH ProjectLaborCosts AS (
    SELECT a.ProjectID, SUM(pr.GrossAmount) AS LaborCost
    FROM dbo.Payroll AS pr
    JOIN dbo.ProjectAssignments AS a ON a.AssignmentID = pr.AssignmentID
    GROUP BY a.ProjectID
)
INSERT INTO dbo.Invoices (ProjectID, InvoiceDate, DueDate, InvoiceAmount)
SELECT p.ProjectID,
       DATEADD(DAY, -30, p.EndDate),
       p.EndDate,
       ROUND(cost.LaborCost * (1.15 + (p.ProjectID % 10) * 0.05), 2)
FROM dbo.Projects AS p
JOIN ProjectLaborCosts AS cost ON cost.ProjectID = p.ProjectID
WHERE p.EndDate IS NOT NULL
  AND NOT EXISTS (
      SELECT 1
      FROM dbo.Invoices AS existing
      WHERE existing.ProjectID = p.ProjectID
        AND existing.InvoiceDate = DATEADD(DAY, -30, p.EndDate)
  );

-- Перший платіж покриває 40%, другий закриває залишок
INSERT INTO dbo.Payments (InvoiceID, PaymentDate, PaymentAmount)
SELECT i.InvoiceID, payment.PaymentDate, payment.PaymentAmount
FROM dbo.Invoices AS i
JOIN dbo.Projects AS p
    ON p.ProjectID = i.ProjectID
   AND i.InvoiceDate = DATEADD(DAY, -30, p.EndDate)
CROSS APPLY (VALUES (ROUND(i.InvoiceAmount * 0.40, 2))) AS first(FractionAmount)
CROSS APPLY (VALUES
    (1, DATEADD(DAY, 7, i.InvoiceDate), first.FractionAmount),
    (2, DATEADD(DAY, 21, i.InvoiceDate), i.InvoiceAmount - first.FractionAmount)
) AS payment(PaymentNumber, PaymentDate, PaymentAmount)
WHERE p.ProjectID % 5 >= payment.PaymentNumber
  AND NOT EXISTS (
      SELECT 1
      FROM dbo.Payments AS existing
      WHERE existing.InvoiceID = i.InvoiceID
        AND existing.PaymentDate = payment.PaymentDate
  );

COMMIT TRANSACTION;

SELECT N'Нарахування зарплати' AS [Таблиця], COUNT(*) AS [Кількість]
FROM dbo.Payroll
UNION ALL
SELECT N'Рахунки', COUNT(*) FROM dbo.Invoices
UNION ALL
SELECT N'Оплати', COUNT(*) FROM dbo.Payments;

SELECT SUM(i.InvoiceAmount) AS [Виставлено],
       SUM(COALESCE(paid.TotalPaid, 0)) AS [Оплачено],
       SUM(i.InvoiceAmount - COALESCE(paid.TotalPaid, 0)) AS [Заборгованість]
FROM dbo.Invoices AS i
LEFT JOIN (
    SELECT InvoiceID, SUM(PaymentAmount) AS TotalPaid
    FROM dbo.Payments
    GROUP BY InvoiceID
) AS paid ON paid.InvoiceID = i.InvoiceID;	