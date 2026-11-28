-- ============================================================================
-- DrivingLicense Canonical Demo Database Rebuild & Seed Script
-- File: Others/DrivingLicense_Demo_Database.sql
-- Compatible with: Microsoft SQL Server 2022 & Azure SQL Database
-- Reference Planning Date: 2026-11-28 (All 9 Courses start >= 2026-12-06)
-- ============================================================================
--
-- !! DESTRUCTIVE OPERATION WARNING !!
--   - Executing this script PERMANENTLY DELETES all existing application tables
--     and records inside the target [DrivingLicense] database before recreating
--     all 21 tables and seeding fresh 2026-2027 demo data.
--   - NO AUTOMATIC BACKUP is performed by design.
--   - Preserves the database resource, SKU, logins, database users, and roles.
--
-- HOW TO EXECUTE:
--   1. Connect directly to database [DrivingLicense] on a single session.
--   2. Change @ConfirmRebuild from 0 to 1 below ONLY when ready to rebuild.
--   3. Execute the entire script in one run.
--   4. All drops, DDL, seed inserts, and integrity checks run inside ONE atomic
--      transaction (DemoRebuildTx with SET XACT_ABORT ON) and roll back cleanly
--      if any error or validation failure occurs.
--   5. Revert @ConfirmRebuild back to 0 afterward (never commit 1 to Git).
-- ============================================================================

SET NOCOUNT ON;
SET XACT_ABORT ON;

DECLARE @ConfirmRebuild BIT = 0; -- Change to 1 ONLY when intentionally rebuilding [DrivingLicense]
DECLARE @ActualDb SYSNAME = DB_NAME();

IF @ConfirmRebuild <> 1
BEGIN
    RAISERROR(N'[ABORT] @ConfirmRebuild is 0. Set @ConfirmRebuild = 1 to confirm destructive rebuild of [DrivingLicense].', 16, 1);
    SET NOEXEC ON;
END
ELSE IF @ActualDb <> N'DrivingLicense'
BEGIN
    RAISERROR(N'[ABORT] Connected to database [%s]. Expected [DrivingLicense]. Refusing to execute.', 16, 1, @ActualDb);
    SET NOEXEC ON;
END
ELSE
BEGIN
    BEGIN TRANSACTION DemoRebuildTx;
    PRINT CONCAT(N'[DEMO REBUILD] Preflight passed on database [', @ActualDb, N']. Outer transaction DemoRebuildTx opened.');
END;
GO

-- ============================================================================
-- PHASE 1: DROP ALL 21 APPLICATION TABLES (+ OPTIONAL __EFMigrationsHistory)
-- ============================================================================
IF @@TRANCOUNT = 0 OR XACT_STATE() <> 1
BEGIN
    RAISERROR(N'[ABORT] Outer DemoRebuildTx transaction is no longer active. Stopping immediately without committing.', 16, 1);
    SET NOEXEC ON;
    RETURN;
END;

BEGIN TRY
    DECLARE @AllowedTables TABLE (
        DropOrder INT NOT NULL,
        SchemaName SYSNAME NOT NULL,
        TableName SYSNAME NOT NULL
    );

    INSERT INTO @AllowedTables (DropOrder, SchemaName, TableName)
    VALUES
        (1,  N'dbo', N'StudentAnswer'),
        (2,  N'dbo', N'Test'),
        (3,  N'dbo', N'Lesson'),
        (4,  N'dbo', N'ClassStudent'),
        (5,  N'dbo', N'FeedBack'),
        (6,  N'dbo', N'Invoice'),
        (7,  N'dbo', N'Exam'),
        (8,  N'dbo', N'Question'),
        (9,  N'dbo', N'Image'),
        (10, N'dbo', N'Class'),
        (11, N'dbo', N'Student'),
        (12, N'dbo', N'News'),
        (13, N'dbo', N'Staff'),
        (14, N'dbo', N'Mentor'),
        (15, N'dbo', N'Member'),
        (16, N'dbo', N'CourseDetails'),
        (17, N'dbo', N'CourseContent'),
        (18, N'dbo', N'Curriculum'),
        (19, N'dbo', N'Course'),
        (20, N'dbo', N'User'),
        (21, N'dbo', N'Role'),
        (22, N'dbo', N'__EFMigrationsHistory');

    IF EXISTS (
        SELECT 1
        FROM sys.tables AS t
        INNER JOIN sys.schemas AS s ON s.schema_id = t.schema_id
        WHERE t.is_ms_shipped = 0
          AND NOT EXISTS (
              SELECT 1 FROM @AllowedTables AS a
              WHERE a.SchemaName = s.name AND a.TableName = t.name
          )
    )
    BEGIN
        RAISERROR(N'[ABORT] Unexpected non-application user tables detected in [DrivingLicense]. Rolling back.', 16, 1);
    END;

    DECLARE @DropFkSql NVARCHAR(MAX) = N'';
    SELECT @DropFkSql += N'ALTER TABLE '
        + QUOTENAME(ps.name) + N'.' + QUOTENAME(pt.name)
        + N' DROP CONSTRAINT ' + QUOTENAME(fk.name) + N';' + CHAR(10)
    FROM sys.foreign_keys AS fk
    INNER JOIN sys.tables AS pt ON pt.object_id = fk.parent_object_id
    INNER JOIN sys.schemas AS ps ON ps.schema_id = pt.schema_id
    INNER JOIN sys.tables AS rt ON rt.object_id = fk.referenced_object_id
    INNER JOIN sys.schemas AS rs ON rs.schema_id = rt.schema_id
    WHERE EXISTS (
        SELECT 1 FROM @AllowedTables AS a
        WHERE (a.SchemaName = ps.name AND a.TableName = pt.name)
           OR (a.SchemaName = rs.name AND a.TableName = rt.name)
    );

    IF LEN(@DropFkSql) > 0
        EXEC sys.sp_executesql @DropFkSql;

    DECLARE @DropTableSql NVARCHAR(MAX) = N'';
    SELECT @DropTableSql += N'DROP TABLE '
        + QUOTENAME(s.name) + N'.' + QUOTENAME(t.name) + N';' + CHAR(10)
    FROM sys.tables AS t
    INNER JOIN sys.schemas AS s ON s.schema_id = t.schema_id
    INNER JOIN @AllowedTables AS a ON a.SchemaName = s.name AND a.TableName = t.name
    ORDER BY a.DropOrder;

    IF LEN(@DropTableSql) > 0
        EXEC sys.sp_executesql @DropTableSql;

    PRINT N'[DEMO REBUILD] Phase 1 complete (uncommitted): old application tables dropped.';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0
        ROLLBACK TRANSACTION;
    SET NOEXEC ON;
    THROW;
END CATCH;
GO

-- ============================================================================
-- PHASE 2: RECREATE ALL 21 APPLICATION TABLES (ONE ATOMIC BATCH)
-- ============================================================================
IF @@TRANCOUNT = 0 OR XACT_STATE() <> 1
BEGIN
    RAISERROR(N'[ABORT] Outer DemoRebuildTx transaction is no longer active. Stopping immediately without committing.', 16, 1);
    SET NOEXEC ON;
    RETURN;
END;

BEGIN TRY
CREATE TABLE [dbo].[Role](
  [roleID] INT IDENTITY(1,1) NOT NULL,
  [roleName] NVARCHAR(50) NULL,
  CONSTRAINT [PK_Role] PRIMARY KEY CLUSTERED
  (
    [roleID] ASC
  )WITH (PAD_INDEX  = OFF, STATISTICS_NORECOMPUTE  = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS  = ON, ALLOW_PAGE_LOCKS  = ON) ON [PRIMARY]
)ON [PRIMARY]

/* Added data */
CREATE TABLE [dbo].[User](
  [userID] INT IDENTITY(1,1) NOT NULL,
  [username] NVARCHAR(50) NULL,
  [fullName] NVARCHAR(50) NULL,
  [password] NVARCHAR(50) NULL,
  [phone] NVARCHAR(10) NULL,
  [email] NVARCHAR(50) NULL,
  [createTime] DATETIME NULL,
  [status] BIT NULL,
  [roleID] INT NOT NULL,
  CONSTRAINT [PK_User] PRIMARY KEY CLUSTERED
  (
    [userID] ASC
  )WITH (PAD_INDEX  = OFF, STATISTICS_NORECOMPUTE  = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS  = ON, ALLOW_PAGE_LOCKS  = ON) ON [PRIMARY],
  CONSTRAINT [FK_User_Role] FOREIGN KEY ([roleID]) REFERENCES [dbo].[Role] ([roleID])
)ON [PRIMARY]

/* Added data */
CREATE TABLE [dbo].[Course](
  [courseID] NVARCHAR(10) NOT NULL,
  [name] NVARCHAR(500) NULL,
  [startDate] DATE NULL,
  [endDate] DATE NULL,
  [numberOfStudents] INT NULL,
  [limitStudent] INT NULL,
  [courseFee] DECIMAL(11,2) NULL DEFAULT 22500000.00,
  [PassTheoryLs] DECIMAL(5,2) NULL DEFAULT 80.00,
  [PassKm] INT NULL DEFAULT 810,
  [createTime] DATETIME NULL,
  [courseMonth] INT NULL,
  [courseYear] INT NULL,
  [status] BIT NULL,
  CONSTRAINT [PK_Course] PRIMARY KEY CLUSTERED
  (
    [courseID] ASC
  )WITH (PAD_INDEX  = OFF, STATISTICS_NORECOMPUTE  = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS  = ON, ALLOW_PAGE_LOCKS  = ON) ON [PRIMARY]
)ON [PRIMARY]

CREATE TABLE [dbo].[CourseContent](
	[courseContentId] INT IDENTITY(1,1) NOT NULL,
	[courseContent] NVARCHAR(MAX) NULL,
	[status] BIT NULL,
	CONSTRAINT [PK_CourseContent] PRIMARY KEY CLUSTERED
  (
    [courseContentId] ASC
  )WITH (PAD_INDEX  = OFF, STATISTICS_NORECOMPUTE  = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS  = ON, ALLOW_PAGE_LOCKS  = ON) ON [PRIMARY]
)ON [PRIMARY]

/* Added data */
CREATE TABLE [dbo].[CourseDetails](
	[courseDetailsID] INT IDENTITY(1,1) NOT NULL,
	[courseContent] NVARCHAR(500) NULL,
	[courseTimeStart] DATETIME NULL,
	[courseTimeEnd] DATETIME NULL,
	[courseID] NVARCHAR(10) NOT NULL,
	[status] BIT NULL,
	CONSTRAINT [PK_CourseDetails] PRIMARY KEY CLUSTERED
  (
    [courseDetailsID] ASC
  )WITH (PAD_INDEX  = OFF, STATISTICS_NORECOMPUTE  = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS  = ON, ALLOW_PAGE_LOCKS  = ON) ON [PRIMARY],
		CONSTRAINT [FK_CourseDetails_Course] FOREIGN KEY ([courseID]) REFERENCES [dbo].[Course] ([courseID])
)ON [PRIMARY]

/* Added data */
CREATE TABLE [dbo].[Member](
  [memberID] INT IDENTITY(1,1) NOT NULL,
  [dob] DATE NULL,
  [gender] NVARCHAR(6) NULL,
  [nationality] NVARCHAR(50) NULL,
  [nation] NVARCHAR(50) NULL,
  [temporaryAddress] NVARCHAR(50) NULL,
  [residenceAddress] NVARCHAR(255) NULL,
  [identityCardNumber] NVARCHAR(20) NULL,
  [passport] NVARCHAR(20) NULL,
  [cardProvidedDate] DATE NULL,
  [cardProvidedLocation] NVARCHAR(255) NULL,
  [drivingLicenseNumber] NVARCHAR(20) NULL,
  [drivingLicenseTier] NVARCHAR(50) NULL,
  [drivingLicenseProvider] NVARCHAR(255) NULL,
  [drivingLicenseProvidedDate] DATE NULL,
  [drivingTestTier] NVARCHAR(5) NULL,
  [integratedDrivingLicense] BIT NULL,
  [revokedDrivingLicense] BIT NULL,
  [relatedDocument] NVARCHAR(255) NULL,
  [registrationDate] DATE NULL,
  [isPaid] BIT NULL,
  [courseID] NVARCHAR(10) NULL,
  [userID] INT NOT NULL,
  CONSTRAINT [PK_Member] PRIMARY KEY CLUSTERED
  (
    [memberID] ASC
  )WITH (PAD_INDEX  = OFF, STATISTICS_NORECOMPUTE  = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS  = ON, ALLOW_PAGE_LOCKS  = ON) ON [PRIMARY],
  CONSTRAINT [FK_Member_User] FOREIGN KEY ([userID]) REFERENCES [dbo].[User] ([userID]),
  CONSTRAINT [UC_Member_User] UNIQUE ([userID]),
  CONSTRAINT [UC_IdentityCardNumber] UNIQUE ([IdentityCardNumber]),
  CONSTRAINT [FK_Member_Course] FOREIGN KEY ([courseID]) REFERENCES [dbo].[Course]([courseID])
)ON [PRIMARY]

/* Added data */
CREATE TABLE [dbo].[Mentor](
  [mentorID] INT IDENTITY(1,1) NOT NULL,
  [userID] INT NOT NULL,
  [residenceAddress] NVARCHAR(255) NULL,
  [isTeachingTheory] BIT NULL,
  [isTeachingPractice] BIT NULL,
  [currentCourse] NVARCHAR(10) NULL,
  CONSTRAINT [PK_Mentor] PRIMARY KEY CLUSTERED
  (
    [mentorID] ASC
  )WITH (PAD_INDEX  = OFF, STATISTICS_NORECOMPUTE  = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS  = ON, ALLOW_PAGE_LOCKS  = ON) ON [PRIMARY],
  CONSTRAINT [FK_Mentor_User] FOREIGN KEY ([userID]) REFERENCES [dbo].[User] ([userID]),
  CONSTRAINT [UC_Mentor_User] UNIQUE ([userID])
)ON [PRIMARY]

/* Added data */
CREATE TABLE [dbo].[Staff](
  [staffID] INT IDENTITY(1,1) NOT NULL,
  [userID] INT NOT NULL,
  CONSTRAINT [PK_Staff] PRIMARY KEY CLUSTERED
  (
    [staffID] ASC
  )WITH (PAD_INDEX  = OFF, STATISTICS_NORECOMPUTE  = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS  = ON, ALLOW_PAGE_LOCKS  = ON) ON [PRIMARY],
  CONSTRAINT [FK_Staff_User] FOREIGN KEY ([userID]) REFERENCES [dbo].[User] ([userID]),
  CONSTRAINT [UC_Staff_User] UNIQUE ([userID])
)ON [PRIMARY]

