USE ProjectExecution;
GO

SET XACT_ABORT ON;

DROP TABLE IF EXISTS #CourseWorkPlan;

-- Готуємо призначення і кількість записів для кожного виконавця
WITH NumberedProjects AS (
    SELECT ProjectID, StartDate, EndDate,
           ROW_NUMBER() OVER (
               PARTITION BY YEAR(StartDate) ORDER BY ProjectID
           ) AS ProjectNumber
    FROM dbo.Projects
    WHERE StartDate >= '20210101' AND StartDate < '20260101'
),
NumberedExecutors AS (
    SELECT ExecutorID,
           ROW_NUMBER() OVER (ORDER BY ExecutorID) AS ExecutorNumber
    FROM dbo.Executors
)
SELECT p.ProjectID,
       e.ExecutorID,
       p.StartDate AS AssignedFrom,
       p.EndDate AS AssignedTo,
       CONVERT(INT, counts.TotalReports / 4
           + CASE WHEN s.Slot <= counts.TotalReports % 4 THEN 1 ELSE 0 END
       ) AS ReportCount
INTO #CourseWorkPlan
FROM NumberedProjects AS p
CROSS JOIN (VALUES (1), (2), (3), (4)) AS s(Slot)
JOIN NumberedExecutors AS e
    ON e.ExecutorNumber = 1 + ((p.ProjectNumber - 1) * 4 + s.Slot - 1) % 1000
CROSS APPLY (
    VALUES (
        100 + CASE WHEN p.ProjectNumber % 2 = 1 THEN 1 ELSE -1 END
            * (10 + ((p.ProjectNumber - 1) / 2) % 25)
    )
) AS counts(TotalReports);

BEGIN TRANSACTION;

INSERT INTO dbo.ProjectAssignments (ProjectID, ExecutorID, AssignedFrom, AssignedTo)
SELECT wp.ProjectID, wp.ExecutorID, wp.AssignedFrom, wp.AssignedTo
FROM #CourseWorkPlan AS wp
WHERE NOT EXISTS (
    SELECT 1
    FROM dbo.ProjectAssignments AS a
    WHERE a.ProjectID = wp.ProjectID
      AND a.ExecutorID = wp.ExecutorID
);

-- Нумеруємо записи й розподіляємо дати в межах призначення
WITH Digits AS (
    SELECT Digit
    FROM (VALUES (0), (1), (2), (3), (4), (5), (6), (7), (8), (9)) AS d(Digit)
),
ReportNumbers AS (
    SELECT 1 + units.Digit + 10 * tens.Digit AS ReportNumber
    FROM Digits AS units
    CROSS JOIN Digits AS tens
    WHERE tens.Digit < 4
)
INSERT INTO dbo.WorkReports (AssignmentID, WorkDate, HoursWorked, WorkDescription)
SELECT a.AssignmentID,
       dates.WorkDate,
       1.00 + ((a.AssignmentID + r.ReportNumber * 7) % 13) * 0.25,
       CHOOSE(
           1 + (a.AssignmentID + r.ReportNumber) % 5,
           N'Уточнення вимог і планування',
           N'Виконання задачі проєкту',
           N'Перевірка результатів роботи',
           N'Виправлення зауважень',
           N'Підготовка документації'
       )
FROM #CourseWorkPlan AS wp
JOIN dbo.ProjectAssignments AS a
    ON a.ProjectID = wp.ProjectID AND a.ExecutorID = wp.ExecutorID
JOIN ReportNumbers AS r ON r.ReportNumber <= wp.ReportCount
CROSS APPLY (
    VALUES (
        DATEADD(
            DAY,
            (r.ReportNumber - 1) * DATEDIFF(DAY, wp.AssignedFrom, wp.AssignedTo)
                / (wp.ReportCount - 1),
            wp.AssignedFrom
        )
    )
) AS dates(WorkDate)
WHERE NOT EXISTS (
    SELECT 1
    FROM dbo.WorkReports AS w
    WHERE w.AssignmentID = a.AssignmentID
      AND w.WorkDate = dates.WorkDate
);

COMMIT TRANSACTION;

DROP TABLE #CourseWorkPlan;

SELECT COUNT(*) AS [Призначень] FROM dbo.ProjectAssignments;
SELECT COUNT(*) AS [Записів про роботу] FROM dbo.WorkReports;

SELECT YEAR(WorkDate) AS [Рік], COUNT(*) AS [Записів про роботу]
FROM dbo.WorkReports
GROUP BY YEAR(WorkDate)
ORDER BY [Рік];