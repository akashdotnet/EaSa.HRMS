/* ============================================================================
   Fix Recruitment Schema - Add missing tables and columns
   This migration fixes the mismatch between the C# code and the database schema
   ============================================================================ */

SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

IF NOT EXISTS (SELECT 1 FROM sys.schemas WHERE name = N'recruitment')
BEGIN
	EXEC(N'CREATE SCHEMA [recruitment];');
END
GO

-- Add PipelineStages table (used for job application workflow)
IF OBJECT_ID(N'[recruitment].[PipelineStages]', N'U') IS NULL
BEGIN
	CREATE TABLE [recruitment].[PipelineStages] (
		StageId       BIGINT IDENTITY(1,1) NOT NULL,
		JobId         BIGINT               NOT NULL,
		StageName     NVARCHAR(100)        NOT NULL,
		OrderIndex    INT                  NOT NULL,
		CreatedAtUtc  DATETIME2(3)         NOT NULL CONSTRAINT DF_PipelineStages_CreatedAtUtc DEFAULT (SYSUTCDATETIME()),
		CONSTRAINT PK_PipelineStages PRIMARY KEY CLUSTERED (StageId),
		CONSTRAINT FK_PipelineStages_Jobs FOREIGN KEY (JobId) REFERENCES [recruitment].[Jobs](JobId),
		CONSTRAINT UQ_PipelineStages_Job_Order UNIQUE (JobId, OrderIndex)
	);
	CREATE INDEX IX_PipelineStages_JobId ON [recruitment].[PipelineStages](JobId);
END
GO

-- Add ApplicationStageLogs table (tracks stage changes for applications)
IF OBJECT_ID(N'[recruitment].[ApplicationStageLogs]', N'U') IS NULL
BEGIN
	CREATE TABLE [recruitment].[ApplicationStageLogs] (
		LogId         BIGINT IDENTITY(1,1) NOT NULL,
		ApplicationId BIGINT               NOT NULL,
		FromStageId   BIGINT               NULL,
		ToStageId     BIGINT               NOT NULL,
		Notes         NVARCHAR(MAX)        NULL,
		ChangedAtUtc  DATETIME2(3)         NOT NULL CONSTRAINT DF_ApplicationStageLogs_ChangedAtUtc DEFAULT (SYSUTCDATETIME()),
		CONSTRAINT PK_ApplicationStageLogs PRIMARY KEY CLUSTERED (LogId),
		CONSTRAINT FK_ApplicationStageLogs_Apps FOREIGN KEY (ApplicationId) REFERENCES [recruitment].[Applications](ApplicationId),
		CONSTRAINT FK_ApplicationStageLogs_FromStage FOREIGN KEY (FromStageId) REFERENCES [recruitment].[PipelineStages](StageId),
		CONSTRAINT FK_ApplicationStageLogs_ToStage FOREIGN KEY (ToStageId) REFERENCES [recruitment].[PipelineStages](StageId)
	);
	CREATE INDEX IX_ApplicationStageLogs_ApplicationId ON [recruitment].[ApplicationStageLogs](ApplicationId);
END
GO

-- Add missing columns to Applications table if they don't exist
IF COL_LENGTH(N'[recruitment].[Applications]', N'CurrentStageId') IS NULL
BEGIN
	ALTER TABLE [recruitment].[Applications] ADD CurrentStageId BIGINT NULL;
	ALTER TABLE [recruitment].[Applications] ADD CONSTRAINT FK_Applications_CurrentStage
		FOREIGN KEY (CurrentStageId) REFERENCES [recruitment].[PipelineStages](StageId);
END
GO

IF COL_LENGTH(N'[recruitment].[Applications]', N'MatchScore') IS NULL
BEGIN
	ALTER TABLE [recruitment].[Applications] ADD MatchScore DECIMAL(5,2) NULL;
END
GO

-- Add missing columns to Interviews table if they don't exist
IF COL_LENGTH(N'[recruitment].[Interviews]', N'ScheduledAtUtc') IS NULL
	ALTER TABLE [recruitment].[Interviews] ADD ScheduledAtUtc DATETIME2(3) NULL;
GO

IF COL_LENGTH(N'[recruitment].[Interviews]', N'DurationMinutes') IS NULL
	ALTER TABLE [recruitment].[Interviews] ADD DurationMinutes INT NULL;
GO

IF COL_LENGTH(N'[recruitment].[Interviews]', N'MeetingLink') IS NULL
	ALTER TABLE [recruitment].[Interviews] ADD MeetingLink NVARCHAR(500) NULL;
GO

IF COL_LENGTH(N'[recruitment].[Interviews]', N'RoundName') IS NULL
	ALTER TABLE [recruitment].[Interviews] ADD RoundName NVARCHAR(150) NULL;
GO

IF COL_LENGTH(N'[recruitment].[Interviews]', N'Location') IS NULL
	ALTER TABLE [recruitment].[Interviews] ADD Location NVARCHAR(200) NULL;
GO

-- Preserve legacy JoiningDate as JoiningDateActual if both need to coexist
IF COL_LENGTH(N'[recruitment].[Offers]', N'JoiningDate') IS NOT NULL
   AND COL_LENGTH(N'[recruitment].[Offers]', N'JoiningDateActual') IS NULL
BEGIN
	EXEC sp_rename N'[recruitment].[Offers].[JoiningDate]', N'JoiningDateActual', N'COLUMN';
END
GO