/* Added data */
CREATE TABLE [dbo].[News](
  [newsID] INT IDENTITY(1,1) NOT NULL,
  [title] NVARCHAR(500) NULL,
  [description] NVARCHAR(500) NULL,
  [content] NVARCHAR(MAX) NULL,
  [createdTime] DATETIME NULL,
  [status] BIT NULL,
  [staffID] INT NOT NULL,
  CONSTRAINT [PK_News] PRIMARY KEY CLUSTERED
  (
    [newsID] ASC
  )WITH (PAD_INDEX  = OFF, STATISTICS_NORECOMPUTE  = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS  = ON, ALLOW_PAGE_LOCKS  = ON) ON [PRIMARY],
  CONSTRAINT [FK_News_Staff] FOREIGN KEY ([staffID]) REFERENCES [dbo].[Staff] ([staffID])
)ON [PRIMARY]

CREATE TABLE [dbo].[Student](
  [studentID] VARCHAR(10) NOT NULL,
  [memberID] INT NOT NULL,
  [courseID] NVARCHAR(10) NOT NULL,
  [totalKm] INT NULL,
  [totalHour] INT NULL,
  [pass] BIT NULL,
  CONSTRAINT [PK_Student] PRIMARY KEY CLUSTERED
  (
    [studentID] ASC
  )WITH (PAD_INDEX  = OFF, STATISTICS_NORECOMPUTE  = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS  = ON, ALLOW_PAGE_LOCKS  = ON) ON [PRIMARY],
  CONSTRAINT [FK_Student_Member] FOREIGN KEY ([memberID]) REFERENCES [dbo].[Member] ([memberID]),
  CONSTRAINT [FK_Student_Course] FOREIGN KEY ([courseID]) REFERENCES [dbo].[Course] ([courseID])
)ON [PRIMARY]

/* Theory type 0, Practice type 1*/
CREATE TABLE [dbo].[Class](
  [classID] INT IDENTITY(1,1) NOT NULL,
  [mentorID] INT NULL,
  [courseID] NVARCHAR(10) NOT NULL,
  [isTheoryClass] BIT NULL,
  [dayOfWeek] INT NULL,
  [limitStudent] INT NULL,
  [shift] NVARCHAR(MAX) NULL,
  [status] BIT NULL,
  CONSTRAINT [PK_Class] PRIMARY KEY CLUSTERED
  (
    [classID] ASC
  )WITH (PAD_INDEX  = OFF, STATISTICS_NORECOMPUTE  = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS  = ON, ALLOW_PAGE_LOCKS  = ON) ON [PRIMARY],
  CONSTRAINT [FK_Class_Mentor] FOREIGN KEY ([mentorID]) REFERENCES [dbo].[Mentor] ([mentorID]),
  CONSTRAINT [FK_Class_Course] FOREIGN KEY ([courseID]) REFERENCES [dbo].[Course] ([courseID])
)ON [PRIMARY]

CREATE TABLE [dbo].[Image](
  [imageID] INT IDENTITY(1,1) NOT NULL,
  [name] NVARCHAR(255) NULL,
  [description] NVARCHAR(MAX) NULL,
  [studentID] VARCHAR(10) NOT NULL,
  CONSTRAINT [PK_Image] PRIMARY KEY CLUSTERED
  (
    [imageID] ASC
  )WITH (PAD_INDEX  = OFF, STATISTICS_NORECOMPUTE  = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS  = ON, ALLOW_PAGE_LOCKS  = ON) ON [PRIMARY],
  CONSTRAINT [FK_Image_Student] FOREIGN KEY ([studentID]) REFERENCES [dbo].[Student] ([studentID])
)ON [PRIMARY]

CREATE TABLE [dbo].[Question](
  [questionID] INT IDENTITY(1,1) NOT NULL,
  [content] NVARCHAR(MAX) NULL,
  [image] VARCHAR(MAX) NULL,
  [keyQuestion] BIT NULL,
  [correctAnswer] INT NULL,
  [staffID] INT NOT NULL,
  [status] BIT NULL,
  CONSTRAINT [PK_Question] PRIMARY KEY CLUSTERED
  (
    [questionID] ASC
  )WITH (PAD_INDEX  = OFF, STATISTICS_NORECOMPUTE  = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS  = ON, ALLOW_PAGE_LOCKS  = ON) ON [PRIMARY],
  CONSTRAINT [FK_Question_Staff] FOREIGN KEY ([staffID]) REFERENCES [dbo].[Staff] ([staffID])
)ON [PRIMARY]

CREATE TABLE [dbo].[Exam](
  [examID] INT IDENTITY(1,1) NOT NULL,
  [staffID] INT NOT NULL,
  [courseID] NVARCHAR(10) NOT NULL,
  [examName] NVARCHAR(MAX) NULL,
  [examTime] DATETIME NULL,
  [description] NVARCHAR(MAX) NULL,
  [duration] INT NULL,
  [limitQuestion] INT NULL,
  [limitKeyQuestion] INT NULL,
  [minimumCorrectAnswer] SMALLINT NULL,
  [createdTime] DATETIME NULL,
  [status] BIT NULL,
  CONSTRAINT [PK_Exam] PRIMARY KEY CLUSTERED
  (
    [examID] ASC
  )WITH (PAD_INDEX  = OFF, STATISTICS_NORECOMPUTE  = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS  = ON, ALLOW_PAGE_LOCKS  = ON) ON [PRIMARY],
  CONSTRAINT [FK_Exam_Course] FOREIGN KEY ([courseID]) REFERENCES [dbo].[Course] ([courseID]),
  CONSTRAINT [FK_Exam_Staff] FOREIGN KEY ([staffID]) REFERENCES [dbo].[Staff] ([staffID])
)ON [PRIMARY]

CREATE TABLE [dbo].[ClassStudent](
  [classStudentID] INT IDENTITY(1,1) NOT NULL,
  [classID] INT NOT NULL,
  [studentID] VARCHAR(10) NOT NULL,
  [status] BIT NULL,
  CONSTRAINT [PK_ClassStudent] PRIMARY KEY CLUSTERED
  (
    [classStudentID] ASC
  )WITH (PAD_INDEX  = OFF, STATISTICS_NORECOMPUTE  = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS  = ON, ALLOW_PAGE_LOCKS  = ON) ON [PRIMARY],
  CONSTRAINT [FK_ClassStudent_Class] FOREIGN KEY ([classID]) REFERENCES [dbo].[Class] ([classID]),
  CONSTRAINT [FK_ClassStudent_Student] FOREIGN KEY ([studentID]) REFERENCES [dbo].[Student] ([studentID])
)ON [PRIMARY]

CREATE TABLE [dbo].[FeedBack](
	[feedBackId] INT IDENTITY(1,1) NOT NULL,
	[classStudentID] INT NOT NULL,
	[comment] NVARCHAR(255) NULL,
	[feedBackTime] DATE NULL,
	[status] BIT NOT NULL,
	CONSTRAINT [PK_FeedBack] PRIMARY KEY CLUSTERED
   (
   [feedBackId] ASC
  )WITH (PAD_INDEX  = OFF, STATISTICS_NORECOMPUTE  = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS  = ON, ALLOW_PAGE_LOCKS  = ON) ON [PRIMARY],
  CONSTRAINT [FK_FeedBack_ClassStudent] FOREIGN KEY ([classStudentID]) REFERENCES [dbo].[ClassStudent] ([classStudentID])
)ON [PRIMARY]


CREATE TABLE [dbo].[Curriculum](
  [curriculumID] INT IDENTITY(1,1) NOT NULL,
  [content] NVARCHAR(MAX) NULL,
  [createTime] DATE NULL,
  [isTheory] BIT NULL,
  CONSTRAINT [PK_Curriculum] PRIMARY KEY CLUSTERED
  (
    [curriculumID] ASC
  )WITH (PAD_INDEX  = OFF, STATISTICS_NORECOMPUTE  = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS  = ON, ALLOW_PAGE_LOCKS  = ON) ON [PRIMARY]
)ON [PRIMARY]

CREATE TABLE [dbo].[Lesson](
  [lessonID] INT IDENTITY(1,1) NOT NULL,
  [classStudentID] INT NOT NULL,
  [lessonContent] NVARCHAR(500) NULL,
  [date] DATE NULL,
  [location] NVARCHAR(255) NULL,
  [isNight] BIT NULL,
  [hours] FLOAT NULL,
  [kilometers] FLOAT NULL,
  [attendance] BIT NULL,
  CONSTRAINT [PK_Lesson] PRIMARY KEY CLUSTERED
  (
    [lessonID] ASC
  )WITH (PAD_INDEX  = OFF, STATISTICS_NORECOMPUTE  = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS  = ON, ALLOW_PAGE_LOCKS  = ON) ON [PRIMARY],
  CONSTRAINT [FK_Lesson_ClassStudent] FOREIGN KEY ([classStudentID]) REFERENCES [dbo].[ClassStudent] ([classStudentID])
)ON [PRIMARY]

CREATE TABLE [dbo].[Test](
  [testID] INT IDENTITY(1,1) NOT NULL,
  [studentID] VARCHAR(10) NOT NULL,
  [examID] INT NOT NULL,
  [score] SMALLINT NULL,
  [pass] BIT NULL,
  [createTime] DATETIME NULL,
  CONSTRAINT [PK_Test] PRIMARY KEY CLUSTERED
  (
    [testID] ASC
  )WITH (PAD_INDEX  = OFF, STATISTICS_NORECOMPUTE  = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS  = ON, ALLOW_PAGE_LOCKS  = ON) ON [PRIMARY],
  CONSTRAINT [FK_Test_Student] FOREIGN KEY ([studentID]) REFERENCES [dbo].[Student] ([studentID]),
  CONSTRAINT [FK_Test_Exam] FOREIGN KEY ([examID]) REFERENCES [dbo].[Exam] ([examID])
)ON [PRIMARY]

CREATE TABLE [dbo].[StudentAnswer](
  [studentAnswerID] INT IDENTITY(1,1) NOT NULL,
  [testID] INT NOT NULL,
  [questionID] INT NOT NULL,
  [optionID] TINYINT NULL,
  [isCorrect] BIT NULL,
  CONSTRAINT [PK_StudentAnswer] PRIMARY KEY CLUSTERED
  (
    [studentAnswerID] ASC
  )WITH (PAD_INDEX  = OFF, STATISTICS_NORECOMPUTE  = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS  = ON, ALLOW_PAGE_LOCKS  = ON) ON [PRIMARY],
  CONSTRAINT [FK_StudentAnswer_Test] FOREIGN KEY ([testID]) REFERENCES [dbo].[Test] ([testID]),
  CONSTRAINT [FK_StudentAnswer_Question] FOREIGN KEY ([questionID]) REFERENCES [dbo].[Question] ([questionID])
)ON [PRIMARY]

CREATE TABLE [dbo].[Invoice](
  [invoiceID] INT IDENTITY(1,1) NOT NULL,
  [staffID] INT NOT NULL,
  [memberID] INT NOT NULL,
  [courseID] NVARCHAR(10) NOT NULL,
  [invoiceTime] DATETIME NULL,
  [amountPaid] DECIMAL(11,2) NULL DEFAULT 22500000.00,
  [amountInWords] NVARCHAR(255) NULL,
  CONSTRAINT [PK_Invoice] PRIMARY KEY CLUSTERED
  (
    [invoiceID] ASC
  )WITH (PAD_INDEX  = OFF, STATISTICS_NORECOMPUTE  = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS  = ON, ALLOW_PAGE_LOCKS  = ON) ON [PRIMARY],
  CONSTRAINT [FK_Invoice_Staff] FOREIGN KEY ([staffID]) REFERENCES [dbo].[Staff] ([staffID]),
  CONSTRAINT [FK_Invoice_Member] FOREIGN KEY ([memberID]) REFERENCES [dbo].[Member] ([memberID]),
  CONSTRAINT [FK_Invoice_Course] FOREIGN KEY ([courseID]) REFERENCES [dbo].[Course] ([courseID])
)ON [PRIMARY]
    PRINT N'[DEMO REBUILD] Phase 2 complete (uncommitted): all 21 tables created.';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0
        ROLLBACK TRANSACTION;
    SET NOEXEC ON;
    THROW;
END CATCH;
GO

-- ============================================================================
-- PHASE 3A: SEED REFERENCE & FUTURE-DATED DEMO DATA (ONE ATOMIC BATCH)
-- ============================================================================
IF @@TRANCOUNT = 0 OR XACT_STATE() <> 1
BEGIN
    RAISERROR(N'[ABORT] Outer DemoRebuildTx transaction is no longer active. Stopping immediately without committing.', 16, 1);
    SET NOEXEC ON;
    RETURN;
END;

BEGIN TRY
/*-- Add data: Role -- 16/10/2023/ ---*/
SET IDENTITY_INSERT [dbo].[Role] ON

INSERT [dbo].[Role] ([roleID], [roleName]) VALUES (1, 'Administrator');

INSERT [dbo].[Role] ([roleID], [roleName]) VALUES (2, 'Staff');

INSERT [dbo].[Role] ([roleID], [roleName]) VALUES (3, 'Mentor');

INSERT [dbo].[Role] ([roleID], [roleName]) VALUES (4, 'Member');

SET IDENTITY_INSERT [dbo].[Role] OFF

/*-- Add data: User -- 16/10/2023/ ---*/
SET IDENTITY_INSERT [dbo].[User] ON

INSERT [dbo].[User] ([userID], [userName], [fullName], [password], [email], [phone], [createTime], [roleID], [status])
	VALUES (1, N'demo_admin_1', N'Quản Trị Viên Demo 1', N'Demo@123456', N'demo_admin_1@example.com', N'0900000001', '2023-10-16', 1, 1)

INSERT [dbo].[User] ([userID], [userName], [fullName], [password], [email], [phone], [createTime], [roleID], [status])
	VALUES (2, N'demo_member_1', N'Học Viên Demo 1', N'Demo@123456', N'demo_member_1@example.com', N'0900000002', '2023-10-16', 4, 1)

INSERT [dbo].[User] ([userID], [userName], [fullName], [password], [email], [phone], [createTime], [roleID], [status])
	VALUES (3, N'demo_member_2', N'Học Viên Demo 2', N'Demo@123456', N'demo_member_2@example.com', N'0900000003', '2023-10-16', 4, 1)

INSERT [dbo].[User] ([userID], [userName], [fullName], [password], [email], [phone], [createTime], [roleID], [status])
	VALUES (4, N'demo_member_3', N'Học Viên Demo 3', N'Demo@123456', N'demo_member_3@example.com', N'0900000004', '2023-10-16', 4, 1)

INSERT [dbo].[User] ([userID], [userName], [fullName], [password], [email], [phone], [createTime], [roleID], [status])
	VALUES (5, N'demo_member_4', N'Học Viên Demo 4', N'Demo@123456', N'demo_member_4@example.com', N'0900000005', '2023-10-16', 4, 1)

INSERT [dbo].[User] ([userID], [userName], [fullName], [password], [email], [phone], [createTime], [roleID], [status])
	VALUES (6, N'demo_member_5', N'Học Viên Demo 5', N'Demo@123456', N'demo_member_5@example.com', N'0900000006', '2023-10-16', 4, 1)

INSERT [dbo].[User] ([userID], [userName], [fullName], [password], [email], [phone], [createTime], [roleID], [status])
	VALUES (7, N'demo_member_6', N'Học Viên Demo 6', N'Demo@123456', N'demo_member_6@example.com', N'0900000007', '2023-10-16', 4, 1)

