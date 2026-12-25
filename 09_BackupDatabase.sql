USE master;
GO

DECLARE @BackupFolder NVARCHAR(260) =
    CAST(SERVERPROPERTY('InstanceDefaultBackupPath') AS NVARCHAR(260));

DECLARE @BackupFile NVARCHAR(4000) = CONCAT(
    @BackupFolder,
    CASE WHEN RIGHT(@BackupFolder, 1) = N'\' THEN N'' ELSE N'\' END,
    N'ProjectExecution_',
    CONVERT(CHAR(8), GETDATE(), 112),
    N'_',
    REPLACE(CONVERT(CHAR(8), GETDATE(), 108), ':', ''),
    N'.bak'
);

BACKUP DATABASE [ProjectExecution]
    TO DISK = @BackupFile
    WITH COPY_ONLY, CHECKSUM, STATS = 10;

RESTORE VERIFYONLY
    FROM DISK = @BackupFile
    WITH CHECKSUM;

SELECT @BackupFile AS [Шлях до резервної копії];