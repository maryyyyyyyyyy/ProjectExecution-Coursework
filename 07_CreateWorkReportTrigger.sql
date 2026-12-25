USE ProjectExecution;
GO

CREATE OR ALTER TRIGGER dbo.TR_WorkReports_ValidateDates
ON dbo.WorkReports
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (
        SELECT 1
        FROM inserted AS w
        JOIN dbo.ProjectAssignments AS a ON a.AssignmentID = w.AssignmentID
        JOIN dbo.Projects AS p ON p.ProjectID = a.ProjectID
        WHERE w.WorkDate < a.AssignedFrom
           OR w.WorkDate > a.AssignedTo
           OR w.WorkDate < p.StartDate
           OR w.WorkDate > p.EndDate
    )
    BEGIN
        THROW 51001, N'Дата роботи поза періодом призначення або проєкту.', 1;
    END;
END;
GO

DECLARE @AssignmentID INT;
DECLARE @InvalidWorkDate DATE;

SELECT TOP (1)
       @AssignmentID = AssignmentID,
       @InvalidWorkDate = DATEADD(DAY, -1, AssignedFrom)
FROM dbo.ProjectAssignments
ORDER BY AssignmentID;

BEGIN TRY
    BEGIN TRANSACTION;

    INSERT INTO dbo.WorkReports (
        AssignmentID, WorkDate, HoursWorked, WorkDescription
    )
    VALUES (
        @AssignmentID, @InvalidWorkDate, 1.00, N'Перевірка тригера'
    );

    ROLLBACK TRANSACTION;

    SELECT N'Тест не пройшов: тригер пропустив некоректну дату.' AS [Результат];
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0
        ROLLBACK TRANSACTION;

    IF ERROR_NUMBER() <> 51001
        THROW;

    SELECT N'Тест пройшов: тригер відхилив запис.' AS [Результат],
           ERROR_MESSAGE() AS [Причина];
END CATCH;