INSERT [dbo].[User] ([userID], [userName], [fullName], [password], [email], [phone], [createTime], [roleID], [status])
	VALUES (8, N'demo_member_7', N'Học Viên Demo 7', N'Demo@123456', N'demo_member_7@example.com', N'0900000008', '2023-10-16', 4, 1)

INSERT [dbo].[User] ([userID], [userName], [fullName], [password], [email], [phone], [createTime], [roleID], [status])
	VALUES (9, N'demo_member_8', N'Học Viên Demo 8', N'Demo@123456', N'demo_member_8@example.com', N'0900000009', '2023-10-16', 4, 1)

INSERT [dbo].[User] ([userID], [userName], [fullName], [password], [email], [phone], [createTime], [roleID], [status])
	VALUES (10, N'demo_member_9', N'Học Viên Demo 9', N'Demo@123456', N'demo_member_9@example.com', N'0900000010', '2023-10-16', 4, 1)

INSERT [dbo].[User] ([userID], [userName], [fullName], [password], [email], [phone], [createTime], [roleID], [status])
	VALUES (11, N'demo_member_10', N'Học Viên Demo 10', N'Demo@123456', N'demo_member_10@example.com', N'0900000011', '2023-10-16', 4, 1)

INSERT [dbo].[User] ([userID], [userName], [fullName], [password], [email], [phone], [createTime], [roleID], [status])
	VALUES (12, N'demo_member_11', N'Học Viên Demo 11', N'Demo@123456', N'demo_member_11@example.com', N'0900000012', '2023-10-16', 4, 1)

INSERT [dbo].[User] ([userID], [userName], [fullName], [password], [email], [phone], [createTime], [roleID], [status])
	VALUES (13, N'demo_member_12', N'Học Viên Demo 12', N'Demo@123456', N'demo_member_12@example.com', N'0900000013', '2023-10-16', 4, 1)

INSERT [dbo].[User] ([userID], [userName], [fullName], [password], [email], [phone], [createTime], [roleID], [status])
	VALUES (14, N'demo_member_13', N'Học Viên Demo 13', N'Demo@123456', N'demo_member_13@example.com', N'0900000014', '2023-10-16', 4, 1)

INSERT [dbo].[User] ([userID], [userName], [fullName], [password], [email], [phone], [createTime], [roleID], [status])
	VALUES (15, N'demo_member_14', N'Học Viên Demo 14', N'Demo@123456', N'demo_member_14@example.com', N'0900000015', '2023-10-16', 4, 1)

INSERT [dbo].[User] ([userID], [userName], [fullName], [password], [email], [phone], [createTime], [roleID], [status])
	VALUES (16, N'demo_member_15', N'Học Viên Demo 15', N'Demo@123456', N'demo_member_15@example.com', N'0900000016', '2023-10-16', 4, 1)

INSERT [dbo].[User] ([userID], [userName], [fullName], [password], [email], [phone], [createTime], [roleID], [status])
	VALUES (17, N'demo_member_16', N'Học Viên Demo 16', N'Demo@123456', N'demo_member_16@example.com', N'0900000017', '2023-10-16', 4, 1)

INSERT [dbo].[User] ([userID], [userName], [fullName], [password], [email], [phone], [createTime], [roleID], [status])
	VALUES (18, N'demo_member_17', N'Học Viên Demo 17', N'Demo@123456', N'demo_member_17@example.com', N'0900000018', '2023-10-16', 4, 1)

INSERT [dbo].[User] ([userID], [userName], [fullName], [password], [email], [phone], [createTime], [roleID], [status])
	VALUES (19, N'demo_member_18', N'Học Viên Demo 18', N'Demo@123456', N'demo_member_18@example.com', N'0900000019', '2023-10-16', 4, 1)

INSERT [dbo].[User] ([userID], [userName], [fullName], [password], [email], [phone], [createTime], [roleID], [status])
	VALUES (20, N'demo_member_19', N'Học Viên Demo 19', N'Demo@123456', N'demo_member_19@example.com', N'0900000020', '2023-10-16', 4, 1)

INSERT [dbo].[User] ([userID], [userName], [fullName], [password], [email], [phone], [createTime], [roleID], [status])
	VALUES (21, N'demo_member_20', N'Học Viên Demo 20', N'Demo@123456', N'demo_member_20@example.com', N'0900000021', '2023-10-16', 4, 1)

INSERT [dbo].[User] ([userID], [userName], [fullName], [password], [email], [phone], [createTime], [roleID], [status])
	VALUES (22, N'demo_member_21', N'Học Viên Demo 21', N'Demo@123456', N'demo_member_21@example.com', N'0900000022', '2023-10-16', 4, 1)

INSERT [dbo].[User] ([userID], [userName], [fullName], [password], [email], [phone], [createTime], [roleID], [status])
	VALUES (23, N'demo_member_22', N'Học Viên Demo 22', N'Demo@123456', N'demo_member_22@example.com', N'0900000023', '2023-10-16', 4, 1)

INSERT [dbo].[User] ([userID], [userName], [fullName], [password], [email], [phone], [createTime], [roleID], [status])
	VALUES (24, N'demo_member_23', N'Học Viên Demo 23', N'Demo@123456', N'demo_member_23@example.com', N'0900000024', '2023-10-16', 4, 1)

INSERT [dbo].[User] ([userID], [userName], [fullName], [password], [email], [phone], [createTime], [roleID], [status])
	VALUES (25, N'demo_member_24', N'Học Viên Demo 24', N'Demo@123456', N'demo_member_24@example.com', N'0900000025', '2023-10-16', 4, 1)

INSERT [dbo].[User] ([userID], [userName], [fullName], [password], [email], [phone], [createTime], [roleID], [status])
	VALUES (26, N'demo_member_25', N'Học Viên Demo 25', N'Demo@123456', N'demo_member_25@example.com', N'0900000026', '2023-10-16', 4, 1)

INSERT [dbo].[User] ([userID], [userName], [fullName], [password], [email], [phone], [createTime], [roleID], [status])
	VALUES (27, N'demo_mentor_1', N'Giảng Viên Demo 1', N'Demo@123456', N'demo_mentor_1@example.com', N'0900000027', '2023-10-16', 3, 1)

INSERT [dbo].[User] ([userID], [userName], [fullName], [password], [email], [phone], [createTime], [roleID], [status])
	VALUES (28, N'demo_mentor_2', N'Giảng Viên Demo 2', N'Demo@123456', N'demo_mentor_2@example.com', N'0900000028', '2023-10-16', 3, 1)

INSERT [dbo].[User] ([userID], [userName], [fullName], [password], [email], [phone], [createTime], [roleID], [status])
	VALUES (29, N'demo_mentor_3', N'Giảng Viên Demo 3', N'Demo@123456', N'demo_mentor_3@example.com', N'0900000029', '2023-10-16', 3, 1)

INSERT [dbo].[User] ([userID], [userName], [fullName], [password], [email], [phone], [createTime], [roleID], [status])
	VALUES (30, N'demo_mentor_4', N'Giảng Viên Demo 4', N'Demo@123456', N'demo_mentor_4@example.com', N'0900000030', '2023-10-16', 3, 1)

INSERT [dbo].[User] ([userID], [userName], [fullName], [password], [email], [phone], [createTime], [roleID], [status])
	VALUES (31, N'demo_mentor_5', N'Giảng Viên Demo 5', N'Demo@123456', N'demo_mentor_5@example.com', N'0900000031', '2023-10-16', 3, 1)

INSERT [dbo].[User] ([userID], [userName], [fullName], [password], [email], [phone], [createTime], [roleID], [status])
	VALUES (32, N'demo_staff_1', N'Nhân Viên Demo 1', N'Demo@123456', N'demo_staff_1@example.com', N'0900000032', '2023-10-16', 2, 1)

INSERT [dbo].[User] ([userID], [userName], [fullName], [password], [email], [phone], [createTime], [roleID], [status])
	VALUES (33, N'demo_staff_2', N'Nhân Viên Demo 2', N'Demo@123456', N'demo_staff_2@example.com', N'0900000033', '2023-10-16', 2, 1)

INSERT [dbo].[User] ([userID], [userName], [fullName], [password], [email], [phone], [createTime], [roleID], [status])
	VALUES (34, N'demo_staff_3', N'Nhân Viên Demo 3', N'Demo@123456', N'demo_staff_3@example.com', N'0900000034', '2023-10-16', 2, 1)

INSERT [dbo].[User] ([userID], [userName], [fullName], [password], [email], [phone], [createTime], [roleID], [status])
	VALUES (35, N'demo_staff_4', N'Nhân Viên Demo 4', N'Demo@123456', N'demo_staff_4@example.com', N'0900000035', '2023-10-16', 2, 1)

INSERT [dbo].[User] ([userID], [userName], [fullName], [password], [email], [phone], [createTime], [roleID], [status])
	VALUES (36, N'demo_staff_5', N'Nhân Viên Demo 5', N'Demo@123456', N'demo_staff_5@example.com', N'0900000036', '2023-10-16', 2, 1)

INSERT [dbo].[User] ([userID], [userName], [fullName], [password], [email], [phone], [createTime], [roleID], [status])
	VALUES (37, N'demo_member_26', N'Học Viên Demo 26', N'Demo@123456', N'demo_member_26@example.com', N'0900000037', '2023-10-16', 4, 1)

INSERT [dbo].[User] ([userID], [userName], [fullName], [password], [email], [phone], [createTime], [roleID], [status])
	VALUES (38, N'demo_member_27', N'Học Viên Demo 27', N'Demo@123456', N'demo_member_27@example.com', N'0900000038', '2023-10-16', 4, 1)

SET IDENTITY_INSERT [dbo].[User] OFF

/*-- Add data: Course (All 9 future-dated >= 2026-12-06) --*/
INSERT [dbo].[Course] ([courseID], [name], [startDate], [endDate], [numberOfStudents], [limitStudent], [createTime], [courseMonth], [courseYear], [status])
    VALUES (N'1201B2', N'230B2', '2026-12-06', '2027-03-06', 5, 25, '2026-11-28', 12, 2026, 1);
INSERT [dbo].[Course] ([courseID], [name], [startDate], [endDate], [numberOfStudents], [limitStudent], [createTime], [courseMonth], [courseYear], [status])
    VALUES (N'1202B2', N'231B2', '2026-12-16', '2027-03-16', 0, 25, '2026-11-28', 12, 2026, 1);
INSERT [dbo].[Course] ([courseID], [name], [startDate], [endDate], [numberOfStudents], [limitStudent], [createTime], [courseMonth], [courseYear], [status])
    VALUES (N'1203B2', N'232B2', '2026-12-26', '2027-03-26', 0, 25, '2026-11-28', 12, 2026, 1);
INSERT [dbo].[Course] ([courseID], [name], [startDate], [endDate], [numberOfStudents], [limitStudent], [createTime], [courseMonth], [courseYear], [status])
    VALUES (N'0101B2', N'233B2', '2027-01-06', '2027-04-06', 0, 25, '2026-11-28', 1, 2027, 1);
INSERT [dbo].[Course] ([courseID], [name], [startDate], [endDate], [numberOfStudents], [limitStudent], [createTime], [courseMonth], [courseYear], [status])
    VALUES (N'0102B2', N'234B2', '2027-01-16', '2027-04-16', 0, 25, '2026-11-28', 1, 2027, 1);
INSERT [dbo].[Course] ([courseID], [name], [startDate], [endDate], [numberOfStudents], [limitStudent], [createTime], [courseMonth], [courseYear], [status])
    VALUES (N'0103B2', N'235B2', '2027-01-26', '2027-04-26', 0, 25, '2026-11-28', 1, 2027, 1);
INSERT [dbo].[Course] ([courseID], [name], [startDate], [endDate], [numberOfStudents], [limitStudent], [createTime], [courseMonth], [courseYear], [status])
    VALUES (N'0201B2', N'236B2', '2027-02-06', '2027-05-06', 0, 25, '2026-11-28', 2, 2027, 1);
INSERT [dbo].[Course] ([courseID], [name], [startDate], [endDate], [numberOfStudents], [limitStudent], [createTime], [courseMonth], [courseYear], [status])
    VALUES (N'0202B2', N'237B2', '2027-02-16', '2027-05-16', 0, 25, '2026-11-28', 2, 2027, 1);
INSERT [dbo].[Course] ([courseID], [name], [startDate], [endDate], [numberOfStudents], [limitStudent], [createTime], [courseMonth], [courseYear], [status])
    VALUES (N'0203B2', N'238B2', '2027-02-26', '2027-05-26', 0, 25, '2026-11-28', 2, 2027, 1);

/*-- Add data: CourseContent -- */
SET IDENTITY_INSERT [dbo].[CourseContent] ON

INSERT [dbo].[CourseContent] ([courseContentId], [courseContent], [status])
	VALUES('1', N'Đào Tạo Lý Thuyết', 1)

INSERT [dbo].[CourseContent] ([courseContentId], [courseContent], [status])
	VALUES('2', N'Thực Hành Sa Hình', 1)

INSERT [dbo].[CourseContent] ([courseContentId], [courseContent], [status])
	VALUES('3', N'Thực Hành Trên Cabin', 1)

INSERT [dbo].[CourseContent] ([courseContentId], [courseContent], [status])
	VALUES('4', N'Thực Hành Trên Đường', 1)

INSERT [dbo].[CourseContent] ([courseContentId], [courseContent], [status])
	VALUES('5', N'Thực Hành Trên Xe Tự Động', 1)

INSERT [dbo].[CourseContent] ([courseContentId], [courseContent], [status])
	VALUES('6',N'Thực Hành Tổng Hợp Sa Hình', 1)

SET IDENTITY_INSERT [dbo].[CourseContent] OFF

/*-- Add data: CourseDetails (54 records, 6 per course, strictly within course bounds) --*/
SET IDENTITY_INSERT [dbo].[CourseDetails] ON;
INSERT [dbo].[CourseDetails] ([courseDetailsID], [courseContent], [courseTimeStart], [courseTimeEnd], [courseID], [status])
    VALUES (1, N'Đào Tạo Lý Thuyết', '2026-12-06', '2026-12-16', N'1201B2', 1);
INSERT [dbo].[CourseDetails] ([courseDetailsID], [courseContent], [courseTimeStart], [courseTimeEnd], [courseID], [status])
    VALUES (2, N'Thực Hành Sa Hình', '2026-12-17', '2027-01-20', N'1201B2', 1);
INSERT [dbo].[CourseDetails] ([courseDetailsID], [courseContent], [courseTimeStart], [courseTimeEnd], [courseID], [status])
    VALUES (3, N'Thực Hành Trên Cabin', '2027-01-21', '2027-02-01', N'1201B2', 1);
INSERT [dbo].[CourseDetails] ([courseDetailsID], [courseContent], [courseTimeStart], [courseTimeEnd], [courseID], [status])
    VALUES (4, N'Thực Hành Trên Đường', '2027-02-02', '2027-03-01', N'1201B2', 1);
INSERT [dbo].[CourseDetails] ([courseDetailsID], [courseContent], [courseTimeStart], [courseTimeEnd], [courseID], [status])
    VALUES (5, N'Thực Hành Trên Xe Tự Động', '2027-02-02', '2027-03-01', N'1201B2', 1);
