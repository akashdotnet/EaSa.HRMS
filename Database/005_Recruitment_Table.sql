-- ============================================================
-- HRMS Recruitment Module - SQL Server Schema Script
-- ============================================================

-- 1. JobRequisitions
CREATE TABLE JobRequisitions (
    Id              UNIQUEIDENTIFIER NOT NULL DEFAULT NEWID(),
    DepartmentId    UNIQUEIDENTIFIER NOT NULL, -- FK to Core HRMS Departments
    RequestedById   UNIQUEIDENTIFIER NOT NULL, -- FK to Core HRMS Users/Employees
    Title           NVARCHAR(150)    NOT NULL,
    Headcount       INT              NOT NULL DEFAULT 1,
    BudgetMin       DECIMAL(18, 2)   NOT NULL,
    BudgetMax       DECIMAL(18, 2)   NOT NULL,
    Status          NVARCHAR(30)     NOT NULL DEFAULT 'Draft', -- Draft, PendingApproval, Approved, Rejected
    CreatedAt       DATETIME2        NOT NULL DEFAULT GETUTCDATE(),
    UpdatedAt       DATETIME2        NULL,
    CreatedBy       UNIQUEIDENTIFIER NULL,
    IsDeleted       BIT              NOT NULL DEFAULT 0,

    CONSTRAINT PK_JobRequisitions PRIMARY KEY (Id),
    CONSTRAINT CK_JobRequisitions_Headcount CHECK (Headcount > 0),
    CONSTRAINT CK_JobRequisitions_Budget CHECK (BudgetMax >= BudgetMin)
);
GO

-- 2. JobPostings
CREATE TABLE JobPostings (
    Id              UNIQUEIDENTIFIER NOT NULL DEFAULT NEWID(),
    RequisitionId   UNIQUEIDENTIFIER NOT NULL,
    Title           NVARCHAR(150)    NOT NULL,
    Slug            NVARCHAR(180)    NOT NULL,
    Description     NVARCHAR(MAX)    NOT NULL,
    Requirements    NVARCHAR(MAX)    NULL,
    Location        NVARCHAR(100)    NOT NULL,
    EmploymentType  NVARCHAR(30)     NOT NULL, -- FullTime, PartTime, Contract, Internship
    Status          NVARCHAR(30)     NOT NULL DEFAULT 'Open', -- Open, Paused, Closed
    PublishedAt     DATETIME2        NULL,
    ClosingDate     DATETIME2        NULL,
    CreatedAt       DATETIME2        NOT NULL DEFAULT GETUTCDATE(),
    UpdatedAt       DATETIME2        NULL,
    IsDeleted       BIT              NOT NULL DEFAULT 0,

    CONSTRAINT PK_JobPostings PRIMARY KEY (Id),
    CONSTRAINT UQ_JobPostings_Slug UNIQUE (Slug),
    CONSTRAINT FK_JobPostings_Requisition FOREIGN KEY (RequisitionId)
        REFERENCES JobRequisitions(Id)
);
GO

-- 3. PipelineStages
CREATE TABLE PipelineStages (
    Id              UNIQUEIDENTIFIER NOT NULL DEFAULT NEWID(),
    JobPostingId    UNIQUEIDENTIFIER NOT NULL,
    Name            NVARCHAR(50)     NOT NULL, -- Applied, Screening, Tech Round, HR Round, Offer
    OrderIndex      INT              NOT NULL,
    IsFinal         BIT              NOT NULL DEFAULT 0,
    CreatedAt       DATETIME2        NOT NULL DEFAULT GETUTCDATE(),
    UpdatedAt       DATETIME2        NULL,
    IsDeleted       BIT              NOT NULL DEFAULT 0,

    CONSTRAINT PK_PipelineStages PRIMARY KEY (Id),
    CONSTRAINT FK_PipelineStages_JobPosting FOREIGN KEY (JobPostingId)
        REFERENCES JobPostings(Id) ON DELETE CASCADE
);
GO

-- 4. Candidates
CREATE TABLE Candidates (
    Id              UNIQUEIDENTIFIER NOT NULL DEFAULT NEWID(),
    FirstName       NVARCHAR(100)    NOT NULL,
    LastName        NVARCHAR(100)    NOT NULL,
    Email           NVARCHAR(256)    NOT NULL,
    Phone           NVARCHAR(20)     NOT NULL,
    LinkedInUrl     NVARCHAR(500)    NULL,
    PortfolioUrl    NVARCHAR(500)    NULL,
    ResumeUrl       NVARCHAR(500)    NOT NULL,
    Source          NVARCHAR(30)     NOT NULL DEFAULT 'CareerPage', -- CareerPage, LinkedIn, Referral, Agency
    CreatedAt       DATETIME2        NOT NULL DEFAULT GETUTCDATE(),
    UpdatedAt       DATETIME2        NULL,
    IsDeleted       BIT              NOT NULL DEFAULT 0,

    CONSTRAINT PK_Candidates PRIMARY KEY (Id),
    CONSTRAINT UQ_Candidates_Email UNIQUE (Email)
);
GO

