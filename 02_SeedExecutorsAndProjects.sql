USE ProjectExecution;
GO

DROP TABLE IF EXISTS #CourseSeedNumbers;

-- Числа від 1 до 5000 для генерації виконавців і проєктів
WITH Digits AS (
    SELECT Digit
    FROM (VALUES (0), (1), (2), (3), (4), (5), (6), (7), (8), (9)) AS d(Digit)
)
SELECT 1 + d1.Digit + 10 * d2.Digit
         + 100 * d3.Digit + 1000 * d4.Digit AS Number
INTO #CourseSeedNumbers
FROM Digits AS d1
CROSS JOIN Digits AS d2
CROSS JOIN Digits AS d3
CROSS JOIN Digits AS d4
WHERE d4.Digit < 5;

-- Розподіляємо 1000 виконавців між 6 посадами
WITH PositionList AS (
    SELECT PositionID,
           ROW_NUMBER() OVER (ORDER BY PositionID) AS RowNum
    FROM dbo.Positions
)
INSERT INTO dbo.Executors (FullName, PositionID)
SELECT name.FullName, p.PositionID
FROM #CourseSeedNumbers AS n
JOIN PositionList AS p ON p.RowNum = 1 + (n.Number - 1) % 6
CROSS APPLY (VALUES (CONCAT(N'Виконавець ', n.Number))) AS name(FullName)
WHERE n.Number <= 1000
  AND NOT EXISTS (
      SELECT 1
      FROM dbo.Executors AS e
      WHERE e.FullName = name.FullName
  );

-- Створюємо по 1000 проєктів на рік
WITH CategoryList AS (
    SELECT CategoryID, CategoryName,
           ROW_NUMBER() OVER (ORDER BY CategoryID) AS RowNum
    FROM dbo.ProjectCategories
),
ProjectSeed AS (
    SELECT Number,
           2021 + (Number - 1) / 1000 AS ProjectYear,
           (Number * 29 + Number / 7) % 240 AS StartOffset,
           90 + Number % 30 AS DurationDays
    FROM #CourseSeedNumbers
)
INSERT INTO dbo.Projects (CustomerID, CategoryID, ProjectName, StartDate, EndDate)
SELECT c.CustomerID,
       cat.CategoryID,
       name.ProjectName,
       dates.StartDate,
       DATEADD(DAY, p.DurationDays, dates.StartDate)
FROM ProjectSeed AS p
JOIN dbo.Customers AS c
    ON c.CustomerName = CONCAT(N'Компанія ', 1 + ((p.Number - 1) * 37) % 100000)
JOIN CategoryList AS cat
    ON cat.RowNum = 1 + (p.Number - 1) % 5
CROSS APPLY (
    VALUES (CONCAT(N'Проєкт ', p.Number, N' — ', cat.CategoryName))
) AS name(ProjectName)
CROSS APPLY (
    VALUES (DATEADD(DAY, p.StartOffset, DATEFROMPARTS(p.ProjectYear, 1, 1)))
) AS dates(StartDate)
WHERE NOT EXISTS (
    SELECT 1
    FROM dbo.Projects AS existing
    WHERE existing.ProjectName = name.ProjectName
);

DROP TABLE #CourseSeedNumbers;

SELECT COUNT(*) AS [Виконавців] FROM dbo.Executors;
SELECT COUNT(*) AS [Проєктів] FROM dbo.Projects;

SELECT YEAR(StartDate) AS [Рік], COUNT(*) AS [Проєктів]
FROM dbo.Projects
GROUP BY YEAR(StartDate)
ORDER BY [Рік];