INSERT [dbo].[CourseDetails] ([courseDetailsID], [courseContent], [courseTimeStart], [courseTimeEnd], [courseID], [status])
    VALUES (6, N'Thực Hành Tổng Hợp Sa Hình', '2027-03-02', '2027-03-06', N'1201B2', 1);
INSERT [dbo].[CourseDetails] ([courseDetailsID], [courseContent], [courseTimeStart], [courseTimeEnd], [courseID], [status])
    VALUES (7, N'Đào Tạo Lý Thuyết', '2026-12-16', '2026-12-26', N'1202B2', 1);
INSERT [dbo].[CourseDetails] ([courseDetailsID], [courseContent], [courseTimeStart], [courseTimeEnd], [courseID], [status])
    VALUES (8, N'Thực Hành Sa Hình', '2026-12-27', '2027-01-30', N'1202B2', 1);
INSERT [dbo].[CourseDetails] ([courseDetailsID], [courseContent], [courseTimeStart], [courseTimeEnd], [courseID], [status])
    VALUES (9, N'Thực Hành Trên Cabin', '2027-01-31', '2027-02-10', N'1202B2', 1);
INSERT [dbo].[CourseDetails] ([courseDetailsID], [courseContent], [courseTimeStart], [courseTimeEnd], [courseID], [status])
    VALUES (10, N'Thực Hành Trên Đường', '2027-02-11', '2027-03-10', N'1202B2', 1);
INSERT [dbo].[CourseDetails] ([courseDetailsID], [courseContent], [courseTimeStart], [courseTimeEnd], [courseID], [status])
    VALUES (11, N'Thực Hành Trên Xe Tự Động', '2027-02-11', '2027-03-10', N'1202B2', 1);
INSERT [dbo].[CourseDetails] ([courseDetailsID], [courseContent], [courseTimeStart], [courseTimeEnd], [courseID], [status])
    VALUES (12, N'Thực Hành Tổng Hợp Sa Hình', '2027-03-11', '2027-03-16', N'1202B2', 1);
INSERT [dbo].[CourseDetails] ([courseDetailsID], [courseContent], [courseTimeStart], [courseTimeEnd], [courseID], [status])
    VALUES (13, N'Đào Tạo Lý Thuyết', '2026-12-26', '2027-01-05', N'1203B2', 1);
INSERT [dbo].[CourseDetails] ([courseDetailsID], [courseContent], [courseTimeStart], [courseTimeEnd], [courseID], [status])
    VALUES (14, N'Thực Hành Sa Hình', '2027-01-06', '2027-02-10', N'1203B2', 1);
INSERT [dbo].[CourseDetails] ([courseDetailsID], [courseContent], [courseTimeStart], [courseTimeEnd], [courseID], [status])
    VALUES (15, N'Thực Hành Trên Cabin', '2027-02-11', '2027-02-20', N'1203B2', 1);
INSERT [dbo].[CourseDetails] ([courseDetailsID], [courseContent], [courseTimeStart], [courseTimeEnd], [courseID], [status])
    VALUES (16, N'Thực Hành Trên Đường', '2027-02-21', '2027-03-20', N'1203B2', 1);
INSERT [dbo].[CourseDetails] ([courseDetailsID], [courseContent], [courseTimeStart], [courseTimeEnd], [courseID], [status])
    VALUES (17, N'Thực Hành Trên Xe Tự Động', '2027-02-21', '2027-03-20', N'1203B2', 1);
INSERT [dbo].[CourseDetails] ([courseDetailsID], [courseContent], [courseTimeStart], [courseTimeEnd], [courseID], [status])
    VALUES (18, N'Thực Hành Tổng Hợp Sa Hình', '2027-03-21', '2027-03-26', N'1203B2', 1);
INSERT [dbo].[CourseDetails] ([courseDetailsID], [courseContent], [courseTimeStart], [courseTimeEnd], [courseID], [status])
    VALUES (19, N'Đào Tạo Lý Thuyết', '2027-01-06', '2027-01-16', N'0101B2', 1);
INSERT [dbo].[CourseDetails] ([courseDetailsID], [courseContent], [courseTimeStart], [courseTimeEnd], [courseID], [status])
    VALUES (20, N'Thực Hành Sa Hình', '2027-01-17', '2027-02-20', N'0101B2', 1);
INSERT [dbo].[CourseDetails] ([courseDetailsID], [courseContent], [courseTimeStart], [courseTimeEnd], [courseID], [status])
    VALUES (21, N'Thực Hành Trên Cabin', '2027-02-21', '2027-03-03', N'0101B2', 1);
INSERT [dbo].[CourseDetails] ([courseDetailsID], [courseContent], [courseTimeStart], [courseTimeEnd], [courseID], [status])
    VALUES (22, N'Thực Hành Trên Đường', '2027-03-04', '2027-03-31', N'0101B2', 1);
INSERT [dbo].[CourseDetails] ([courseDetailsID], [courseContent], [courseTimeStart], [courseTimeEnd], [courseID], [status])
    VALUES (23, N'Thực Hành Trên Xe Tự Động', '2027-03-04', '2027-03-31', N'0101B2', 1);
INSERT [dbo].[CourseDetails] ([courseDetailsID], [courseContent], [courseTimeStart], [courseTimeEnd], [courseID], [status])
    VALUES (24, N'Thực Hành Tổng Hợp Sa Hình', '2027-04-01', '2027-04-06', N'0101B2', 1);
INSERT [dbo].[CourseDetails] ([courseDetailsID], [courseContent], [courseTimeStart], [courseTimeEnd], [courseID], [status])
    VALUES (25, N'Đào Tạo Lý Thuyết', '2027-01-16', '2027-01-26', N'0102B2', 1);
INSERT [dbo].[CourseDetails] ([courseDetailsID], [courseContent], [courseTimeStart], [courseTimeEnd], [courseID], [status])
    VALUES (26, N'Thực Hành Sa Hình', '2027-01-27', '2027-03-02', N'0102B2', 1);
INSERT [dbo].[CourseDetails] ([courseDetailsID], [courseContent], [courseTimeStart], [courseTimeEnd], [courseID], [status])
    VALUES (27, N'Thực Hành Trên Cabin', '2027-03-03', '2027-03-13', N'0102B2', 1);
INSERT [dbo].[CourseDetails] ([courseDetailsID], [courseContent], [courseTimeStart], [courseTimeEnd], [courseID], [status])
    VALUES (28, N'Thực Hành Trên Đường', '2027-03-14', '2027-04-10', N'0102B2', 1);
INSERT [dbo].[CourseDetails] ([courseDetailsID], [courseContent], [courseTimeStart], [courseTimeEnd], [courseID], [status])
    VALUES (29, N'Thực Hành Trên Xe Tự Động', '2027-03-14', '2027-04-10', N'0102B2', 1);
INSERT [dbo].[CourseDetails] ([courseDetailsID], [courseContent], [courseTimeStart], [courseTimeEnd], [courseID], [status])
    VALUES (30, N'Thực Hành Tổng Hợp Sa Hình', '2027-04-11', '2027-04-16', N'0102B2', 1);
INSERT [dbo].[CourseDetails] ([courseDetailsID], [courseContent], [courseTimeStart], [courseTimeEnd], [courseID], [status])
    VALUES (31, N'Đào Tạo Lý Thuyết', '2027-01-26', '2027-02-05', N'0103B2', 1);
INSERT [dbo].[CourseDetails] ([courseDetailsID], [courseContent], [courseTimeStart], [courseTimeEnd], [courseID], [status])
    VALUES (32, N'Thực Hành Sa Hình', '2027-02-06', '2027-03-12', N'0103B2', 1);
INSERT [dbo].[CourseDetails] ([courseDetailsID], [courseContent], [courseTimeStart], [courseTimeEnd], [courseID], [status])
    VALUES (33, N'Thực Hành Trên Cabin', '2027-03-13', '2027-03-23', N'0103B2', 1);
INSERT [dbo].[CourseDetails] ([courseDetailsID], [courseContent], [courseTimeStart], [courseTimeEnd], [courseID], [status])
    VALUES (34, N'Thực Hành Trên Đường', '2027-03-24', '2027-04-20', N'0103B2', 1);
INSERT [dbo].[CourseDetails] ([courseDetailsID], [courseContent], [courseTimeStart], [courseTimeEnd], [courseID], [status])
    VALUES (35, N'Thực Hành Trên Xe Tự Động', '2027-03-24', '2027-04-20', N'0103B2', 1);
INSERT [dbo].[CourseDetails] ([courseDetailsID], [courseContent], [courseTimeStart], [courseTimeEnd], [courseID], [status])
    VALUES (36, N'Thực Hành Tổng Hợp Sa Hình', '2027-04-21', '2027-04-26', N'0103B2', 1);
INSERT [dbo].[CourseDetails] ([courseDetailsID], [courseContent], [courseTimeStart], [courseTimeEnd], [courseID], [status])
    VALUES (37, N'Đào Tạo Lý Thuyết', '2027-02-06', '2027-02-16', N'0201B2', 1);
INSERT [dbo].[CourseDetails] ([courseDetailsID], [courseContent], [courseTimeStart], [courseTimeEnd], [courseID], [status])
    VALUES (38, N'Thực Hành Sa Hình', '2027-02-17', '2027-03-23', N'0201B2', 1);
INSERT [dbo].[CourseDetails] ([courseDetailsID], [courseContent], [courseTimeStart], [courseTimeEnd], [courseID], [status])
    VALUES (39, N'Thực Hành Trên Cabin', '2027-03-24', '2027-04-03', N'0201B2', 1);
INSERT [dbo].[CourseDetails] ([courseDetailsID], [courseContent], [courseTimeStart], [courseTimeEnd], [courseID], [status])
    VALUES (40, N'Thực Hành Trên Đường', '2027-04-04', '2027-04-30', N'0201B2', 1);
INSERT [dbo].[CourseDetails] ([courseDetailsID], [courseContent], [courseTimeStart], [courseTimeEnd], [courseID], [status])
    VALUES (41, N'Thực Hành Trên Xe Tự Động', '2027-04-04', '2027-04-30', N'0201B2', 1);
INSERT [dbo].[CourseDetails] ([courseDetailsID], [courseContent], [courseTimeStart], [courseTimeEnd], [courseID], [status])
    VALUES (42, N'Thực Hành Tổng Hợp Sa Hình', '2027-05-01', '2027-05-06', N'0201B2', 1);
INSERT [dbo].[CourseDetails] ([courseDetailsID], [courseContent], [courseTimeStart], [courseTimeEnd], [courseID], [status])
    VALUES (43, N'Đào Tạo Lý Thuyết', '2027-02-16', '2027-02-26', N'0202B2', 1);
INSERT [dbo].[CourseDetails] ([courseDetailsID], [courseContent], [courseTimeStart], [courseTimeEnd], [courseID], [status])
    VALUES (44, N'Thực Hành Sa Hình', '2027-02-27', '2027-04-02', N'0202B2', 1);
INSERT [dbo].[CourseDetails] ([courseDetailsID], [courseContent], [courseTimeStart], [courseTimeEnd], [courseID], [status])
    VALUES (45, N'Thực Hành Trên Cabin', '2027-04-03', '2027-04-13', N'0202B2', 1);
INSERT [dbo].[CourseDetails] ([courseDetailsID], [courseContent], [courseTimeStart], [courseTimeEnd], [courseID], [status])
    VALUES (46, N'Thực Hành Trên Đường', '2027-04-14', '2027-05-10', N'0202B2', 1);
INSERT [dbo].[CourseDetails] ([courseDetailsID], [courseContent], [courseTimeStart], [courseTimeEnd], [courseID], [status])
    VALUES (47, N'Thực Hành Trên Xe Tự Động', '2027-04-14', '2027-05-10', N'0202B2', 1);
INSERT [dbo].[CourseDetails] ([courseDetailsID], [courseContent], [courseTimeStart], [courseTimeEnd], [courseID], [status])
    VALUES (48, N'Thực Hành Tổng Hợp Sa Hình', '2027-05-11', '2027-05-16', N'0202B2', 1);
INSERT [dbo].[CourseDetails] ([courseDetailsID], [courseContent], [courseTimeStart], [courseTimeEnd], [courseID], [status])
    VALUES (49, N'Đào Tạo Lý Thuyết', '2027-02-26', '2027-03-08', N'0203B2', 1);
INSERT [dbo].[CourseDetails] ([courseDetailsID], [courseContent], [courseTimeStart], [courseTimeEnd], [courseID], [status])
    VALUES (50, N'Thực Hành Sa Hình', '2027-03-09', '2027-04-12', N'0203B2', 1);
INSERT [dbo].[CourseDetails] ([courseDetailsID], [courseContent], [courseTimeStart], [courseTimeEnd], [courseID], [status])
    VALUES (51, N'Thực Hành Trên Cabin', '2027-04-13', '2027-04-23', N'0203B2', 1);
INSERT [dbo].[CourseDetails] ([courseDetailsID], [courseContent], [courseTimeStart], [courseTimeEnd], [courseID], [status])
    VALUES (52, N'Thực Hành Trên Đường', '2027-04-24', '2027-05-20', N'0203B2', 1);
INSERT [dbo].[CourseDetails] ([courseDetailsID], [courseContent], [courseTimeStart], [courseTimeEnd], [courseID], [status])
    VALUES (53, N'Thực Hành Trên Xe Tự Động', '2027-04-24', '2027-05-20', N'0203B2', 1);
INSERT [dbo].[CourseDetails] ([courseDetailsID], [courseContent], [courseTimeStart], [courseTimeEnd], [courseID], [status])
    VALUES (54, N'Thực Hành Tổng Hợp Sa Hình', '2027-05-21', '2027-05-26', N'0203B2', 1);
SET IDENTITY_INSERT [dbo].[CourseDetails] OFF;

SET IDENTITY_INSERT [dbo].[Member] ON

INSERT [dbo].[Member] ([memberID],  [dob], [gender], [nationality], [nation], [temporaryAddress],  [residenceAddress], [identityCardNumber],
							[passport], [cardProvidedDate], [cardProvidedLocation], [drivingLicenseNumber], [drivingLicenseTier],
								[drivingLicenseProvider], [drivingLicenseProvidedDate], [drivingTestTier],[integratedDrivingLicense],
									[revokedDrivingLicense], [relatedDocument], [registrationDate], [isPaid], [courseID], [userID])
		VALUES('1', N'1998-01-01', N'Nam', N'Việt Nam', '', N'Số 1 Đường Demo, Phường Mẫu, TP. Hồ Chí Minh', N'Số 1 Đường Demo, Phường Mẫu, TP. Hồ Chí Minh', N'000000000001', NULL, '2022-10-22', N'Công An Phường', N'DEMO-DL-0001', 'A1', N'Công An Thành Phố', '2023-8-22', 'B2', 2, 2, '', '2023-10-22', 1, '1201B2', '2')