-- 5. JobApplications
CREATE TABLE JobApplications (
    Id              UNIQUEIDENTIFIER NOT NULL DEFAULT NEWID(),
    JobPostingId    UNIQUEIDENTIFIER NOT NULL,
    CandidateId     UNIQUEIDENTIFIER NOT NULL,
    CurrentStageId  UNIQUEIDENTIFIER NOT NULL,
    Status          NVARCHAR(30)     NOT NULL DEFAULT 'Active', -- Active, Hired, Rejected, Withdrawn
    MatchScore      DECIMAL(5, 2)    NULL,
    AppliedAt       DATETIME2        NOT NULL DEFAULT GETUTCDATE(),
    UpdatedAt       DATETIME2        NULL,
    IsDeleted       BIT              NOT NULL DEFAULT 0,

    CONSTRAINT PK_JobApplications PRIMARY KEY (Id),
    CONSTRAINT UQ_JobApplications_Job_Candidate UNIQUE (JobPostingId, CandidateId),
    CONSTRAINT FK_JobApplications_JobPosting FOREIGN KEY (JobPostingId)
        REFERENCES JobPostings(Id),
    CONSTRAINT FK_JobApplications_Candidate FOREIGN KEY (CandidateId)
        REFERENCES Candidates(Id),
    CONSTRAINT FK_JobApplications_CurrentStage FOREIGN KEY (CurrentStageId)
        REFERENCES PipelineStages(Id)
);
GO

-- 6. ApplicationStageLogs
CREATE TABLE ApplicationStageLogs (
    Id              UNIQUEIDENTIFIER NOT NULL DEFAULT NEWID(),
    ApplicationId   UNIQUEIDENTIFIER NOT NULL,
    FromStageId     UNIQUEIDENTIFIER NULL,
    ToStageId       UNIQUEIDENTIFIER NOT NULL,
    MovedByUserId   UNIQUEIDENTIFIER NOT NULL, -- FK to Core HRMS Users
    Notes           NVARCHAR(500)    NULL,
    ChangedAt       DATETIME2        NOT NULL DEFAULT GETUTCDATE(),

    CONSTRAINT PK_ApplicationStageLogs PRIMARY KEY (Id),
    CONSTRAINT FK_ApplicationStageLogs_Application FOREIGN KEY (ApplicationId)
        REFERENCES JobApplications(Id) ON DELETE CASCADE,
    CONSTRAINT FK_ApplicationStageLogs_FromStage FOREIGN KEY (FromStageId)
        REFERENCES PipelineStages(Id),
    CONSTRAINT FK_ApplicationStageLogs_ToStage FOREIGN KEY (ToStageId)
        REFERENCES PipelineStages(Id)
);
GO

-- 7. Interviews
CREATE TABLE Interviews (
    Id              UNIQUEIDENTIFIER NOT NULL DEFAULT NEWID(),
    ApplicationId   UNIQUEIDENTIFIER NOT NULL,
    RoundName       NVARCHAR(100)    NOT NULL,
    ScheduledAt     DATETIME2        NOT NULL,
    DurationMinutes INT              NOT NULL DEFAULT 45,
    MeetingLink     NVARCHAR(500)    NULL,
    Location        NVARCHAR(200)    NULL,
    Status          NVARCHAR(30)     NOT NULL DEFAULT 'Scheduled', -- Scheduled, Completed, Cancelled, NoShow
    CreatedAt       DATETIME2        NOT NULL DEFAULT GETUTCDATE(),
    UpdatedAt       DATETIME2        NULL,
    IsDeleted       BIT              NOT NULL DEFAULT 0,

    CONSTRAINT PK_Interviews PRIMARY KEY (Id),
    CONSTRAINT FK_Interviews_Application FOREIGN KEY (ApplicationId)
        REFERENCES JobApplications(Id) ON DELETE CASCADE
);
GO

-- 8. InterviewPanelists (Many-to-Many Join Table)
CREATE TABLE InterviewPanelists (
    InterviewId       UNIQUEIDENTIFIER NOT NULL,
    InterviewerUserId UNIQUEIDENTIFIER NOT NULL, -- FK to Core HRMS Users/Employees
    Role              NVARCHAR(30)     NOT NULL DEFAULT 'Panelist', -- Lead, Panelist, Shadow

    CONSTRAINT PK_InterviewPanelists PRIMARY KEY (InterviewId, InterviewerUserId),
    CONSTRAINT FK_InterviewPanelists_Interview FOREIGN KEY (InterviewId)
        REFERENCES Interviews(Id) ON DELETE CASCADE
);
GO