-- Add columns to Offers if they don't exist
IF COL_LENGTH(N'[recruitment].[Offers]', N'OfferedSalary') IS NULL
	ALTER TABLE [recruitment].[Offers] ADD OfferedSalary DECIMAL(18,2) NULL;
GO

IF COL_LENGTH(N'[recruitment].[Offers]', N'JoiningDate') IS NULL
	ALTER TABLE [recruitment].[Offers] ADD JoiningDate DATE NULL;
GO

IF COL_LENGTH(N'[recruitment].[Offers]', N'ExpiryDate') IS NULL
	ALTER TABLE [recruitment].[Offers] ADD ExpiryDate DATE NULL;
GO

IF COL_LENGTH(N'[recruitment].[Offers]', N'OfferLetterUrl') IS NULL
	ALTER TABLE [recruitment].[Offers] ADD OfferLetterUrl NVARCHAR(1000) NULL;
GO

IF COL_LENGTH(N'[recruitment].[Offers]', N'SentAtUtc') IS NULL
	ALTER TABLE [recruitment].[Offers] ADD SentAtUtc DATETIME2(3) NULL;
GO

IF COL_LENGTH(N'[recruitment].[Offers]', N'RespondedAtUtc') IS NULL
	ALTER TABLE [recruitment].[Offers] ADD RespondedAtUtc DATETIME2(3) NULL;
GO

-- Add missing columns to Candidates
IF COL_LENGTH(N'[recruitment].[Candidates]', N'LinkedInUrl') IS NULL
	ALTER TABLE [recruitment].[Candidates] ADD LinkedInUrl NVARCHAR(500) NULL;
GO

IF COL_LENGTH(N'[recruitment].[Candidates]', N'PortfolioUrl') IS NULL
	ALTER TABLE [recruitment].[Candidates] ADD PortfolioUrl NVARCHAR(500) NULL;
GO

IF COL_LENGTH(N'[recruitment].[Candidates]', N'ResumeUrl') IS NULL
	ALTER TABLE [recruitment].[Candidates] ADD ResumeUrl NVARCHAR(1000) NULL;
GO

IF COL_LENGTH(N'[recruitment].[Candidates]', N'Source') IS NULL
	ALTER TABLE [recruitment].[Candidates] ADD Source NVARCHAR(100) NULL;
GO

-- Add missing columns to CandidateDocuments
IF COL_LENGTH(N'[recruitment].[CandidateDocuments]', N'FileUrl') IS NULL
	ALTER TABLE [recruitment].[CandidateDocuments] ADD FileUrl NVARCHAR(1000) NULL;
GO

-- Add missing columns to JobRequisitions
IF COL_LENGTH(N'[recruitment].[JobRequisitions]', N'Title') IS NULL
	ALTER TABLE [recruitment].[JobRequisitions] ADD Title NVARCHAR(200) NULL;
GO

IF COL_LENGTH(N'[recruitment].[JobRequisitions]', N'Headcount') IS NULL
	ALTER TABLE [recruitment].[JobRequisitions] ADD Headcount INT NULL;
GO

IF COL_LENGTH(N'[recruitment].[JobRequisitions]', N'BudgetMin') IS NULL
	ALTER TABLE [recruitment].[JobRequisitions] ADD BudgetMin DECIMAL(18,2) NULL;
GO

IF COL_LENGTH(N'[recruitment].[JobRequisitions]', N'BudgetMax') IS NULL
	ALTER TABLE [recruitment].[JobRequisitions] ADD BudgetMax DECIMAL(18,2) NULL;
GO

-- Add missing columns to Jobs
IF COL_LENGTH(N'[recruitment].[Jobs]', N'Slug') IS NULL
	ALTER TABLE [recruitment].[Jobs] ADD Slug NVARCHAR(300) NULL;
GO

IF COL_LENGTH(N'[recruitment].[Jobs]', N'ClosingDate') IS NULL
	ALTER TABLE [recruitment].[Jobs] ADD ClosingDate DATE NULL;
GO

IF COL_LENGTH(N'[recruitment].[Jobs]', N'PublishedAtUtc') IS NULL
	ALTER TABLE [recruitment].[Jobs] ADD PublishedAtUtc DATETIME2(3) NULL;
GO

IF COL_LENGTH(N'[recruitment].[Jobs]', N'Requirements') IS NULL
	ALTER TABLE [recruitment].[Jobs] ADD Requirements NVARCHAR(MAX) NULL;
GO

IF COL_LENGTH(N'[recruitment].[Jobs]', N'Location') IS NULL
	ALTER TABLE [recruitment].[Jobs] ADD Location NVARCHAR(100) NULL;
GO

IF COL_LENGTH(N'[recruitment].[Jobs]', N'EmploymentType') IS NULL
	ALTER TABLE [recruitment].[Jobs] ADD EmploymentType NVARCHAR(30) NULL;
GO

IF COL_LENGTH(N'[recruitment].[InterviewFeedback]', N'Strengths') IS NULL
	ALTER TABLE [recruitment].[InterviewFeedback] ADD Strengths NVARCHAR(MAX) NULL;
GO

IF COL_LENGTH(N'[recruitment].[InterviewFeedback]', N'Concerns') IS NULL
	ALTER TABLE [recruitment].[InterviewFeedback] ADD Concerns NVARCHAR(MAX) NULL;
GO

IF COL_LENGTH(N'[recruitment].[InterviewFeedback]', N'InterviewerUserId') IS NULL
	ALTER TABLE [recruitment].[InterviewFeedback] ADD InterviewerUserId BIGINT NULL;
GO

PRINT 'Recruitment schema migration completed successfully';
GO