INSERT [dbo].[Member] ([memberID],  [dob], [gender], [nationality], [nation], [temporaryAddress], [residenceAddress], [identityCardNumber],
							[passport], [cardProvidedDate], [cardProvidedLocation], [drivingLicenseNumber], [drivingLicenseTier],
								[drivingLicenseProvider], [drivingLicenseProvidedDate], [drivingTestTier],[integratedDrivingLicense],
									[revokedDrivingLicense], [relatedDocument], [registrationDate], [isPaid], [courseID], [userID])
		VALUES('2', N'1998-02-02', N'Nam', N'Việt Nam', '', N'Số 2 Đường Demo, Phường Mẫu, TP. Hồ Chí Minh', N'Số 2 Đường Demo, Phường Mẫu, TP. Hồ Chí Minh', N'000000000002', NULL, '2022-10-22', N'Công An Phường', N'DEMO-DL-0002', 'A1', N'Công An Thành Phố', '2023-8-22', 'B2', 2, 2, '', '2023-10-22', 1, '1201B2', '3')

INSERT [dbo].[Member] ([memberID],  [dob], [gender], [nationality], [nation], [temporaryAddress], [residenceAddress], [identityCardNumber],
							[passport], [cardProvidedDate], [cardProvidedLocation], [drivingLicenseNumber], [drivingLicenseTier],
								[drivingLicenseProvider], [drivingLicenseProvidedDate], [drivingTestTier],[integratedDrivingLicense],
									[revokedDrivingLicense], [relatedDocument], [registrationDate], [isPaid], [courseID], [userID])
		VALUES('3', N'1998-03-03', N'Nam', N'Việt Nam', '', N'Số 3 Đường Demo, Phường Mẫu, TP. Hồ Chí Minh', N'Số 3 Đường Demo, Phường Mẫu, TP. Hồ Chí Minh', N'000000000003', NULL, '2022-10-22', N'Công An Phường', N'DEMO-DL-0003', 'A1', N'Công An Thành Phố', '2023-8-22', 'B2', 2, 2, '', '2023-10-22', 1, '1201B2', '4')

INSERT [dbo].[Member] ([memberID],  [dob], [gender], [nationality], [nation], [temporaryAddress], [residenceAddress], [identityCardNumber],
							[passport], [cardProvidedDate], [cardProvidedLocation], [drivingLicenseNumber], [drivingLicenseTier],
								[drivingLicenseProvider], [drivingLicenseProvidedDate], [drivingTestTier],[integratedDrivingLicense],
									[revokedDrivingLicense], [relatedDocument], [registrationDate], [isPaid], [courseID], [userID])
		VALUES('4', N'1998-04-04', N'Nam', N'Việt Nam', '', N'Số 4 Đường Demo, Phường Mẫu, TP. Hồ Chí Minh', N'Số 4 Đường Demo, Phường Mẫu, TP. Hồ Chí Minh', N'000000000004', NULL, '2022-10-22', N'Công An Phường', N'DEMO-DL-0004', 'A1', N'Công An Thành Phố', '2023-8-22', 'B2', 2, 2, '', '2023-10-22', 0, '1202B2', '5')

INSERT [dbo].[Member] ([memberID],  [dob], [gender], [nationality], [nation], [temporaryAddress], [residenceAddress], [identityCardNumber],
							[passport], [cardProvidedDate], [cardProvidedLocation], [drivingLicenseNumber], [drivingLicenseTier],
								[drivingLicenseProvider], [drivingLicenseProvidedDate], [drivingTestTier],[integratedDrivingLicense],
									[revokedDrivingLicense], [relatedDocument], [registrationDate], [isPaid], [courseID], [userID])
		VALUES('5', N'1998-05-05', N'Nam', N'Việt Nam', '', N'Số 5 Đường Demo, Phường Mẫu, TP. Hồ Chí Minh', N'Số 5 Đường Demo, Phường Mẫu, TP. Hồ Chí Minh', N'000000000005', NULL, '2022-10-22', N'Công An Phường', N'DEMO-DL-0005', 'A1', N'Công An Thành Phố', '2023-8-22', 'B2', 2, 2, '', '2023-10-22', 0, '1202B2', '6')

INSERT [dbo].[Member] ([memberID],  [dob], [gender], [nationality], [nation], [temporaryAddress], [residenceAddress], [identityCardNumber],
							[passport], [cardProvidedDate], [cardProvidedLocation], [drivingLicenseNumber], [drivingLicenseTier],
								[drivingLicenseProvider], [drivingLicenseProvidedDate], [drivingTestTier],[integratedDrivingLicense],
									[revokedDrivingLicense], [relatedDocument], [registrationDate], [isPaid], [courseID], [userID])
		VALUES('6', N'1998-06-06', N'Nam', N'Việt Nam', '', N'Số 6 Đường Demo, Phường Mẫu, TP. Hồ Chí Minh', N'Số 6 Đường Demo, Phường Mẫu, TP. Hồ Chí Minh', N'000000000006', NULL, '2022-10-22', N'Công An Phường', N'DEMO-DL-0006', 'A1', N'Công An Thành Phố', '2023-8-22', 'B2', 2, 2, '', '2023-10-22', 0, '1202B2', '7')

INSERT [dbo].[Member] ([memberID],  [dob], [gender], [nationality], [nation], [temporaryAddress], [residenceAddress], [identityCardNumber],
							[passport], [cardProvidedDate], [cardProvidedLocation], [drivingLicenseNumber], [drivingLicenseTier],
								[drivingLicenseProvider], [drivingLicenseProvidedDate], [drivingTestTier],[integratedDrivingLicense],
									[revokedDrivingLicense], [relatedDocument], [registrationDate], [isPaid], [courseID], [userID])
		VALUES('7', N'1998-07-07', N'Nam', N'Việt Nam', '', N'Số 7 Đường Demo, Phường Mẫu, TP. Hồ Chí Minh', N'Số 7 Đường Demo, Phường Mẫu, TP. Hồ Chí Minh', N'000000000007', NULL, '2022-10-22', N'Công An Phường', N'DEMO-DL-0007', 'A1', N'Công An Thành Phố', '2023-8-22', 'B2', 2, 2, '', '2023-10-22', 0, '1203B2', '8')

INSERT [dbo].[Member] ([memberID],  [dob], [gender], [nationality], [nation], [temporaryAddress], [residenceAddress], [identityCardNumber],
							[passport], [cardProvidedDate], [cardProvidedLocation], [drivingLicenseNumber], [drivingLicenseTier],
								[drivingLicenseProvider], [drivingLicenseProvidedDate], [drivingTestTier],[integratedDrivingLicense],
									[revokedDrivingLicense], [relatedDocument], [registrationDate], [isPaid], [courseID], [userID])
		VALUES('8', N'1998-08-08', N'Nam', N'Việt Nam', '', N'Số 8 Đường Demo, Phường Mẫu, TP. Hồ Chí Minh', N'Số 8 Đường Demo, Phường Mẫu, TP. Hồ Chí Minh', N'000000000008', NULL, '2022-10-22', N'Công An Phường', N'DEMO-DL-0008', 'A1', N'Công An Thành Phố', '2023-8-22', 'B2', 2, 2, '', '2023-10-22', 0, '1203B2', '9')

INSERT [dbo].[Member] ([memberID],  [dob], [gender], [nationality], [nation], [temporaryAddress], [residenceAddress], [identityCardNumber],
							[passport], [cardProvidedDate], [cardProvidedLocation], [drivingLicenseNumber], [drivingLicenseTier],
								[drivingLicenseProvider], [drivingLicenseProvidedDate], [drivingTestTier],[integratedDrivingLicense],
									[revokedDrivingLicense], [relatedDocument], [registrationDate], [isPaid], [courseID], [userID])
		VALUES('9', N'1998-09-09', N'Nam', N'Việt Nam', '', N'Số 9 Đường Demo, Phường Mẫu, TP. Hồ Chí Minh', N'Số 9 Đường Demo, Phường Mẫu, TP. Hồ Chí Minh', N'000000000009', NULL, '2022-10-22', N'Công An Phường', N'DEMO-DL-0009', 'A1', N'Công An Thành Phố', '2023-8-22', 'B2', 2, 2, '', '2023-10-22', 0, '1203B2', ' 10')

INSERT [dbo].[Member] ([memberID],  [dob], [gender], [nationality], [nation], [temporaryAddress], [residenceAddress], [identityCardNumber],
							[passport], [cardProvidedDate], [cardProvidedLocation], [drivingLicenseNumber], [drivingLicenseTier],
								[drivingLicenseProvider], [drivingLicenseProvidedDate], [drivingTestTier],[integratedDrivingLicense],
									[revokedDrivingLicense], [relatedDocument], [registrationDate], [isPaid], [courseID], [userID])
		VALUES('10', N'1998-10-10', N'Nam', N'Việt Nam', '', N'Số 10 Đường Demo, Phường Mẫu, TP. Hồ Chí Minh', N'Số 10 Đường Demo, Phường Mẫu, TP. Hồ Chí Minh', N'000000000010', NULL, '2022-10-22', N'Công An Phường', N'DEMO-DL-0010', 'A1', N'Công An Thành Phố', '2023-8-22', 'B2', 2, 2, '', '2023-10-22', 0, '0101B2', '11')

INSERT [dbo].[Member] ([memberID],  [dob], [gender], [nationality], [nation], [temporaryAddress], [residenceAddress], [identityCardNumber],
							[passport], [cardProvidedDate], [cardProvidedLocation], [drivingLicenseNumber], [drivingLicenseTier],
								[drivingLicenseProvider], [drivingLicenseProvidedDate], [drivingTestTier],[integratedDrivingLicense],
									[revokedDrivingLicense], [relatedDocument], [registrationDate], [isPaid], [courseID], [userID])
		VALUES('11', N'1998-11-11', N'Nam', N'Việt Nam', '', N'Số 11 Đường Demo, Phường Mẫu, TP. Hồ Chí Minh', N'Số 11 Đường Demo, Phường Mẫu, TP. Hồ Chí Minh', N'000000000011', NULL, '2022-10-22', N'Công An Phường', N'DEMO-DL-0011', 'A1', N'Công An Thành Phố', '2023-8-22', 'B2', 2, 2, '', '2023-10-22', 0, '0101B2', '12')

INSERT [dbo].[Member] ([memberID],  [dob], [gender], [nationality], [nation], [temporaryAddress], [residenceAddress], [identityCardNumber],
							[passport], [cardProvidedDate], [cardProvidedLocation], [drivingLicenseNumber], [drivingLicenseTier],
								[drivingLicenseProvider], [drivingLicenseProvidedDate], [drivingTestTier],[integratedDrivingLicense],
									[revokedDrivingLicense], [relatedDocument], [registrationDate], [isPaid], [courseID], [userID])
		VALUES('12', N'1998-12-12', N'Nam', N'Việt Nam', '', N'Số 12 Đường Demo, Phường Mẫu, TP. Hồ Chí Minh', N'Số 12 Đường Demo, Phường Mẫu, TP. Hồ Chí Minh', N'000000000012', NULL, '2022-10-22', N'Công An Phường', N'DEMO-DL-0012', 'A1', N'Công An Thành Phố', '2023-8-22', 'B2', 2, 2, '', '2023-10-22', 0, '0101B2', '13')

INSERT [dbo].[Member] ([memberID],  [dob], [gender], [nationality], [nation], [temporaryAddress], [residenceAddress], [identityCardNumber],
							[passport], [cardProvidedDate], [cardProvidedLocation], [drivingLicenseNumber], [drivingLicenseTier],
								[drivingLicenseProvider], [drivingLicenseProvidedDate], [drivingTestTier],[integratedDrivingLicense],
									[revokedDrivingLicense], [relatedDocument], [registrationDate], [isPaid], [courseID], [userID])
		VALUES('13', N'1998-01-13', N'Nam', N'Việt Nam', '', N'Số 13 Đường Demo, Phường Mẫu, TP. Hồ Chí Minh', N'Số 13 Đường Demo, Phường Mẫu, TP. Hồ Chí Minh', N'000000000013', NULL, '2022-10-22', N'Công An Phường', N'DEMO-DL-0013', 'A1', N'Công An Thành Phố', '2023-8-22', 'B2', 2, 2, '', '2023-10-22', 0, '0102B2', '14')

INSERT [dbo].[Member] ([memberID],  [dob], [gender], [nationality], [nation], [temporaryAddress], [residenceAddress], [identityCardNumber],
							[passport], [cardProvidedDate], [cardProvidedLocation], [drivingLicenseNumber], [drivingLicenseTier],
								[drivingLicenseProvider], [drivingLicenseProvidedDate], [drivingTestTier],[integratedDrivingLicense],
									[revokedDrivingLicense], [relatedDocument], [registrationDate], [isPaid], [courseID], [userID])
		VALUES('14', N'1998-02-14', N'Nam', N'Việt Nam', '', N'Số 14 Đường Demo, Phường Mẫu, TP. Hồ Chí Minh', N'Số 14 Đường Demo, Phường Mẫu, TP. Hồ Chí Minh', N'000000000014', NULL, '2022-10-22', N'Công An Phường', N'DEMO-DL-0014', 'A1', N'Công An Thành Phố', '2023-8-22', 'B2', 2, 2, '', '2023-10-22', 0, '0102B2', '15')

INSERT [dbo].[Member] ([memberID],  [dob], [gender], [nationality], [nation], [temporaryAddress], [residenceAddress], [identityCardNumber],
							[passport], [cardProvidedDate], [cardProvidedLocation], [drivingLicenseNumber], [drivingLicenseTier],
								[drivingLicenseProvider], [drivingLicenseProvidedDate], [drivingTestTier],[integratedDrivingLicense],
									[revokedDrivingLicense], [relatedDocument], [registrationDate], [isPaid], [courseID], [userID])
		VALUES('15', N'1998-03-15', N'Nam', N'Việt Nam', '', N'Số 15 Đường Demo, Phường Mẫu, TP. Hồ Chí Minh', N'Số 15 Đường Demo, Phường Mẫu, TP. Hồ Chí Minh', N'000000000015', NULL, '2022-10-22', N'Công An Phường', N'DEMO-DL-0015', 'A1', N'Công An Thành Phố', '2023-8-22', 'B2', 2, 2, '', '2023-10-22', 0, '0102B2', '16')

INSERT [dbo].[Member] ([memberID],  [dob], [gender], [nationality], [nation], [temporaryAddress], [residenceAddress], [identityCardNumber],
							[passport], [cardProvidedDate], [cardProvidedLocation], [drivingLicenseNumber], [drivingLicenseTier],
								[drivingLicenseProvider], [drivingLicenseProvidedDate], [drivingTestTier],[integratedDrivingLicense],
									[revokedDrivingLicense], [relatedDocument], [registrationDate], [isPaid], [courseID], [userID])
		VALUES('16', N'1998-04-16', N'Nam', N'Việt Nam', '', N'Số 16 Đường Demo, Phường Mẫu, TP. Hồ Chí Minh', N'Số 16 Đường Demo, Phường Mẫu, TP. Hồ Chí Minh', N'000000000016', NULL, '2022-10-22', N'Công An Phường', N'DEMO-DL-0016', 'A1', N'Công An Thành Phố', '2023-8-22', 'B2', 2, 2, '', '2023-10-22', 0, '0103B2', '17')

