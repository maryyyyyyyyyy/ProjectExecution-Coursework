USE ProjectExecution;
GO

INSERT INTO dbo.ProjectCategories (CategoryName)
SELECT seed.CategoryName
FROM (VALUES
    (N'Веброзробка'),
    (N'Мобільні застосунки'),
    (N'Автоматизація'),
    (N'Аналітика даних'),
    (N'Інтеграція систем')
) AS seed(CategoryName)
WHERE NOT EXISTS (
    SELECT 1
    FROM dbo.ProjectCategories AS c
    WHERE c.CategoryName = seed.CategoryName
);

INSERT INTO dbo.Positions (PositionName)
SELECT seed.PositionName
FROM (VALUES
    (N'Керівник проєкту'),
    (N'Бізнес-аналітик'),
    (N'Розробник'),
    (N'Дизайнер'),
    (N'Тестувальник'),
    (N'Інженер даних')
) AS seed(PositionName)
WHERE NOT EXISTS (
    SELECT 1
    FROM dbo.Positions AS p
    WHERE p.PositionName = seed.PositionName
);

;WITH Digits AS (
    SELECT d.Digit
    FROM (VALUES (0), (1), (2), (3), (4), (5), (6), (7), (8), (9)) AS d(Digit)
),
CustomerNumbers AS (
    SELECT 1 + d1.Digit
             + 10 * d2.Digit
             + 100 * d3.Digit
             + 1000 * d4.Digit
             + 10000 * d5.Digit AS CustomerNumber
    FROM Digits AS d1
    CROSS JOIN Digits AS d2
    CROSS JOIN Digits AS d3
    CROSS JOIN Digits AS d4
    CROSS JOIN Digits AS d5
),
GeneratedCustomers AS (
    SELECT CONCAT(N'Компанія ', CustomerNumber) AS CustomerName
    FROM CustomerNumbers
)
INSERT INTO dbo.Customers (CustomerName)
SELECT g.CustomerName
FROM GeneratedCustomers AS g
WHERE NOT EXISTS (
    SELECT 1
    FROM dbo.Customers AS c
    WHERE c.CustomerName = g.CustomerName
);

SELECT N'Замовники' AS [Таблиця], COUNT(*) AS [Кількість] FROM dbo.Customers
UNION ALL
SELECT N'Категорії проєктів', COUNT(*) FROM dbo.ProjectCategories
UNION ALL
SELECT N'Посади', COUNT(*) FROM dbo.Positions;