-- 9. InterviewFeedbacks
CREATE TABLE InterviewFeedbacks (
    Id                UNIQUEIDENTIFIER NOT NULL DEFAULT NEWID(),
    InterviewId       UNIQUEIDENTIFIER NOT NULL,
    InterviewerUserId UNIQUEIDENTIFIER NOT NULL, -- FK to Core HRMS Users/Employees
    Rating            INT              NOT NULL,
    Strengths         NVARCHAR(MAX)    NULL,
    Concerns          NVARCHAR(MAX)    NULL,
    Recommendation    NVARCHAR(30)     NOT NULL, -- StrongHire, Hire, NoHire, StrongNoHire
    SubmittedAt       DATETIME2        NOT NULL DEFAULT GETUTCDATE(),

    CONSTRAINT PK_InterviewFeedbacks PRIMARY KEY (Id),
    CONSTRAINT CK_InterviewFeedbacks_Rating CHECK (Rating BETWEEN 1 AND 5),
    CONSTRAINT FK_InterviewFeedbacks_Interview FOREIGN KEY (InterviewId)
        REFERENCES Interviews(Id) ON DELETE CASCADE
);
GO

-- 10. JobOffers
CREATE TABLE JobOffers (
    Id              UNIQUEIDENTIFIER NOT NULL DEFAULT NEWID(),
    ApplicationId   UNIQUEIDENTIFIER NOT NULL,
    OfferedSalary   DECIMAL(18, 2)   NOT NULL,
    JoiningDate     DATE             NOT NULL,
    ExpiryDate      DATE             NOT NULL,
    OfferLetterUrl  NVARCHAR(500)    NULL,
    Status          NVARCHAR(30)     NOT NULL DEFAULT 'Draft', -- Draft, Sent, Accepted, Declined, Expired
    SentAt          DATETIME2        NULL,
    RespondedAt     DATETIME2        NULL,
    CreatedAt       DATETIME2        NOT NULL DEFAULT GETUTCDATE(),
    UpdatedAt       DATETIME2        NULL,
    IsDeleted       BIT              NOT NULL DEFAULT 0,

    CONSTRAINT PK_JobOffers PRIMARY KEY (Id),
    CONSTRAINT FK_JobOffers_Application FOREIGN KEY (ApplicationId)
        REFERENCES JobApplications(Id)
);
GO

-- 11. CandidateDocuments
CREATE TABLE CandidateDocuments (
    Id                 UNIQUEIDENTIFIER NOT NULL DEFAULT NEWID(),
    CandidateId        UNIQUEIDENTIFIER NOT NULL,
    DocumentType       NVARCHAR(50)     NOT NULL, -- ID Proof, Relieving Letter, Payslip, Degree
    FileUrl            NVARCHAR(500)    NOT NULL,
    VerificationStatus NVARCHAR(30)     NOT NULL DEFAULT 'Pending', -- Pending, Verified, Rejected
    UploadedAt         DATETIME2        NOT NULL DEFAULT GETUTCDATE(),
    UpdatedAt          DATETIME2        NULL,

    CONSTRAINT PK_CandidateDocuments PRIMARY KEY (Id),
    CONSTRAINT FK_CandidateDocuments_Candidate FOREIGN KEY (CandidateId)
        REFERENCES Candidates(Id) ON DELETE CASCADE
);
GO

-- ============================================================
-- Recommended Performance Indexes
-- ============================================================
CREATE INDEX IX_JobPostings_Status ON JobPostings(Status) WHERE IsDeleted = 0;
CREATE INDEX IX_PipelineStages_JobPostingId ON PipelineStages(JobPostingId, OrderIndex);
CREATE INDEX IX_JobApplications_Job_Stage ON JobApplications(JobPostingId, CurrentStageId, Status);
CREATE INDEX IX_JobApplications_CandidateId ON JobApplications(CandidateId);
CREATE INDEX IX_ApplicationStageLogs_AppId ON ApplicationStageLogs(ApplicationId, ChangedAt DESC);
CREATE INDEX IX_Interviews_ApplicationId ON Interviews(ApplicationId, ScheduledAt);
CREATE INDEX IX_JobOffers_ApplicationId ON JobOffers(ApplicationId);
CREATE INDEX IX_CandidateDocuments_CandidateId ON CandidateDocuments(CandidateId);
GO