INSERT [dbo].[Member] ([memberID],  [dob], [gender], [nationality], [nation], [temporaryAddress], [residenceAddress], [identityCardNumber],
							[passport], [cardProvidedDate], [cardProvidedLocation], [drivingLicenseNumber], [drivingLicenseTier],
								[drivingLicenseProvider], [drivingLicenseProvidedDate], [drivingTestTier],[integratedDrivingLicense],
									[revokedDrivingLicense], [relatedDocument], [registrationDate], [isPaid], [courseID], [userID])
		VALUES('17', N'1998-05-17', N'Nam', N'Việt Nam', '', N'Số 17 Đường Demo, Phường Mẫu, TP. Hồ Chí Minh', N'Số 17 Đường Demo, Phường Mẫu, TP. Hồ Chí Minh', N'000000000017', NULL, '2022-10-22', N'Công An Phường', N'DEMO-DL-0017', 'A1', N'Công An Thành Phố', '2023-8-22', 'B2', 2, 2, '', '2023-10-22', 0, '0103B2', '18')

INSERT [dbo].[Member] ([memberID],  [dob], [gender], [nationality], [nation], [temporaryAddress], [residenceAddress], [identityCardNumber],
							[passport], [cardProvidedDate], [cardProvidedLocation], [drivingLicenseNumber], [drivingLicenseTier],
								[drivingLicenseProvider], [drivingLicenseProvidedDate], [drivingTestTier],[integratedDrivingLicense],
									[revokedDrivingLicense], [relatedDocument], [registrationDate], [isPaid], [courseID], [userID])
		VALUES('18', N'1998-06-18', N'Nam', N'Việt Nam', '', N'Số 18 Đường Demo, Phường Mẫu, TP. Hồ Chí Minh', N'Số 18 Đường Demo, Phường Mẫu, TP. Hồ Chí Minh', N'000000000018', NULL, '2022-10-22', N'Công An Phường', N'DEMO-DL-0018', 'A1', N'Công An Thành Phố', '2023-8-22', 'B2', 2, 2, '', '2023-10-22', 0, '0103B2', '19')

INSERT [dbo].[Member] ([memberID],  [dob], [gender], [nationality], [nation], [temporaryAddress], [residenceAddress], [identityCardNumber],
							[passport], [cardProvidedDate], [cardProvidedLocation], [drivingLicenseNumber], [drivingLicenseTier],
								[drivingLicenseProvider], [drivingLicenseProvidedDate], [drivingTestTier],[integratedDrivingLicense],
									[revokedDrivingLicense], [relatedDocument], [registrationDate], [isPaid], [courseID], [userID])
		VALUES('19', N'1998-07-19', N'Nam', N'Việt Nam', '', N'Số 19 Đường Demo, Phường Mẫu, TP. Hồ Chí Minh', N'Số 19 Đường Demo, Phường Mẫu, TP. Hồ Chí Minh', N'000000000019', NULL, '2022-10-22', N'Công An Phường', N'DEMO-DL-0019', 'A1', N'Công An Thành Phố', '2023-8-22', 'B2', 2, 2, '', '2023-10-22', 0, '0201B2', '20')

INSERT [dbo].[Member] ([memberID],  [dob], [gender], [nationality], [nation], [temporaryAddress], [residenceAddress], [identityCardNumber],
							[passport], [cardProvidedDate], [cardProvidedLocation], [drivingLicenseNumber], [drivingLicenseTier],
								[drivingLicenseProvider], [drivingLicenseProvidedDate], [drivingTestTier],[integratedDrivingLicense],
									[revokedDrivingLicense], [relatedDocument], [registrationDate], [isPaid], [courseID], [userID])
		VALUES('20', N'1998-08-20', N'Nam', N'Việt Nam', '', N'Số 20 Đường Demo, Phường Mẫu, TP. Hồ Chí Minh', N'Số 20 Đường Demo, Phường Mẫu, TP. Hồ Chí Minh', N'000000000020', NULL, '2022-10-22', N'Công An Phường', N'DEMO-DL-0020', 'A1', N'Công An Thành Phố', '2023-8-22', 'B2', 2, 2, '', '2023-10-22', 0, '0201B2', '21')

INSERT [dbo].[Member] ([memberID],  [dob], [gender], [nationality], [nation], [temporaryAddress], [residenceAddress], [identityCardNumber],
							[passport], [cardProvidedDate], [cardProvidedLocation], [drivingLicenseNumber], [drivingLicenseTier],
								[drivingLicenseProvider], [drivingLicenseProvidedDate], [drivingTestTier],[integratedDrivingLicense],
									[revokedDrivingLicense], [relatedDocument], [registrationDate], [isPaid], [courseID], [userID])
		VALUES('21', N'1998-09-21', N'Nam', N'Việt Nam', '', N'Số 21 Đường Demo, Phường Mẫu, TP. Hồ Chí Minh', N'Số 21 Đường Demo, Phường Mẫu, TP. Hồ Chí Minh', N'000000000021', NULL, '2022-10-22', N'Công An Phường', N'DEMO-DL-0021', 'A1', N'Công An Thành Phố', '2023-8-22', 'B2', 2, 2, '', '2023-10-22', 0, '0201B2', '22')

INSERT [dbo].[Member] ([memberID],  [dob], [gender], [nationality], [nation], [temporaryAddress], [residenceAddress], [identityCardNumber],
							[passport], [cardProvidedDate], [cardProvidedLocation], [drivingLicenseNumber], [drivingLicenseTier],
								[drivingLicenseProvider], [drivingLicenseProvidedDate], [drivingTestTier],[integratedDrivingLicense],
									[revokedDrivingLicense], [relatedDocument], [registrationDate], [isPaid], [courseID], [userID])
		VALUES('22', N'1998-10-22', N'Nam', N'Việt Nam', '', N'Số 22 Đường Demo, Phường Mẫu, TP. Hồ Chí Minh', N'Số 22 Đường Demo, Phường Mẫu, TP. Hồ Chí Minh', N'000000000022', NULL, '2022-10-22', N'Công An Phường', N'DEMO-DL-0022', 'A1', N'Công An Thành Phố', '2023-8-22', 'B2', 2, 2, '', '2023-10-22', 0, '0202B2', '23')

INSERT [dbo].[Member] ([memberID],  [dob], [gender], [nationality], [nation], [temporaryAddress], [residenceAddress], [identityCardNumber],
							[passport], [cardProvidedDate], [cardProvidedLocation], [drivingLicenseNumber], [drivingLicenseTier],
								[drivingLicenseProvider], [drivingLicenseProvidedDate], [drivingTestTier],[integratedDrivingLicense],
									[revokedDrivingLicense], [relatedDocument], [registrationDate], [isPaid], [courseID], [userID])
		VALUES('23', N'1998-11-23', N'Nam', N'Việt Nam', '', N'Số 23 Đường Demo, Phường Mẫu, TP. Hồ Chí Minh', N'Số 23 Đường Demo, Phường Mẫu, TP. Hồ Chí Minh', N'000000000023', NULL, '2022-10-22', N'Công An Phường', N'DEMO-DL-0023', 'A1', N'Công An Thành Phố', '2023-8-22', 'B2', 2, 2, '', '2023-10-22', 0, '0202B2', '24')

INSERT [dbo].[Member] ([memberID],  [dob], [gender], [nationality], [nation], [temporaryAddress], [residenceAddress], [identityCardNumber],
							[passport], [cardProvidedDate], [cardProvidedLocation], [drivingLicenseNumber], [drivingLicenseTier],
								[drivingLicenseProvider], [drivingLicenseProvidedDate], [drivingTestTier],[integratedDrivingLicense],
									[revokedDrivingLicense], [relatedDocument], [registrationDate], [isPaid], [courseID], [userID])
		VALUES('24', N'1998-12-24', N'Nam', N'Việt Nam', '', N'Số 24 Đường Demo, Phường Mẫu, TP. Hồ Chí Minh', N'Số 24 Đường Demo, Phường Mẫu, TP. Hồ Chí Minh', N'000000000024', NULL, '2022-10-22', N'Công An Phường', N'DEMO-DL-0024', 'A1', N'Công An Thành Phố', '2023-8-22', 'B2', 2, 2, '', '2023-10-22', 0, '0202B2', '25')

INSERT [dbo].[Member] ([memberID],  [dob], [gender], [nationality], [nation], [temporaryAddress], [residenceAddress], [identityCardNumber],
							[passport], [cardProvidedDate], [cardProvidedLocation], [drivingLicenseNumber], [drivingLicenseTier],
								[drivingLicenseProvider], [drivingLicenseProvidedDate], [drivingTestTier],[integratedDrivingLicense],
									[revokedDrivingLicense], [relatedDocument], [registrationDate], [isPaid], [courseID], [userID])
		VALUES('25', N'1998-01-25', N'Nam', N'Việt Nam', '', N'Số 25 Đường Demo, Phường Mẫu, TP. Hồ Chí Minh', N'Số 25 Đường Demo, Phường Mẫu, TP. Hồ Chí Minh', N'000000000025', NULL, '2022-10-22', N'Công An Phường', N'DEMO-DL-0025', 'A1', N'Công An Thành Phố', '2023-8-22', 'B2', 2, 2, '', '2023-10-22', 0, '0203B2', '26')

INSERT [dbo].[Member] ([memberID],  [dob], [gender], [nationality], [nation], [temporaryAddress], [residenceAddress], [identityCardNumber],
							[passport], [cardProvidedDate], [cardProvidedLocation], [drivingLicenseNumber], [drivingLicenseTier],
								[drivingLicenseProvider], [drivingLicenseProvidedDate], [drivingTestTier],[integratedDrivingLicense],
									[revokedDrivingLicense], [relatedDocument], [registrationDate], [isPaid], [courseID], [userID])
		VALUES('28', N'1998-04-28', N'Nam', N'Việt Nam', '', N'Số 28 Đường Demo, Phường Mẫu, TP. Hồ Chí Minh', N'Số 28 Đường Demo, Phường Mẫu, TP. Hồ Chí Minh', N'000000000028', NULL, '2022-10-22', N'Công An Phường', N'DEMO-DL-0028', 'A1', N'Công An Thành Phố', '2023-8-22', 'B2', 2, 2, '', '2023-10-22', 1, '1201B2', '37')

INSERT [dbo].[Member] ([memberID],  [dob], [gender], [nationality], [nation], [temporaryAddress], [residenceAddress], [identityCardNumber],
							[passport], [cardProvidedDate], [cardProvidedLocation], [drivingLicenseNumber], [drivingLicenseTier],
								[drivingLicenseProvider], [drivingLicenseProvidedDate], [drivingTestTier],[integratedDrivingLicense],
									[revokedDrivingLicense], [relatedDocument], [registrationDate], [isPaid], [courseID], [userID])
		VALUES('29', N'1998-05-01', N'Nam', N'Việt Nam', '', N'Số 29 Đường Demo, Phường Mẫu, TP. Hồ Chí Minh', N'Số 29 Đường Demo, Phường Mẫu, TP. Hồ Chí Minh', N'000000000029', NULL, '2022-10-22', N'Công An Phường', N'DEMO-DL-0029', 'A1', N'Công An Thành Phố', '2023-8-22', 'B2', 2, 2, '', '2023-10-22', 1, '1201B2', '38')

SET IDENTITY_INSERT [dbo].[Member] OFF

/*-- Add data: Student (5 enrolled in 1201B2) --*/
INSERT [dbo].[Student] ([studentID], [memberID], [courseID], [totalKm], [totalHour], [pass])
VALUES
    ('1201B2.01', 1,  N'1201B2', 0, 0, NULL),
    ('1201B2.02', 2,  N'1201B2', 0, 0, NULL),
    ('1201B2.03', 3,  N'1201B2', 0, 0, NULL),
    ('1201B2.04', 28, N'1201B2', 0, 0, NULL),
    ('1201B2.05', 29, N'1201B2', 0, 0, NULL);

/* Add data: Staff */
SET IDENTITY_INSERT [dbo].[Staff] ON

INSERT [dbo].[Staff] ([staffID], [userID]) VALUES(1, 32)

INSERT [dbo].[Staff] ([staffID], [userID]) VALUES(2, 33)

INSERT [dbo].[Staff] ([staffID], [userID]) VALUES(3, 34)

INSERT [dbo].[Staff] ([staffID], [userID]) VALUES(4, 35)

INSERT [dbo].[Staff] ([staffID], [userID]) VALUES(5, 36)

SET IDENTITY_INSERT [dbo].[Staff] OFF

/* Add data: News */
SET IDENTITY_INSERT [dbo].[News] ON

INSERT [dbo].[News] ([newsID], [title], [content], [createdTime], [status], [staffID])
	VALUES(1, N'Hướng dẫn đăng kí khóa học trên hệ thống', N'Bước 1:, Bước 2: Bước 3:, Bước 4:', '2023-10-22', 1, 1)

SET IDENTITY_INSERT [dbo].[News] OFF

/* Add data: Mentor */
SET IDENTITY_INSERT [dbo].[Mentor] ON

INSERT [dbo].[Mentor] ([mentorID], [residenceAddress], [userID], [isTeachingPractice], [isTeachingTheory], [currentCourse])
	VALUES (1, N'Khu Giảng Viên Demo 1, Trung tâm FDriving', 27, 1, 1, '1201B2')

INSERT [dbo].[Mentor] ([mentorID], [residenceAddress], [userID], [isTeachingPractice], [isTeachingTheory], [currentCourse])
	VALUES (2, N'Khu Giảng Viên Demo 2, Trung tâm FDriving', 28, 1, 0, '1201B2')

INSERT [dbo].[Mentor] ([mentorID], [residenceAddress], [userID], [isTeachingPractice], [isTeachingTheory])
	VALUES (3, N'Khu Giảng Viên Demo 3, Trung tâm FDriving', 29, 1, 0)

INSERT [dbo].[Mentor] ([mentorID], [residenceAddress], [userID], [isTeachingPractice], [isTeachingTheory])
	VALUES (4, N'Khu Giảng Viên Demo 4, Trung tâm FDriving', 30, 0, 1)

INSERT [dbo].[Mentor] ([mentorID], [residenceAddress], [userID], [isTeachingPractice], [isTeachingTheory])
	VALUES (5, N'Khu Giảng Viên Demo 5, Trung tâm FDriving', 31, 0, 1)

SET IDENTITY_INSERT [dbo].[Mentor] OFF

/*-- Add data: Class (9 active Theory Classes + 19 active Practice Classes = 28 total) --*/
SET IDENTITY_INSERT [dbo].[Class] ON;
INSERT [dbo].[Class] ([classID], [mentorID], [courseID], [isTheoryClass], [dayOfWeek], [limitStudent], [shift], [status])
    VALUES (1, 1, N'1201B2', 1, 0, NULL, NULL, 1);
INSERT [dbo].[Class] ([classID], [mentorID], [courseID], [isTheoryClass], [dayOfWeek], [limitStudent], [shift], [status])
    VALUES (2, 4, N'1202B2', 1, 0, NULL, NULL, 1);
