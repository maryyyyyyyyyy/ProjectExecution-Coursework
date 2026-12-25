USE ProjectExecution;
GO

;WITH InvoiceTotals AS (
    SELECT InvoiceID, SUM(PaymentAmount) AS TotalPaid
    FROM dbo.Payments
    GROUP BY InvoiceID
)
SELECT N'Робота поза періодом призначення або проєкту' AS [Перевірка],
       COUNT(*) AS [Порушень]
FROM dbo.WorkReports AS w
JOIN dbo.ProjectAssignments AS a ON a.AssignmentID = w.AssignmentID
JOIN dbo.Projects AS p ON p.ProjectID = a.ProjectID
WHERE w.WorkDate < a.AssignedFrom
   OR w.WorkDate > a.AssignedTo
   OR w.WorkDate < p.StartDate
   OR w.WorkDate > p.EndDate

UNION ALL

SELECT N'Оплата раніше за дату рахунку', COUNT(*)
FROM dbo.Payments AS pay
JOIN dbo.Invoices AS i ON i.InvoiceID = pay.InvoiceID
WHERE pay.PaymentDate < i.InvoiceDate

UNION ALL

SELECT N'Загальна оплата перевищує суму рахунку', COUNT(*)
FROM dbo.Invoices AS i
JOIN InvoiceTotals AS totals ON totals.InvoiceID = i.InvoiceID
WHERE totals.TotalPaid > i.InvoiceAmount

UNION ALL

SELECT N'Зарплата нарахована за місяць без записів про роботу', COUNT(*)
FROM dbo.Payroll AS pr
WHERE NOT EXISTS (
    SELECT 1
    FROM dbo.WorkReports AS w
    WHERE w.AssignmentID = pr.AssignmentID
      AND w.WorkDate >= pr.PayrollMonth
      AND w.WorkDate < DATEADD(MONTH, 1, pr.PayrollMonth)
);