USE master;
GO

IF DB_ID(N'ProjectExecution') IS NULL
    EXEC(N'CREATE DATABASE [ProjectExecution]');
GO

USE [ProjectExecution];
GO
/****** Object:  Table [dbo].[Projects]    Script Date: 08.12.2026 16:04:10 ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[Projects](
	[ProjectID] [int] IDENTITY(1,1) NOT NULL,
	[CustomerID] [int] NOT NULL,
	[CategoryID] [int] NOT NULL,
	[ProjectName] [nvarchar](200) NOT NULL,
	[StartDate] [date] NOT NULL,
	[EndDate] [date] NULL,
PRIMARY KEY CLUSTERED 
(
	[ProjectID] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]
GO
/****** Object:  Table [dbo].[ProjectAssignments]    Script Date: 08.12.2026 16:04:10 ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[ProjectAssignments](
	[AssignmentID] [int] IDENTITY(1,1) NOT NULL,
	[ProjectID] [int] NOT NULL,
	[ExecutorID] [int] NOT NULL,
	[AssignedFrom] [date] NOT NULL,
	[AssignedTo] [date] NULL,
PRIMARY KEY CLUSTERED 
(
	[AssignmentID] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY],
 CONSTRAINT [UQ_ProjectAssignments_Project_Executor] UNIQUE NONCLUSTERED 
(
	[ProjectID] ASC,
	[ExecutorID] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]
GO
/****** Object:  Table [dbo].[Invoices]    Script Date: 08.12.2026 16:04:10 ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[Invoices](
	[InvoiceID] [int] IDENTITY(1,1) NOT NULL,
	[ProjectID] [int] NOT NULL,
	[InvoiceDate] [date] NOT NULL,
	[DueDate] [date] NOT NULL,
	[InvoiceAmount] [decimal](12, 2) NOT NULL,
PRIMARY KEY CLUSTERED 
(
	[InvoiceID] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]
GO
/****** Object:  Table [dbo].[Payments]    Script Date: 08.12.2026 16:04:10 ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[Payments](
	[PaymentID] [int] IDENTITY(1,1) NOT NULL,
	[InvoiceID] [int] NOT NULL,
	[PaymentDate] [date] NOT NULL,
	[PaymentAmount] [decimal](12, 2) NOT NULL,
PRIMARY KEY CLUSTERED 
(
	[PaymentID] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]
GO
/****** Object:  Table [dbo].[Payroll]    Script Date: 08.12.2026 16:04:10 ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[Payroll](
	[PayrollID] [int] IDENTITY(1,1) NOT NULL,
	[AssignmentID] [int] NOT NULL,
	[PositionID] [int] NOT NULL,
	[PayrollMonth] [date] NOT NULL,
	[GrossAmount] [decimal](12, 2) NOT NULL,
PRIMARY KEY CLUSTERED 
(
	[PayrollID] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY],
 CONSTRAINT [UQ_Payroll_Assignment_Month] UNIQUE NONCLUSTERED 
(
	[AssignmentID] ASC,
	[PayrollMonth] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]
GO
/****** Object:  UserDefinedFunction [dbo].[fn_ProjectFinance]    Script Date: 08.12.2026 16:04:10 ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE   FUNCTION [dbo].[fn_ProjectFinance] (@ProjectID INT)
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
/****** Object:  Table [dbo].[Customers]    Script Date: 08.12.2026 16:04:10 ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[Customers](
	[CustomerID] [int] IDENTITY(1,1) NOT NULL,
	[CustomerName] [nvarchar](200) NOT NULL,
PRIMARY KEY CLUSTERED 
(
	[CustomerID] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]
GO
/****** Object:  Table [dbo].[Executors]    Script Date: 08.12.2026 16:04:10 ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[Executors](
	[ExecutorID] [int] IDENTITY(1,1) NOT NULL,
	[FullName] [nvarchar](200) NOT NULL,
	[PositionID] [int] NOT NULL,
PRIMARY KEY CLUSTERED 
(
	[ExecutorID] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]
GO
/****** Object:  Table [dbo].[Positions]    Script Date: 08.12.2026 16:04:10 ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[Positions](
	[PositionID] [int] IDENTITY(1,1) NOT NULL,
	[PositionName] [nvarchar](100) NOT NULL,
PRIMARY KEY CLUSTERED 
(
	[PositionID] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY],
UNIQUE NONCLUSTERED 
(
	[PositionName] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]
GO
/****** Object:  Table [dbo].[ProjectCategories]    Script Date: 08.12.2026 16:04:10 ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[ProjectCategories](
	[CategoryID] [int] IDENTITY(1,1) NOT NULL,
	[CategoryName] [nvarchar](100) NOT NULL,
PRIMARY KEY CLUSTERED 
(
	[CategoryID] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY],
UNIQUE NONCLUSTERED 
(
	[CategoryName] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]
GO
/****** Object:  Table [dbo].[WorkReports]    Script Date: 08.12.2026 16:04:10 ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE TABLE [dbo].[WorkReports](
	[WorkReportID] [int] IDENTITY(1,1) NOT NULL,
	[AssignmentID] [int] NOT NULL,
	[WorkDate] [date] NOT NULL,
	[HoursWorked] [decimal](4, 2) NOT NULL,
	[WorkDescription] [nvarchar](500) NOT NULL,
PRIMARY KEY CLUSTERED 
(
	[WorkReportID] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
) ON [PRIMARY]
GO
/****** Object:  Index [IX_Invoices_Project_Date]    Script Date: 08.12.2026 16:04:10 ******/
CREATE NONCLUSTERED INDEX [IX_Invoices_Project_Date] ON [dbo].[Invoices]
(
	[ProjectID] ASC,
	[InvoiceDate] ASC
)
INCLUDE([InvoiceAmount]) WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, DROP_EXISTING = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
/****** Object:  Index [IX_Payments_Invoice_Date]    Script Date: 08.12.2026 16:04:10 ******/
CREATE NONCLUSTERED INDEX [IX_Payments_Invoice_Date] ON [dbo].[Payments]
(
	[InvoiceID] ASC,
	[PaymentDate] ASC
)
INCLUDE([PaymentAmount]) WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, DROP_EXISTING = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
/****** Object:  Index [IX_ProjectAssignments_Executor_Project]    Script Date: 08.12.2026 16:04:10 ******/
CREATE NONCLUSTERED INDEX [IX_ProjectAssignments_Executor_Project] ON [dbo].[ProjectAssignments]
(
	[ExecutorID] ASC,
	[ProjectID] ASC
)WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, DROP_EXISTING = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
/****** Object:  Index [IX_WorkReports_Assignment_Date]    Script Date: 08.12.2026 16:04:10 ******/
CREATE NONCLUSTERED INDEX [IX_WorkReports_Assignment_Date] ON [dbo].[WorkReports]
(
	[AssignmentID] ASC,
	[WorkDate] ASC
)
INCLUDE([HoursWorked]) WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, DROP_EXISTING = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
GO
ALTER TABLE [dbo].[Executors]  WITH CHECK ADD  CONSTRAINT [FK_Executors_Positions] FOREIGN KEY([PositionID])
REFERENCES [dbo].[Positions] ([PositionID])
GO
ALTER TABLE [dbo].[Executors] CHECK CONSTRAINT [FK_Executors_Positions]
GO
ALTER TABLE [dbo].[Invoices]  WITH CHECK ADD  CONSTRAINT [FK_Invoices_Projects] FOREIGN KEY([ProjectID])
REFERENCES [dbo].[Projects] ([ProjectID])
GO
ALTER TABLE [dbo].[Invoices] CHECK CONSTRAINT [FK_Invoices_Projects]
GO
ALTER TABLE [dbo].[Payments]  WITH CHECK ADD  CONSTRAINT [FK_Payments_Invoices] FOREIGN KEY([InvoiceID])
REFERENCES [dbo].[Invoices] ([InvoiceID])
GO
ALTER TABLE [dbo].[Payments] CHECK CONSTRAINT [FK_Payments_Invoices]
GO
ALTER TABLE [dbo].[Payroll]  WITH CHECK ADD  CONSTRAINT [FK_Payroll_Positions] FOREIGN KEY([PositionID])
REFERENCES [dbo].[Positions] ([PositionID])
GO
ALTER TABLE [dbo].[Payroll] CHECK CONSTRAINT [FK_Payroll_Positions]
GO
ALTER TABLE [dbo].[Payroll]  WITH CHECK ADD  CONSTRAINT [FK_Payroll_ProjectAssignments] FOREIGN KEY([AssignmentID])
REFERENCES [dbo].[ProjectAssignments] ([AssignmentID])
GO
ALTER TABLE [dbo].[Payroll] CHECK CONSTRAINT [FK_Payroll_ProjectAssignments]
GO
ALTER TABLE [dbo].[ProjectAssignments]  WITH CHECK ADD  CONSTRAINT [FK_ProjectAssignments_Executors] FOREIGN KEY([ExecutorID])
REFERENCES [dbo].[Executors] ([ExecutorID])
GO
ALTER TABLE [dbo].[ProjectAssignments] CHECK CONSTRAINT [FK_ProjectAssignments_Executors]
GO
ALTER TABLE [dbo].[ProjectAssignments]  WITH CHECK ADD  CONSTRAINT [FK_ProjectAssignments_Projects] FOREIGN KEY([ProjectID])
REFERENCES [dbo].[Projects] ([ProjectID])
GO
ALTER TABLE [dbo].[ProjectAssignments] CHECK CONSTRAINT [FK_ProjectAssignments_Projects]
GO
ALTER TABLE [dbo].[Projects]  WITH CHECK ADD  CONSTRAINT [FK_Projects_Customers] FOREIGN KEY([CustomerID])
REFERENCES [dbo].[Customers] ([CustomerID])
GO
ALTER TABLE [dbo].[Projects] CHECK CONSTRAINT [FK_Projects_Customers]
GO
ALTER TABLE [dbo].[Projects]  WITH CHECK ADD  CONSTRAINT [FK_Projects_ProjectCategories] FOREIGN KEY([CategoryID])
REFERENCES [dbo].[ProjectCategories] ([CategoryID])
GO
ALTER TABLE [dbo].[Projects] CHECK CONSTRAINT [FK_Projects_ProjectCategories]
GO
ALTER TABLE [dbo].[WorkReports]  WITH CHECK ADD  CONSTRAINT [FK_WorkReports_ProjectAssignments] FOREIGN KEY([AssignmentID])
REFERENCES [dbo].[ProjectAssignments] ([AssignmentID])
GO
ALTER TABLE [dbo].[WorkReports] CHECK CONSTRAINT [FK_WorkReports_ProjectAssignments]
GO
ALTER TABLE [dbo].[Invoices]  WITH CHECK ADD  CONSTRAINT [CK_Invoices_Amount] CHECK  (([InvoiceAmount]>(0)))
GO
ALTER TABLE [dbo].[Invoices] CHECK CONSTRAINT [CK_Invoices_Amount]
GO
ALTER TABLE [dbo].[Invoices]  WITH CHECK ADD  CONSTRAINT [CK_Invoices_Dates] CHECK  (([DueDate]>=[InvoiceDate]))
GO
ALTER TABLE [dbo].[Invoices] CHECK CONSTRAINT [CK_Invoices_Dates]
GO
ALTER TABLE [dbo].[Payments]  WITH CHECK ADD  CONSTRAINT [CK_Payments_Amount] CHECK  (([PaymentAmount]>(0)))
GO
ALTER TABLE [dbo].[Payments] CHECK CONSTRAINT [CK_Payments_Amount]
GO
ALTER TABLE [dbo].[Payroll]  WITH CHECK ADD  CONSTRAINT [CK_Payroll_Amount] CHECK  (([GrossAmount]>(0)))
GO
ALTER TABLE [dbo].[Payroll] CHECK CONSTRAINT [CK_Payroll_Amount]
GO
ALTER TABLE [dbo].[Payroll]  WITH CHECK ADD  CONSTRAINT [CK_Payroll_Month] CHECK  ((datepart(day,[PayrollMonth])=(1)))
GO
ALTER TABLE [dbo].[Payroll] CHECK CONSTRAINT [CK_Payroll_Month]
GO
ALTER TABLE [dbo].[ProjectAssignments]  WITH CHECK ADD  CONSTRAINT [CK_ProjectAssignments_Dates] CHECK  (([AssignedTo] IS NULL OR [AssignedTo]>=[AssignedFrom]))
GO
ALTER TABLE [dbo].[ProjectAssignments] CHECK CONSTRAINT [CK_ProjectAssignments_Dates]
GO
ALTER TABLE [dbo].[Projects]  WITH CHECK ADD  CONSTRAINT [CK_Projects_Dates] CHECK  (([EndDate] IS NULL OR [EndDate]>=[StartDate]))
GO
ALTER TABLE [dbo].[Projects] CHECK CONSTRAINT [CK_Projects_Dates]
GO
ALTER TABLE [dbo].[WorkReports]  WITH CHECK ADD  CONSTRAINT [CK_WorkReports_Hours] CHECK  (([HoursWorked]>(0) AND [HoursWorked]<=(24)))
GO
ALTER TABLE [dbo].[WorkReports] CHECK CONSTRAINT [CK_WorkReports_Hours]
GO
/****** Object:  StoredProcedure [dbo].[usp_GetProjectFinance]    Script Date: 08.12.2026 16:04:10 ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE   PROCEDURE [dbo].[usp_GetProjectFinance]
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
/****** Object:  Trigger [dbo].[TR_WorkReports_ValidateDates]    Script Date: 08.12.2026 16:04:10 ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO

CREATE   TRIGGER [dbo].[TR_WorkReports_ValidateDates]
ON [dbo].[WorkReports]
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
ALTER TABLE [dbo].[WorkReports] ENABLE TRIGGER [TR_WorkReports_ValidateDates]
GO