INSERT [dbo].[Class] ([classID], [mentorID], [courseID], [isTheoryClass], [dayOfWeek], [limitStudent], [shift], [status])
    VALUES (3, 5, N'1203B2', 1, 0, NULL, NULL, 1);
INSERT [dbo].[Class] ([classID], [mentorID], [courseID], [isTheoryClass], [dayOfWeek], [limitStudent], [shift], [status])
    VALUES (4, 1, N'0101B2', 1, 0, NULL, NULL, 1);
INSERT [dbo].[Class] ([classID], [mentorID], [courseID], [isTheoryClass], [dayOfWeek], [limitStudent], [shift], [status])
    VALUES (5, 4, N'0102B2', 1, 0, NULL, NULL, 1);
INSERT [dbo].[Class] ([classID], [mentorID], [courseID], [isTheoryClass], [dayOfWeek], [limitStudent], [shift], [status])
    VALUES (6, 5, N'0103B2', 1, 0, NULL, NULL, 1);
INSERT [dbo].[Class] ([classID], [mentorID], [courseID], [isTheoryClass], [dayOfWeek], [limitStudent], [shift], [status])
    VALUES (7, 1, N'0201B2', 1, 0, NULL, NULL, 1);
INSERT [dbo].[Class] ([classID], [mentorID], [courseID], [isTheoryClass], [dayOfWeek], [limitStudent], [shift], [status])
    VALUES (8, 4, N'0202B2', 1, 0, NULL, NULL, 1);
INSERT [dbo].[Class] ([classID], [mentorID], [courseID], [isTheoryClass], [dayOfWeek], [limitStudent], [shift], [status])
    VALUES (9, 5, N'0203B2', 1, 0, NULL, NULL, 1);
INSERT [dbo].[Class] ([classID], [mentorID], [courseID], [isTheoryClass], [dayOfWeek], [limitStudent], [shift], [status])
    VALUES (10, 1, N'1201B2', 0, 2, 3, N'Sáng', 1);
INSERT [dbo].[Class] ([classID], [mentorID], [courseID], [isTheoryClass], [dayOfWeek], [limitStudent], [shift], [status])
    VALUES (11, 2, N'1201B2', 0, 4, 3, N'Chiều', 1);
INSERT [dbo].[Class] ([classID], [mentorID], [courseID], [isTheoryClass], [dayOfWeek], [limitStudent], [shift], [status])
    VALUES (12, 3, N'1201B2', 0, 6, 3, N'Sáng', 1);
INSERT [dbo].[Class] ([classID], [mentorID], [courseID], [isTheoryClass], [dayOfWeek], [limitStudent], [shift], [status])
    VALUES (13, 2, N'1202B2', 0, 2, 3, N'Sáng', 1);
INSERT [dbo].[Class] ([classID], [mentorID], [courseID], [isTheoryClass], [dayOfWeek], [limitStudent], [shift], [status])
    VALUES (14, 3, N'1202B2', 0, 4, 3, N'Chiều', 1);
INSERT [dbo].[Class] ([classID], [mentorID], [courseID], [isTheoryClass], [dayOfWeek], [limitStudent], [shift], [status])
    VALUES (15, 3, N'1203B2', 0, 2, 3, N'Sáng', 1);
INSERT [dbo].[Class] ([classID], [mentorID], [courseID], [isTheoryClass], [dayOfWeek], [limitStudent], [shift], [status])
    VALUES (16, 1, N'1203B2', 0, 4, 3, N'Chiều', 1);
INSERT [dbo].[Class] ([classID], [mentorID], [courseID], [isTheoryClass], [dayOfWeek], [limitStudent], [shift], [status])
    VALUES (17, 1, N'0101B2', 0, 2, 3, N'Sáng', 1);
INSERT [dbo].[Class] ([classID], [mentorID], [courseID], [isTheoryClass], [dayOfWeek], [limitStudent], [shift], [status])
    VALUES (18, 2, N'0101B2', 0, 4, 3, N'Chiều', 1);
INSERT [dbo].[Class] ([classID], [mentorID], [courseID], [isTheoryClass], [dayOfWeek], [limitStudent], [shift], [status])
    VALUES (19, 2, N'0102B2', 0, 2, 3, N'Sáng', 1);
INSERT [dbo].[Class] ([classID], [mentorID], [courseID], [isTheoryClass], [dayOfWeek], [limitStudent], [shift], [status])
    VALUES (20, 3, N'0102B2', 0, 4, 3, N'Chiều', 1);
INSERT [dbo].[Class] ([classID], [mentorID], [courseID], [isTheoryClass], [dayOfWeek], [limitStudent], [shift], [status])
    VALUES (21, 3, N'0103B2', 0, 2, 3, N'Sáng', 1);
INSERT [dbo].[Class] ([classID], [mentorID], [courseID], [isTheoryClass], [dayOfWeek], [limitStudent], [shift], [status])
    VALUES (22, 1, N'0103B2', 0, 4, 3, N'Chiều', 1);
INSERT [dbo].[Class] ([classID], [mentorID], [courseID], [isTheoryClass], [dayOfWeek], [limitStudent], [shift], [status])
    VALUES (23, 1, N'0201B2', 0, 2, 3, N'Sáng', 1);
INSERT [dbo].[Class] ([classID], [mentorID], [courseID], [isTheoryClass], [dayOfWeek], [limitStudent], [shift], [status])
    VALUES (24, 2, N'0201B2', 0, 4, 3, N'Chiều', 1);
INSERT [dbo].[Class] ([classID], [mentorID], [courseID], [isTheoryClass], [dayOfWeek], [limitStudent], [shift], [status])
    VALUES (25, 2, N'0202B2', 0, 2, 3, N'Sáng', 1);
INSERT [dbo].[Class] ([classID], [mentorID], [courseID], [isTheoryClass], [dayOfWeek], [limitStudent], [shift], [status])
    VALUES (26, 3, N'0202B2', 0, 4, 3, N'Chiều', 1);
INSERT [dbo].[Class] ([classID], [mentorID], [courseID], [isTheoryClass], [dayOfWeek], [limitStudent], [shift], [status])
    VALUES (27, 3, N'0203B2', 0, 2, 3, N'Sáng', 1);
INSERT [dbo].[Class] ([classID], [mentorID], [courseID], [isTheoryClass], [dayOfWeek], [limitStudent], [shift], [status])
    VALUES (28, 1, N'0203B2', 0, 4, 3, N'Chiều', 1);
SET IDENTITY_INSERT [dbo].[Class] OFF;

/*-- Add data: ClassStudent (5 theory + 5 practice enrollments for 1201B2) --*/
SET IDENTITY_INSERT [dbo].[ClassStudent] ON;
INSERT [dbo].[ClassStudent] ([classStudentID], [classID], [studentID], [status])
VALUES
    (1,  1,  '1201B2.01', 1),
    (2,  1,  '1201B2.02', 1),
    (3,  1,  '1201B2.03', 1),
    (4,  1,  '1201B2.04', 1),
    (5,  1,  '1201B2.05', 1),
    (6,  10, '1201B2.01', 1),
    (7,  10, '1201B2.02', 1),
    (8,  11, '1201B2.03', 1),
    (9,  11, '1201B2.04', 1),
    (10, 12, '1201B2.05', 1);
SET IDENTITY_INSERT [dbo].[ClassStudent] OFF;

SET IDENTITY_INSERT [dbo].[FeedBack] ON

INSERT [dbo].[FeedBack] ([feedBackId], [classStudentID], [comment], [feedBackTime], [status])
	VALUES ('1', '1', N'10 điểm', '2023-11-04', 1)

INSERT [dbo].[FeedBack] ([feedBackId], [classStudentID], [comment], [feedBackTime], [status])
	VALUES ('2', '2', N'Thầy tuyệt quá', '2023-11-04', 1)

INSERT [dbo].[FeedBack] ([feedBackId], [classStudentID], [comment], [feedBackTime], [status])
	VALUES ('3', '3', N'Thầy là nhất', '2023-11-04', 1)

INSERT [dbo].[FeedBack] ([feedBackId], [classStudentID], [comment], [feedBackTime], [status])
	VALUES ('4', '4', N'Thầy là số 1', '2023-11-04', 1)
SET IDENTITY_INSERT [dbo].[FeedBack] OFF

/* Add data: Exam */
SET IDENTITY_INSERT [dbo].[Exam] ON

INSERT [dbo].[Exam] ([examID], [courseID], [staffID], [examName], [examTime], [description], [duration], [limitQuestion], [limitKeyQuestion], [minimumCorrectAnswer], [status])
	VALUES (1, '1201B2', '1', N'Kì thi thử lý thuyết', '2026-12-15T08:00:00', N'Kì thi này ....', 30, 35, 3, 32, 1)

INSERT [dbo].[Exam] ([examID], [courseID], [staffID], [examName], [examTime], [description], [duration], [limitQuestion], [limitKeyQuestion], [minimumCorrectAnswer], [status])
	VALUES (2, '1202B2', '1', N'Kì thi thử lý thuyết', '2026-12-25T08:00:00', N'Kì thi này ....', 30, 35, 3, 32, 1)

SET IDENTITY_INSERT [dbo].[Exam] OFF

SET IDENTITY_INSERT [dbo].[Curriculum] ON

INSERT [dbo].[Curriculum] ([curriculumID], [content], [createTime], [isTheory])
	VALUES (1, N'Hướng dẫn lý thuyết Luật GTĐB, Hỗ trợ học viên cách điểm danh, quét Thẻ và phản hồi thông tin, thời gian', '2023-11-18', 1)

INSERT [dbo].[Curriculum] ([curriculumID], [content], [createTime], [isTheory])
	VALUES (2, N'Hướng dẫn học viên học lý thuyết Phần Quy Tắc chung Luật GTĐB, Phần biển báo hiệu đường bộ, Ôn Luyện', '2023-11-18', 1)

INSERT [dbo].[Curriculum] ([curriculumID], [content], [createTime], [isTheory])
	VALUES (3, N'Hướng dẫn học viên học lý thuyết Phần Nghiệp vụ vận tải, Phần Đạo đức người lái xe, Ôn luyện', '2023-11-18', 1)

INSERT [dbo].[Curriculum] ([curriculumID], [content], [createTime], [isTheory])
	VALUES (4, N'Hướng dẫn học viên học lý thuyết Phần Cấu tạo, sửa chữa thông thường, Ôn luyện', '2023-11-18', 1)

INSERT [dbo].[Curriculum] ([curriculumID], [content], [createTime], [isTheory])
	VALUES (5, N'Hướng dẫn học viên học lý thuyết, ôn phần mềm mô phỏng, Ôn luyện', '2023-11-18', 1)

INSERT [dbo].[Curriculum] ([curriculumID], [content], [createTime], [isTheory])
	VALUES (6, N'Hướng dẫn học viên học lý thuyết, phần giải quyết các tình huống sa hình, Ôn luyện', '2023-11-18', 1)

INSERT [dbo].[Curriculum] ([curriculumID], [content], [createTime], [isTheory])
	VALUES (7, N'Hướng dẫn học viên học lý thuyết, ôn luyện phần mềm mô phỏng, tập cabin, Ôn luyện', '2023-11-18', 1)

SET IDENTITY_INSERT [dbo].[Curriculum] OFF

/* Add data: Invoice */
SET IDENTITY_INSERT [dbo].[Invoice] ON

INSERT [dbo].[Invoice] (InvoiceID, StaffID, MemberID, CourseID, InvoiceTime, AmountPaid, AmountInWords)
VALUES (1, 1, 1, '1201B2', '2023-11-18T10:21:24.763', 22500000, N'Hai mươi hai triệu năm trăm nghìn đồng')

INSERT [dbo].[Invoice] (InvoiceID, StaffID, MemberID, CourseID, InvoiceTime, AmountPaid, AmountInWords)
VALUES (2, 1, 2, '1201B2', '2023-11-18T10:21:24.763', 22500000, N'Hai mươi hai triệu năm trăm nghìn đồng')

INSERT [dbo].[Invoice] (InvoiceID, StaffID, MemberID, CourseID, InvoiceTime, AmountPaid, AmountInWords)
VALUES (3, 1, 3, '1201B2', '2023-11-18T10:21:24.763', 22500000, N'Hai mươi hai triệu năm trăm nghìn đồng')

INSERT [dbo].[Invoice] (InvoiceID, StaffID, MemberID, CourseID, InvoiceTime, AmountPaid, AmountInWords)
VALUES (4, 1, 28, '1201B2', '2023-11-18T10:21:24.763', 22500000, N'Hai mươi hai triệu năm trăm nghìn đồng')

INSERT [dbo].[Invoice] (InvoiceID, StaffID, MemberID, CourseID, InvoiceTime, AmountPaid, AmountInWords)
VALUES (5, 1, 29, '1201B2', '2023-11-18T10:21:24.763', 22500000, N'Hai mươi hai triệu năm trăm nghìn đồng')

SET IDENTITY_INSERT [dbo].[Invoice] OFF;

/*=============================================================================
  BEGIN: DEMO TEST RESULTS SEED (SAFE TO RERUN)
  - Full rebuild: this section runs automatically after the base sample data.
  - Existing database: execute from the SET NOCOUNT ON; line below only.
=============================================================================*/

SET NOCOUNT ON;

    PRINT N'[DEMO REBUILD] Phase 3A complete (uncommitted): base demo data seeded.';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0
        ROLLBACK TRANSACTION;
    SET NOEXEC ON;
    THROW;
END CATCH;
GO

-- ============================================================================
-- PHASE 3B: SEED 10 DEMO TEST RECORDS FOR 1201B2 (INSIDE DemoRebuildTx)
-- ============================================================================
IF @@TRANCOUNT = 0 OR XACT_STATE() <> 1
BEGIN
    RAISERROR(N'[ABORT] Outer DemoRebuildTx transaction is no longer active. Stopping immediately without committing.', 16, 1);
    SET NOEXEC ON;
    RETURN;
END;

BEGIN TRY
    BEGIN TRANSACTION;

    IF OBJECT_ID(N'dbo.Test', N'U') IS NULL
        THROW 51000, 'dbo.Test does not exist in database DrivingLicense.', 1;

    IF COL_LENGTH(N'dbo.Test', N'studentID') IS NULL
       OR COL_LENGTH(N'dbo.Test', N'examID') IS NULL
       OR COL_LENGTH(N'dbo.Test', N'score') IS NULL
       OR COL_LENGTH(N'dbo.Test', N'pass') IS NULL
        THROW 51001, 'dbo.Test is missing one or more expected columns: studentID, examID, score, pass.', 1;

    IF OBJECT_ID(N'dbo.Student', N'U') IS NULL
       OR COL_LENGTH(N'dbo.Student', N'courseID') IS NULL
        THROW 51002, 'dbo.Student or dbo.Student.courseID is missing.', 1;

    IF OBJECT_ID(N'dbo.Exam', N'U') IS NULL
       OR COL_LENGTH(N'dbo.Exam', N'courseID') IS NULL
        THROW 51003, 'dbo.Exam or dbo.Exam.courseID is missing.', 1;

    DECLARE @HasCreateTime bit =
        CASE WHEN COL_LENGTH(N'dbo.Test', N'createTime') IS NOT NULL THEN 1 ELSE 0 END;
    DECLARE @HasTestTime bit =
        CASE WHEN COL_LENGTH(N'dbo.Test', N'testTime') IS NOT NULL THEN 1 ELSE 0 END;
    DECLARE @HasTestName bit =
        CASE WHEN COL_LENGTH(N'dbo.Test', N'testName') IS NOT NULL THEN 1 ELSE 0 END;

    IF @HasCreateTime = 0 AND @HasTestTime = 0
        THROW 51004, 'dbo.Test has neither createTime nor testTime. Review the actual schema before inserting.', 1;

    /*
       Fail safely if this database has another required column that this
       seed script does not know how to populate.
    */
    DECLARE @MissingRequiredColumns nvarchar(max);

    SELECT @MissingRequiredColumns =
        STRING_AGG(CONVERT(nvarchar(max), QUOTENAME(c.name)), N', ')
    FROM sys.columns AS c
    WHERE c.object_id = OBJECT_ID(N'dbo.Test')
      AND c.is_nullable = 0
      AND c.is_identity = 0
      AND c.is_computed = 0
      AND c.generated_always_type = 0
      AND c.system_type_id <> 189 -- rowversion/timestamp
      AND c.default_object_id = 0
      AND c.name NOT IN
          (N'studentID', N'examID', N'score', N'pass',
           N'createTime', N'testTime', N'testName');

    IF @MissingRequiredColumns IS NOT NULL
    BEGIN
        DECLARE @SchemaError nvarchar(2048) =
            N'dbo.Test has additional required column(s) not covered by this script: '
            + @MissingRequiredColumns
            + N'. No rows were inserted.';
        THROW 51005, @SchemaError, 1;
    END;

    CREATE TABLE #DemoTestSeed
    (
        studentID varchar(10) NOT NULL,
        examID int NOT NULL,
        score smallint NOT NULL,
        isPassed bit NOT NULL,
        testAt datetime2(0) NOT NULL,
        testName nvarchar(200) NOT NULL
    );

    /*
       Exam 1:
         courseID = 1201B2
         limitQuestion = 35
         minimumCorrectAnswer = 32

       Therefore these demo scores are counts of correct answers out of 35,
       and pass is 1 when score >= 32.
    */
    INSERT INTO #DemoTestSeed
        (studentID, examID, score, isPassed, testAt, testName)
    VALUES
        ('1201B2.01', 1, 34, 1, '2026-12-16T08:05:00', N'Kì thi thử lý thuyết'),
        ('1201B2.02', 1, 29, 0, '2026-12-16T08:20:00', N'Kì thi thử lý thuyết'),
        ('1201B2.03', 1, 35, 1, '2026-12-16T08:45:00', N'Kì thi thử lý thuyết'),
        ('1201B2.04', 1, 31, 0, '2026-12-16T09:10:00', N'Kì thi thử lý thuyết'),
        ('1201B2.05', 1, 32, 1, '2026-12-16T09:30:00', N'Kì thi thử lý thuyết'),
        ('1201B2.01', 1, 30, 0, '2026-12-17T14:10:00', N'Kì thi thử lý thuyết'),
        ('1201B2.02', 1, 33, 1, '2026-12-18T08:50:00', N'Kì thi thử lý thuyết'),
        ('1201B2.03', 1, 28, 0, '2023-11-11T10:15:00', N'Kì thi thử lý thuyết'),
        ('1201B2.04', 1, 34, 1, '2023-11-12T09:05:00', N'Kì thi thử lý thuyết'),
        ('1201B2.05', 1, 35, 1, '2023-11-13T13:40:00', N'Kì thi thử lý thuyết');

    DECLARE @EligibleRows int;

    SELECT @EligibleRows = COUNT(*)
    FROM #DemoTestSeed AS s
    INNER JOIN dbo.Student AS st
        ON st.studentID = s.studentID
    INNER JOIN dbo.Exam AS e
        ON e.examID = s.examID
       AND e.courseID = st.courseID;

    IF @EligibleRows = 0
        THROW 51006, 'No matching existing Student + Exam rows were found. Expected students 1201B2.01-05 and Exam 1 for the same course. No rows were inserted.', 1;

    DECLARE @InsertColumns nvarchar(max) =
        N'[studentID], [examID], [score], [pass]';
    DECLARE @SelectColumns nvarchar(max) =
        N's.studentID, s.examID, s.score, s.isPassed';
    DECLARE @DuplicatePredicate nvarchar(max) =
        N't.studentID = s.studentID
          AND t.examID = s.examID
          AND t.score = s.score
          AND t.[pass] = s.isPassed';

    IF @HasCreateTime = 1
    BEGIN
        SET @InsertColumns += N', [createTime]';
        SET @SelectColumns += N', s.testAt';
        SET @DuplicatePredicate += N' AND t.[createTime] = s.testAt';
    END;

    IF @HasTestTime = 1
    BEGIN
        SET @InsertColumns += N', [testTime]';
        SET @SelectColumns += N', s.testAt';
        SET @DuplicatePredicate += N' AND t.[testTime] = s.testAt';
    END;

    IF @HasTestName = 1
    BEGIN
        SET @InsertColumns += N', [testName]';
        SET @SelectColumns += N', s.testName';
    END;

    DECLARE @InsertSql nvarchar(max) =
        N'INSERT INTO dbo.Test (' + @InsertColumns + N')
          SELECT ' + @SelectColumns + N'
          FROM #DemoTestSeed AS s
          INNER JOIN dbo.Student AS st
              ON st.studentID = s.studentID
          INNER JOIN dbo.Exam AS e
              ON e.examID = s.examID
             AND e.courseID = st.courseID
          WHERE NOT EXISTS
          (
              SELECT 1
              FROM dbo.Test AS t
              WHERE ' + @DuplicatePredicate + N'
          );
          SET @InsertedRowsOut = @@ROWCOUNT;';

    DECLARE @InsertedRows int = 0;

    EXEC sys.sp_executesql
        @InsertSql,
        N'@InsertedRowsOut int OUTPUT',
        @InsertedRowsOut = @InsertedRows OUTPUT;

    COMMIT TRANSACTION;

    SELECT
        @EligibleRows AS eligibleSeedRows,
        @InsertedRows AS insertedRows,
        (@EligibleRows - @InsertedRows) AS alreadyPresentRows,
        N'dbo.Test only; no StudentAnswer rows were created.' AS result;

    SELECT
        testID,
        studentID,
        examID,
        score,
        [pass],
        CASE
            WHEN @HasCreateTime = 1 THEN N'createTime'
            WHEN @HasTestTime = 1 THEN N'testTime'
            ELSE N'(not available)'
        END AS detectedTimeColumn
    FROM dbo.Test
    WHERE examID = 1
      AND studentID IN ('1201B2.01', '1201B2.02', '1201B2.03', '1201B2.04', '1201B2.05')
    ORDER BY testID;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0
        ROLLBACK TRANSACTION;
    SET NOEXEC ON;
    THROW;
END CATCH;
GO

-- ============================================================================
-- PHASE 4: COMPREHENSIVE PRE-COMMIT VALIDATION & ATOMIC COMMIT
-- ============================================================================
IF @@TRANCOUNT = 0 OR XACT_STATE() <> 1
BEGIN
    RAISERROR(N'[ABORT] Outer DemoRebuildTx transaction is no longer active. Stopping immediately without committing.', 16, 1);
    SET NOEXEC ON;
    RETURN;
END;

BEGIN TRY
    DECLARE @TableCount INT = (SELECT COUNT(*) FROM sys.tables WHERE is_ms_shipped = 0);
    DECLARE @RoleCount INT = (SELECT COUNT(*) FROM [dbo].[Role]);
    DECLARE @UserCount INT = (SELECT COUNT(*) FROM [dbo].[User]);
    DECLARE @DemoPwUsers INT = (SELECT COUNT(*) FROM [dbo].[User] WHERE [password] = N'Demo@123456');
    DECLARE @MemberCount INT = (SELECT COUNT(*) FROM [dbo].[Member]);
    DECLARE @BadMemberRoles INT = (
        SELECT COUNT(*) FROM [dbo].[Member] m
        INNER JOIN [dbo].[User] u ON u.[userID] = m.[userID]
        WHERE u.[roleID] <> 4
    );
    DECLARE @MentorCount INT = (SELECT COUNT(*) FROM [dbo].[Mentor]);
    DECLARE @StaffCount INT = (SELECT COUNT(*) FROM [dbo].[Staff]);
    DECLARE @CourseCount INT = (SELECT COUNT(*) FROM [dbo].[Course] WHERE [status] = 1);
    DECLARE @ExpiredCourses INT = (
        SELECT COUNT(*) FROM [dbo].[Course]
        WHERE [startDate] < '2026-11-28' OR [endDate] <= [startDate]
    );
    DECLARE @CourseDetailsCount INT = (SELECT COUNT(*) FROM [dbo].[CourseDetails]);
    DECLARE @OutOfRangeDetails INT = (
        SELECT COUNT(*) FROM [dbo].[CourseDetails] cd
        INNER JOIN [dbo].[Course] c ON c.[courseID] = cd.[courseID]
        WHERE CAST(cd.[courseTimeStart] AS DATE) < c.[startDate]
           OR CAST(cd.[courseTimeEnd] AS DATE) > c.[endDate]
           OR cd.[courseTimeEnd] < cd.[courseTimeStart]
    );
    DECLARE @TheoryClassCount INT = (SELECT COUNT(*) FROM [dbo].[Class] WHERE [isTheoryClass] = 1 AND [status] = 1);
    DECLARE @PracticeClassCount INT = (SELECT COUNT(*) FROM [dbo].[Class] WHERE [isTheoryClass] = 0 AND [status] = 1);
    DECLARE @CoursesMissingTheory INT = (
        SELECT COUNT(*) FROM [dbo].[Course] c
        WHERE c.[status] = 1
          AND NOT EXISTS (
              SELECT 1 FROM [dbo].[Class] cl
              INNER JOIN [dbo].[Mentor] m ON m.[mentorID] = cl.[mentorID]
              INNER JOIN [dbo].[User] u ON u.[userID] = m.[userID]
              WHERE cl.[courseID] = c.[courseID] AND cl.[isTheoryClass] = 1 AND cl.[status] = 1
                AND m.[isTeachingTheory] = 1 AND u.[status] = 1
          )
    );
    DECLARE @CoursesMissingPractice INT = (
        SELECT COUNT(*) FROM [dbo].[Course] c
        WHERE c.[status] = 1
          AND NOT EXISTS (
              SELECT 1 FROM [dbo].[Class] cl
              INNER JOIN [dbo].[Mentor] m ON m.[mentorID] = cl.[mentorID]
              INNER JOIN [dbo].[User] u ON u.[userID] = m.[userID]
              WHERE cl.[courseID] = c.[courseID] AND cl.[isTheoryClass] = 0 AND cl.[status] = 1
                AND m.[isTeachingPractice] = 1 AND u.[status] = 1
          )
    );
    DECLARE @StudentCount INT = (SELECT COUNT(*) FROM [dbo].[Student]);
    DECLARE @ClassStudentCount INT = (SELECT COUNT(*) FROM [dbo].[ClassStudent]);
    DECLARE @InvoiceCount INT = (SELECT COUNT(*) FROM [dbo].[Invoice]);
    DECLARE @QuestionCount INT = (SELECT COUNT(*) FROM [dbo].[Question]);
    DECLARE @TestCount INT = (SELECT COUNT(*) FROM [dbo].[Test]);
    DECLARE @LessonCount INT = (SELECT COUNT(*) FROM [dbo].[Lesson]);
    DECLARE @BadFkCount INT = (SELECT COUNT(*) FROM sys.foreign_keys WHERE is_disabled = 1 OR is_not_trusted = 1);

    IF @TableCount <> 21 OR @RoleCount <> 4 OR @UserCount <> 38 OR @DemoPwUsers <> 38
       OR @MemberCount <> 27 OR @BadMemberRoles <> 0 OR @MentorCount <> 5 OR @StaffCount <> 5
       OR @CourseCount <> 9 OR @ExpiredCourses <> 0 OR @CourseDetailsCount <> 54 OR @OutOfRangeDetails <> 0
       OR @TheoryClassCount <> 9 OR @PracticeClassCount <> 19
       OR @CoursesMissingTheory <> 0 OR @CoursesMissingPractice <> 0
       OR @StudentCount <> 5 OR @ClassStudentCount <> 10 OR @InvoiceCount <> 5
       OR @QuestionCount <> 600 OR @TestCount <> 10 OR @LessonCount <> 0 OR @BadFkCount <> 0
    BEGIN
        DECLARE @Err NVARCHAR(1200) = CONCAT(
            N'[ABORT] Validation failed -> Tables=', @TableCount, N', Roles=', @RoleCount,
            N', Users=', @UserCount, N', DemoPw=', @DemoPwUsers, N', Members=', @MemberCount,
            N', BadMemberRoles=', @BadMemberRoles, N', Courses=', @CourseCount,
            N', ExpiredCourses=', @ExpiredCourses, N', CourseDetails=', @CourseDetailsCount,
            N', OutOfRangeDetails=', @OutOfRangeDetails, N', TheoryCls=', @TheoryClassCount,
            N', PracticeCls=', @PracticeClassCount, N', MissingTheory=', @CoursesMissingTheory,
            N', MissingPractice=', @CoursesMissingPractice, N', Students=', @StudentCount,
            N', ClassStudents=', @ClassStudentCount, N', Invoices=', @InvoiceCount,
            N', Questions=', @QuestionCount, N', Tests=', @TestCount,
            N', Lessons=', @LessonCount, N', BadFKs=', @BadFkCount
        );
        RAISERROR(@Err, 16, 1);
    END;

    COMMIT TRANSACTION DemoRebuildTx;

    PRINT N'[DEMO REBUILD] COMMITTED SUCCESSFULLY: All 21 tables, future-dated 2026-2027 courses, theory+practice classes, and 23 validation checks passed.';

    SELECT
        @TableCount AS Tables, @RoleCount AS Roles, @UserCount AS Users,
        @MemberCount AS Members, @BadMemberRoles AS BadMemberRoles,
        @MentorCount AS Mentors, @StaffCount AS Staff,
        @CourseCount AS ActiveCourses, @ExpiredCourses AS ExpiredCourses,
        @CourseDetailsCount AS CourseDetails, @OutOfRangeDetails AS OutOfRangeDetails,
        @TheoryClassCount AS TheoryClasses, @PracticeClassCount AS PracticeClasses,
        @CoursesMissingTheory AS CoursesMissingTheory, @CoursesMissingPractice AS CoursesMissingPractice,
        @StudentCount AS Students, @ClassStudentCount AS ClassStudents,
        @InvoiceCount AS Invoices, @QuestionCount AS Questions, @TestCount AS Tests,
        @LessonCount AS Lessons, @BadFkCount AS BadFKs;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0
        ROLLBACK TRANSACTION;
    SET NOEXEC ON;
    THROW;
END CATCH;
GO

SET NOEXEC OFF;
GO
