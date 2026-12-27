/* ============================================================================
   Recruitment Management System - SQL Server DDL Script
   Schema: recruitment
   Standards: BIGINT IDENTITY(1,1), UTC (DATETIME2(3)), ROWVERSION, FKs, Indexes
   ============================================================================ */

IF NOT EXISTS (SELECT 1 FROM sys.schemas WHERE name = N'recruitment')
BEGIN
    EXEC(N'CREATE SCHEMA [recruitment] AUTHORIZATION [dbo]');
END
GO

SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

/* ============================================================================
   4.1 Organization & Master
   ============================================================================ */

CREATE TABLE [recruitment].[Companies] (
    CompanyId     BIGINT IDENTITY(1,1) NOT NULL,
    CompanyName   NVARCHAR(200)        NOT NULL,
    Code          NVARCHAR(50)         NOT NULL,
    IsActive      BIT                  NOT NULL CONSTRAINT DF_Companies_IsActive DEFAULT (1),
    CreatedAtUtc  DATETIME2(3)         NOT NULL CONSTRAINT DF_Companies_CreatedAtUtc DEFAULT (SYSUTCDATETIME()),
    UpdatedAtUtc  DATETIME2(3)         NULL,
    RowVer        ROWVERSION           NOT NULL,
    CONSTRAINT PK_Companies PRIMARY KEY CLUSTERED (CompanyId),
    CONSTRAINT UQ_Companies_Code UNIQUE (Code)
);

CREATE TABLE [recruitment].[Locations] (
    LocationId    BIGINT IDENTITY(1,1) NOT NULL,
    CompanyId     BIGINT               NOT NULL,
    Name          NVARCHAR(150)        NOT NULL,
    Address       NVARCHAR(500)        NULL,
    City          NVARCHAR(100)        NULL,
    State         NVARCHAR(100)        NULL,
    Country       NVARCHAR(100)        NULL,
    IsActive      BIT                  NOT NULL CONSTRAINT DF_Locations_IsActive DEFAULT (1),
    CreatedAtUtc  DATETIME2(3)         NOT NULL CONSTRAINT DF_Locations_CreatedAtUtc DEFAULT (SYSUTCDATETIME()),
    RowVer        ROWVERSION           NOT NULL,
    CONSTRAINT PK_Locations PRIMARY KEY CLUSTERED (LocationId),
    CONSTRAINT FK_Locations_Companies FOREIGN KEY (CompanyId) REFERENCES [recruitment].[Companies](CompanyId),
    CONSTRAINT UQ_Locations_Company_Name UNIQUE (CompanyId, Name)
);

CREATE TABLE [recruitment].[Departments] (
    DepartmentId  BIGINT IDENTITY(1,1) NOT NULL,
    CompanyId     BIGINT               NOT NULL,
    Name          NVARCHAR(150)        NOT NULL,
    Code          NVARCHAR(50)         NOT NULL,
    IsActive      BIT                  NOT NULL CONSTRAINT DF_Departments_IsActive DEFAULT (1),
    CreatedAtUtc  DATETIME2(3)         NOT NULL CONSTRAINT DF_Departments_CreatedAtUtc DEFAULT (SYSUTCDATETIME()),
    RowVer        ROWVERSION           NOT NULL,
    CONSTRAINT PK_Departments PRIMARY KEY CLUSTERED (DepartmentId),
    CONSTRAINT FK_Departments_Companies FOREIGN KEY (CompanyId) REFERENCES [recruitment].[Companies](CompanyId),
    CONSTRAINT UQ_Departments_Company_Code UNIQUE (CompanyId, Code)
);

CREATE TABLE [recruitment].[JobLevels] (
    JobLevelId    BIGINT IDENTITY(1,1) NOT NULL,
    Name          NVARCHAR(100)        NOT NULL,
    [Rank]        INT                  NOT NULL,
    IsActive      BIT                  NOT NULL CONSTRAINT DF_JobLevels_IsActive DEFAULT (1),
    CreatedAtUtc  DATETIME2(3)         NOT NULL CONSTRAINT DF_JobLevels_CreatedAtUtc DEFAULT (SYSUTCDATETIME()),
    RowVer        ROWVERSION           NOT NULL,
    CONSTRAINT PK_JobLevels PRIMARY KEY CLUSTERED (JobLevelId),
    CONSTRAINT UQ_JobLevels_Name UNIQUE (Name)
);

CREATE TABLE [recruitment].[Designations] (
    DesignationId BIGINT IDENTITY(1,1) NOT NULL,
    CompanyId     BIGINT               NOT NULL,
    Name          NVARCHAR(150)        NOT NULL,
    JobLevelId    BIGINT               NOT NULL,
    IsActive      BIT                  NOT NULL CONSTRAINT DF_Designations_IsActive DEFAULT (1),
    CreatedAtUtc  DATETIME2(3)         NOT NULL CONSTRAINT DF_Designations_CreatedAtUtc DEFAULT (SYSUTCDATETIME()),
    RowVer        ROWVERSION           NOT NULL,
    CONSTRAINT PK_Designations PRIMARY KEY CLUSTERED (DesignationId),
    CONSTRAINT FK_Designations_Companies FOREIGN KEY (CompanyId) REFERENCES [recruitment].[Companies](CompanyId),
    CONSTRAINT FK_Designations_JobLevels FOREIGN KEY (JobLevelId) REFERENCES [recruitment].[JobLevels](JobLevelId),
    CONSTRAINT UQ_Designations_Company_Name UNIQUE (CompanyId, Name)
);

CREATE TABLE [recruitment].[EmploymentTypes] (
    EmploymentTypeId BIGINT IDENTITY(1,1) NOT NULL,
    Name             NVARCHAR(100)        NOT NULL,
    IsActive         BIT                  NOT NULL CONSTRAINT DF_EmploymentTypes_IsActive DEFAULT (1),
    CreatedAtUtc     DATETIME2(3)         NOT NULL CONSTRAINT DF_EmploymentTypes_CreatedAtUtc DEFAULT (SYSUTCDATETIME()),
    CONSTRAINT PK_EmploymentTypes PRIMARY KEY CLUSTERED (EmploymentTypeId),
    CONSTRAINT UQ_EmploymentTypes_Name UNIQUE (Name)
);

CREATE TABLE [recruitment].[Skills] (
    SkillId       BIGINT IDENTITY(1,1) NOT NULL,
    Name          NVARCHAR(150)        NOT NULL,
    Category      NVARCHAR(100)        NULL,
    IsActive      BIT                  NOT NULL CONSTRAINT DF_Skills_IsActive DEFAULT (1),
    CreatedAtUtc  DATETIME2(3)         NOT NULL CONSTRAINT DF_Skills_CreatedAtUtc DEFAULT (SYSUTCDATETIME()),
    CONSTRAINT PK_Skills PRIMARY KEY CLUSTERED (SkillId),
    CONSTRAINT UQ_Skills_Name UNIQUE (Name)
);

CREATE TABLE [recruitment].[Sources] (
    SourceId      BIGINT IDENTITY(1,1) NOT NULL,
    Name          NVARCHAR(100)        NOT NULL, -- e.g., LinkedIn, Referral, Portal
    IsActive      BIT                  NOT NULL CONSTRAINT DF_Sources_IsActive DEFAULT (1),
    CreatedAtUtc  DATETIME2(3)         NOT NULL CONSTRAINT DF_Sources_CreatedAtUtc DEFAULT (SYSUTCDATETIME()),
    CONSTRAINT PK_Sources PRIMARY KEY CLUSTERED (SourceId),
    CONSTRAINT UQ_Sources_Name UNIQUE (Name)
);

CREATE TABLE [recruitment].[Currencies] (
    CurrencyCode  CHAR(3)              NOT NULL, -- ISO 4217 e.g., INR, USD
    CurrencyName  NVARCHAR(100)        NOT NULL,
    IsActive      BIT                  NOT NULL CONSTRAINT DF_Currencies_IsActive DEFAULT (1),
    CONSTRAINT PK_Currencies PRIMARY KEY CLUSTERED (CurrencyCode)
);

CREATE TABLE [recruitment].[LookupTypes] (
    LookupTypeId  BIGINT IDENTITY(1,1) NOT NULL,
    TypeCode      NVARCHAR(100)        NOT NULL,
    Description   NVARCHAR(250)        NULL,
    IsActive      BIT                  NOT NULL CONSTRAINT DF_LookupTypes_IsActive DEFAULT (1),
    CONSTRAINT PK_LookupTypes PRIMARY KEY CLUSTERED (LookupTypeId),
    CONSTRAINT UQ_LookupTypes_Code UNIQUE (TypeCode)
);

CREATE TABLE [recruitment].[LookupValues] (
    LookupValueId BIGINT IDENTITY(1,1) NOT NULL,
    LookupTypeId  BIGINT               NOT NULL,
    ValueCode     NVARCHAR(100)        NOT NULL,
    DisplayText   NVARCHAR(200)        NOT NULL,
    SortOrder     INT                  NOT NULL CONSTRAINT DF_LookupValues_SortOrder DEFAULT (0),
    IsActive      BIT                  NOT NULL CONSTRAINT DF_LookupValues_IsActive DEFAULT (1),
    CONSTRAINT PK_LookupValues PRIMARY KEY CLUSTERED (LookupValueId),
    CONSTRAINT FK_LookupValues_LookupTypes FOREIGN KEY (LookupTypeId) REFERENCES [recruitment].[LookupTypes](LookupTypeId),
    CONSTRAINT UQ_LookupValues_Type_Code UNIQUE (LookupTypeId, ValueCode)
);
GO

/* ============================================================================
   4.2 Users & Security
   ============================================================================ */

CREATE TABLE [recruitment].[Users] (
    UserId        BIGINT IDENTITY(1,1) NOT NULL,
    CompanyId     BIGINT               NOT NULL,
    Name          NVARCHAR(150)        NOT NULL,
    Email         NVARCHAR(256)        NOT NULL,
    PasswordHash  NVARCHAR(512)        NOT NULL,
    IsActive      BIT                  NOT NULL CONSTRAINT DF_Users_IsActive DEFAULT (1),
    CreatedAtUtc  DATETIME2(3)         NOT NULL CONSTRAINT DF_Users_CreatedAtUtc DEFAULT (SYSUTCDATETIME()),
    UpdatedAtUtc  DATETIME2(3)         NULL,
    RowVer        ROWVERSION           NOT NULL,
    CONSTRAINT PK_Users PRIMARY KEY CLUSTERED (UserId),
    CONSTRAINT FK_Users_Companies FOREIGN KEY (CompanyId) REFERENCES [recruitment].[Companies](CompanyId),
    CONSTRAINT UQ_Users_Email UNIQUE (Email)
);

CREATE TABLE [recruitment].[Roles] (
    RoleId        BIGINT IDENTITY(1,1) NOT NULL,
    CompanyId     BIGINT               NOT NULL,
    RoleName      NVARCHAR(100)        NOT NULL,
    IsActive      BIT                  NOT NULL CONSTRAINT DF_Roles_IsActive DEFAULT (1),
    CreatedAtUtc  DATETIME2(3)         NOT NULL CONSTRAINT DF_Roles_CreatedAtUtc DEFAULT (SYSUTCDATETIME()),
    RowVer        ROWVERSION           NOT NULL,
    CONSTRAINT PK_Roles PRIMARY KEY CLUSTERED (RoleId),
    CONSTRAINT FK_Roles_Companies FOREIGN KEY (CompanyId) REFERENCES [recruitment].[Companies](CompanyId),
    CONSTRAINT UQ_Roles_Company_RoleName UNIQUE (CompanyId, RoleName)
);

CREATE TABLE [recruitment].[Permissions] (
    PermissionId   BIGINT IDENTITY(1,1) NOT NULL,
    PermissionCode NVARCHAR(120)        NOT NULL,
    Description    NVARCHAR(300)        NULL,
    CONSTRAINT PK_Permissions PRIMARY KEY CLUSTERED (PermissionId),
    CONSTRAINT UQ_Permissions_Code UNIQUE (PermissionCode)
);

CREATE TABLE [recruitment].[UserRoles] (
    UserId        BIGINT               NOT NULL,
    RoleId        BIGINT               NOT NULL,
    AssignedAtUtc DATETIME2(3)         NOT NULL CONSTRAINT DF_UserRoles_AssignedAtUtc DEFAULT (SYSUTCDATETIME()),
    CONSTRAINT PK_UserRoles PRIMARY KEY CLUSTERED (UserId, RoleId),
    CONSTRAINT FK_UserRoles_Users FOREIGN KEY (UserId) REFERENCES [recruitment].[Users](UserId),
    CONSTRAINT FK_UserRoles_Roles FOREIGN KEY (RoleId) REFERENCES [recruitment].[Roles](RoleId)
);

CREATE TABLE [recruitment].[RolePermissions] (
    RoleId        BIGINT               NOT NULL,
    PermissionId  BIGINT               NOT NULL,
    CONSTRAINT PK_RolePermissions PRIMARY KEY CLUSTERED (RoleId, PermissionId),
    CONSTRAINT FK_RolePermissions_Roles FOREIGN KEY (RoleId) REFERENCES [recruitment].[Roles](RoleId),
    CONSTRAINT FK_RolePermissions_Permissions FOREIGN KEY (PermissionId) REFERENCES [recruitment].[Permissions](PermissionId)
);

CREATE TABLE [recruitment].[RefreshTokens] (
    TokenId       BIGINT IDENTITY(1,1) NOT NULL,
    UserId        BIGINT               NOT NULL,
    TokenHash     NVARCHAR(512)        NOT NULL,
    ExpiresAtUtc  DATETIME2(3)         NOT NULL,
    RevokedAtUtc  DATETIME2(3)         NULL,
    CreatedAtUtc  DATETIME2(3)         NOT NULL CONSTRAINT DF_RefreshTokens_CreatedAtUtc DEFAULT (SYSUTCDATETIME()),
    CONSTRAINT PK_RefreshTokens PRIMARY KEY CLUSTERED (TokenId),
    CONSTRAINT FK_RefreshTokens_Users FOREIGN KEY (UserId) REFERENCES [recruitment].[Users](UserId)
);
CREATE INDEX IX_RefreshTokens_UserId ON [recruitment].[RefreshTokens](UserId);

CREATE TABLE [recruitment].[LoginAuditLogs] (
    LoginAuditLogId BIGINT IDENTITY(1,1) NOT NULL,
    UserId          BIGINT               NULL,
    LoginDateUtc    DATETIME2(3)         NOT NULL CONSTRAINT DF_LoginAuditLogs_LoginDateUtc DEFAULT (SYSUTCDATETIME()),
    IPAddress       VARCHAR(45)          NULL,
    Result          NVARCHAR(50)         NOT NULL,
    CONSTRAINT PK_LoginAuditLogs PRIMARY KEY CLUSTERED (LoginAuditLogId),
    CONSTRAINT FK_LoginAuditLogs_Users FOREIGN KEY (UserId) REFERENCES [recruitment].[Users](UserId)
);
CREATE INDEX IX_LoginAuditLogs_UserId_Date ON [recruitment].[LoginAuditLogs](UserId, LoginDateUtc DESC);
GO

/* ============================================================================
   4.3 Requisitions & Jobs
   ============================================================================ */

CREATE TABLE [recruitment].[JobTemplates] (
    TemplateId    BIGINT IDENTITY(1,1) NOT NULL,
    CompanyId     BIGINT               NOT NULL,
    TemplateName  NVARCHAR(200)        NOT NULL,
    Description   NVARCHAR(MAX)        NULL,
    CreatedAtUtc  DATETIME2(3)         NOT NULL CONSTRAINT DF_JobTemplates_CreatedAtUtc DEFAULT (SYSUTCDATETIME()),
    RowVer        ROWVERSION           NOT NULL,
    CONSTRAINT PK_JobTemplates PRIMARY KEY CLUSTERED (TemplateId),
    CONSTRAINT FK_JobTemplates_Companies FOREIGN KEY (CompanyId) REFERENCES [recruitment].[Companies](CompanyId)
);

CREATE TABLE [recruitment].[JobRequisitions] (
    RequisitionId BIGINT IDENTITY(1,1) NOT NULL,
    CompanyId     BIGINT               NOT NULL,
    DepartmentId  BIGINT               NOT NULL,
    DesignationId BIGINT               NOT NULL,
    RequestedBy   BIGINT               NOT NULL,
    Positions     INT                  NOT NULL CONSTRAINT CK_JobRequisitions_Positions CHECK (Positions > 0),
    Status        NVARCHAR(50)         NOT NULL,
    CreatedAtUtc  DATETIME2(3)         NOT NULL CONSTRAINT DF_JobRequisitions_CreatedAtUtc DEFAULT (SYSUTCDATETIME()),
    UpdatedAtUtc  DATETIME2(3)         NULL,
    RowVer        ROWVERSION           NOT NULL,
    CONSTRAINT PK_JobRequisitions PRIMARY KEY CLUSTERED (RequisitionId),
    CONSTRAINT FK_JobRequisitions_Companies FOREIGN KEY (CompanyId) REFERENCES [recruitment].[Companies](CompanyId),
    CONSTRAINT FK_JobRequisitions_Departments FOREIGN KEY (DepartmentId) REFERENCES [recruitment].[Departments](DepartmentId),
    CONSTRAINT FK_JobRequisitions_Designations FOREIGN KEY (DesignationId) REFERENCES [recruitment].[Designations](DesignationId),
    CONSTRAINT FK_JobRequisitions_Users FOREIGN KEY (RequestedBy) REFERENCES [recruitment].[Users](UserId)
);
CREATE INDEX IX_JobRequisitions_Dept_Status ON [recruitment].[JobRequisitions](DepartmentId, Status);

CREATE TABLE [recruitment].[RequisitionApprovals] (
    ApprovalId    BIGINT IDENTITY(1,1) NOT NULL,
    RequisitionId BIGINT               NOT NULL,
    ApproverId    BIGINT               NOT NULL,
    Status        NVARCHAR(50)         NOT NULL,
    Comments      NVARCHAR(1000)       NULL,
    ActionDateUtc DATETIME2(3)         NULL,
    RowVer        ROWVERSION           NOT NULL,
    CONSTRAINT PK_RequisitionApprovals PRIMARY KEY CLUSTERED (ApprovalId),
    CONSTRAINT FK_RequisitionApprovals_Req FOREIGN KEY (RequisitionId) REFERENCES [recruitment].[JobRequisitions](RequisitionId),
    CONSTRAINT FK_RequisitionApprovals_Users FOREIGN KEY (ApproverId) REFERENCES [recruitment].[Users](UserId)
);
CREATE INDEX IX_RequisitionApprovals_ReqId ON [recruitment].[RequisitionApprovals](RequisitionId);

CREATE TABLE [recruitment].[RequisitionSkills] (
    RequisitionId BIGINT               NOT NULL,
    SkillId       BIGINT               NOT NULL,
    IsMandatory   BIT                  NOT NULL CONSTRAINT DF_RequisitionSkills_IsMandatory DEFAULT (1),
    CONSTRAINT PK_RequisitionSkills PRIMARY KEY CLUSTERED (RequisitionId, SkillId),
    CONSTRAINT FK_RequisitionSkills_Req FOREIGN KEY (RequisitionId) REFERENCES [recruitment].[JobRequisitions](RequisitionId),
    CONSTRAINT FK_RequisitionSkills_Skills FOREIGN KEY (SkillId) REFERENCES [recruitment].[Skills](SkillId)
);

CREATE TABLE [recruitment].[RequisitionHistory] (
    HistoryId     BIGINT IDENTITY(1,1) NOT NULL,
    RequisitionId BIGINT               NOT NULL,
    OldStatus     NVARCHAR(50)         NULL,
    NewStatus     NVARCHAR(50)         NOT NULL,
    ChangedBy     BIGINT               NOT NULL,
    ChangedAtUtc  DATETIME2(3)         NOT NULL CONSTRAINT DF_RequisitionHistory_ChangedAtUtc DEFAULT (SYSUTCDATETIME()),
    CONSTRAINT PK_RequisitionHistory PRIMARY KEY CLUSTERED (HistoryId),
    CONSTRAINT FK_RequisitionHistory_Req FOREIGN KEY (RequisitionId) REFERENCES [recruitment].[JobRequisitions](RequisitionId),
    CONSTRAINT FK_RequisitionHistory_Users FOREIGN KEY (ChangedBy) REFERENCES [recruitment].[Users](UserId)
);

CREATE TABLE [recruitment].[Jobs] (
    JobId            BIGINT IDENTITY(1,1) NOT NULL,
    RequisitionId    BIGINT               NOT NULL,
    JobTitle         NVARCHAR(200)        NOT NULL,
    Description      NVARCHAR(MAX)        NULL,
    LocationId       BIGINT               NOT NULL,
    EmploymentTypeId BIGINT               NOT NULL,
    Status           NVARCHAR(50)         NOT NULL,
    CreatedAtUtc     DATETIME2(3)         NOT NULL CONSTRAINT DF_Jobs_CreatedAtUtc DEFAULT (SYSUTCDATETIME()),
    UpdatedAtUtc     DATETIME2(3)         NULL,
    RowVer           ROWVERSION           NOT NULL,
    CONSTRAINT PK_Jobs PRIMARY KEY CLUSTERED (JobId),
    CONSTRAINT FK_Jobs_Requisitions FOREIGN KEY (RequisitionId) REFERENCES [recruitment].[JobRequisitions](RequisitionId),
    CONSTRAINT FK_Jobs_Locations FOREIGN KEY (LocationId) REFERENCES [recruitment].[Locations](LocationId),
    CONSTRAINT FK_Jobs_EmploymentTypes FOREIGN KEY (EmploymentTypeId) REFERENCES [recruitment].[EmploymentTypes](EmploymentTypeId)
);
CREATE INDEX IX_Jobs_RequisitionId ON [recruitment].[Jobs](RequisitionId);
CREATE INDEX IX_Jobs_Status ON [recruitment].[Jobs](Status);

CREATE TABLE [recruitment].[JobSkills] (
    JobId         BIGINT               NOT NULL,
    SkillId       BIGINT               NOT NULL,
    IsMandatory   BIT                  NOT NULL CONSTRAINT DF_JobSkills_IsMandatory DEFAULT (1),
    CONSTRAINT PK_JobSkills PRIMARY KEY CLUSTERED (JobId, SkillId),
    CONSTRAINT FK_JobSkills_Jobs FOREIGN KEY (JobId) REFERENCES [recruitment].[Jobs](JobId),
    CONSTRAINT FK_JobSkills_Skills FOREIGN KEY (SkillId) REFERENCES [recruitment].[Skills](SkillId)
);

CREATE TABLE [recruitment].[JobLocations] (
    JobId         BIGINT               NOT NULL,
    LocationId    BIGINT               NOT NULL,
    CONSTRAINT PK_JobLocations PRIMARY KEY CLUSTERED (JobId, LocationId),
    CONSTRAINT FK_JobLocations_Jobs FOREIGN KEY (JobId) REFERENCES [recruitment].[Jobs](JobId),
    CONSTRAINT FK_JobLocations_Locations FOREIGN KEY (LocationId) REFERENCES [recruitment].[Locations](LocationId)
);

CREATE TABLE [recruitment].[JobPublishChannels] (
    JobPublishChannelId BIGINT IDENTITY(1,1) NOT NULL,
    JobId               BIGINT               NOT NULL,
    Channel             NVARCHAR(100)        NOT NULL,
    PublishedAtUtc      DATETIME2(3)         NOT NULL CONSTRAINT DF_JobPublishChannels_PublishedAtUtc DEFAULT (SYSUTCDATETIME()),
    ExternalReference   NVARCHAR(250)        NULL,
    CONSTRAINT PK_JobPublishChannels PRIMARY KEY CLUSTERED (JobPublishChannelId),
    CONSTRAINT FK_JobPublishChannels_Jobs FOREIGN KEY (JobId) REFERENCES [recruitment].[Jobs](JobId)
);
GO

/* ============================================================================
   4.4 Candidates & Resumes
   ============================================================================ */

CREATE TABLE [recruitment].[Candidates] (
    CandidateId     BIGINT IDENTITY(1,1) NOT NULL,
    CompanyId       BIGINT               NOT NULL,
    FirstName       NVARCHAR(100)        NOT NULL,
    LastName        NVARCHAR(100)        NOT NULL,
    Email           NVARCHAR(256)        NOT NULL,
    Phone           NVARCHAR(30)         NULL,
    CurrentLocation NVARCHAR(150)        NULL,
    CreatedAtUtc    DATETIME2(3)         NOT NULL CONSTRAINT DF_Candidates_CreatedAtUtc DEFAULT (SYSUTCDATETIME()),
    UpdatedAtUtc    DATETIME2(3)         NULL,
    RowVer          ROWVERSION           NOT NULL,
    CONSTRAINT PK_Candidates PRIMARY KEY CLUSTERED (CandidateId),
    CONSTRAINT FK_Candidates_Companies FOREIGN KEY (CompanyId) REFERENCES [recruitment].[Companies](CompanyId),
    CONSTRAINT UQ_Candidates_Company_Email UNIQUE (CompanyId, Email)
);

CREATE TABLE [recruitment].[CandidateProfiles] (
    CandidateId      BIGINT               NOT NULL,
    TotalExperience  DECIMAL(5,2)         NULL,
    CurrentCompany   NVARCHAR(200)        NULL,
    CurrentCTC       DECIMAL(18,2)        NULL,
    ExpectedCTC      DECIMAL(18,2)        NULL,
    CurrencyCode     CHAR(3)              NULL,
    NoticePeriodDays INT                  NULL,
    RowVer           ROWVERSION           NOT NULL,
    CONSTRAINT PK_CandidateProfiles PRIMARY KEY CLUSTERED (CandidateId),
    CONSTRAINT FK_CandidateProfiles_Candidates FOREIGN KEY (CandidateId) REFERENCES [recruitment].[Candidates](CandidateId),
    CONSTRAINT FK_CandidateProfiles_Currencies FOREIGN KEY (CurrencyCode) REFERENCES [recruitment].[Currencies](CurrencyCode)
);

CREATE TABLE [recruitment].[CandidateSkills] (
    CandidateId     BIGINT               NOT NULL,
    SkillId         BIGINT               NOT NULL,
    ExperienceYears DECIMAL(4,1)         NULL,
    CONSTRAINT PK_CandidateSkills PRIMARY KEY CLUSTERED (CandidateId, SkillId),
    CONSTRAINT FK_CandidateSkills_Candidates FOREIGN KEY (CandidateId) REFERENCES [recruitment].[Candidates](CandidateId),
    CONSTRAINT FK_CandidateSkills_Skills FOREIGN KEY (SkillId) REFERENCES [recruitment].[Skills](SkillId)
);

CREATE TABLE [recruitment].[CandidateEducations] (
    EducationId   BIGINT IDENTITY(1,1) NOT NULL,
    CandidateId   BIGINT               NOT NULL,
    Degree        NVARCHAR(150)        NOT NULL,
    University    NVARCHAR(200)        NOT NULL,
    PassingYear   SMALLINT             NULL,
    CONSTRAINT PK_CandidateEducations PRIMARY KEY CLUSTERED (EducationId),
    CONSTRAINT FK_CandidateEducations_Candidates FOREIGN KEY (CandidateId) REFERENCES [recruitment].[Candidates](CandidateId)
);

CREATE TABLE [recruitment].[CandidateExperiences] (
    ExperienceId  BIGINT IDENTITY(1,1) NOT NULL,
    CandidateId   BIGINT               NOT NULL,
    CompanyName   NVARCHAR(200)        NOT NULL,
    Designation   NVARCHAR(150)        NOT NULL,
    FromDate      DATE                 NOT NULL,
    ToDate        DATE                 NULL,
    CONSTRAINT PK_CandidateExperiences PRIMARY KEY CLUSTERED (ExperienceId),
    CONSTRAINT FK_CandidateExperiences_Candidates FOREIGN KEY (CandidateId) REFERENCES [recruitment].[Candidates](CandidateId)
);

CREATE TABLE [recruitment].[CandidateDocuments] (
    DocumentId    BIGINT IDENTITY(1,1) NOT NULL,
    CandidateId   BIGINT               NOT NULL,
    DocumentType  NVARCHAR(100)        NOT NULL,
    BlobPath      NVARCHAR(1000)       NOT NULL,
    UploadedAtUtc DATETIME2(3)         NOT NULL CONSTRAINT DF_CandidateDocuments_UploadedAtUtc DEFAULT (SYSUTCDATETIME()),
    CONSTRAINT PK_CandidateDocuments PRIMARY KEY CLUSTERED (DocumentId),
    CONSTRAINT FK_CandidateDocuments_Candidates FOREIGN KEY (CandidateId) REFERENCES [recruitment].[Candidates](CandidateId)
);

CREATE TABLE [recruitment].[CandidateSources] (
    CandidateId   BIGINT               NOT NULL,
    SourceId      BIGINT               NOT NULL,
    ReferredBy    BIGINT               NULL,
    CONSTRAINT PK_CandidateSources PRIMARY KEY CLUSTERED (CandidateId, SourceId),
    CONSTRAINT FK_CandidateSources_Candidates FOREIGN KEY (CandidateId) REFERENCES [recruitment].[Candidates](CandidateId),
    CONSTRAINT FK_CandidateSources_Sources FOREIGN KEY (SourceId) REFERENCES [recruitment].[Sources](SourceId),
    CONSTRAINT FK_CandidateSources_Users FOREIGN KEY (ReferredBy) REFERENCES [recruitment].[Users](UserId)
);

CREATE TABLE [recruitment].[CandidateNotes] (
    NoteId        BIGINT IDENTITY(1,1) NOT NULL,
    CandidateId   BIGINT               NOT NULL,
    Notes         NVARCHAR(MAX)        NOT NULL,
    CreatedBy     BIGINT               NOT NULL,
    CreatedAtUtc  DATETIME2(3)         NOT NULL CONSTRAINT DF_CandidateNotes_CreatedAtUtc DEFAULT (SYSUTCDATETIME()),
    CONSTRAINT PK_CandidateNotes PRIMARY KEY CLUSTERED (NoteId),
    CONSTRAINT FK_CandidateNotes_Candidates FOREIGN KEY (CandidateId) REFERENCES [recruitment].[Candidates](CandidateId),
    CONSTRAINT FK_CandidateNotes_Users FOREIGN KEY (CreatedBy) REFERENCES [recruitment].[Users](UserId)
);

CREATE TABLE [recruitment].[CandidateTags] (
    CandidateId   BIGINT               NOT NULL,
    TagName       NVARCHAR(100)        NOT NULL,
    CONSTRAINT PK_CandidateTags PRIMARY KEY CLUSTERED (CandidateId, TagName),
    CONSTRAINT FK_CandidateTags_Candidates FOREIGN KEY (CandidateId) REFERENCES [recruitment].[Candidates](CandidateId)
);

CREATE TABLE [recruitment].[Resumes] (
    ResumeId      BIGINT IDENTITY(1,1) NOT NULL,
    CandidateId   BIGINT               NOT NULL,
    FileName      NVARCHAR(255)        NOT NULL,
    BlobPath      NVARCHAR(1000)       NOT NULL,
    UploadedAtUtc DATETIME2(3)         NOT NULL CONSTRAINT DF_Resumes_UploadedAtUtc DEFAULT (SYSUTCDATETIME()),
    RowVer        ROWVERSION           NOT NULL,
    CONSTRAINT PK_Resumes PRIMARY KEY CLUSTERED (ResumeId),
    CONSTRAINT FK_Resumes_Candidates FOREIGN KEY (CandidateId) REFERENCES [recruitment].[Candidates](CandidateId)
);
CREATE INDEX IX_Resumes_CandidateId ON [recruitment].[Resumes](CandidateId);

CREATE TABLE [recruitment].[ResumeParsedData] (
    ResumeId      BIGINT               NOT NULL,
    ExtractedText NVARCHAR(MAX)        NULL,
    ParsingStatus NVARCHAR(50)         NOT NULL,
    ParsedAtUtc   DATETIME2(3)         NULL,
    CONSTRAINT PK_ResumeParsedData PRIMARY KEY CLUSTERED (ResumeId),
    CONSTRAINT FK_ResumeParsedData_Resumes FOREIGN KEY (ResumeId) REFERENCES [recruitment].[Resumes](ResumeId)
);

CREATE TABLE [recruitment].[ResumeSkills] (
    ResumeId      BIGINT               NOT NULL,
    SkillId       BIGINT               NOT NULL,
    CONSTRAINT PK_ResumeSkills PRIMARY KEY CLUSTERED (ResumeId, SkillId),
    CONSTRAINT FK_ResumeSkills_Resumes FOREIGN KEY (ResumeId) REFERENCES [recruitment].[Resumes](ResumeId),
    CONSTRAINT FK_ResumeSkills_Skills FOREIGN KEY (SkillId) REFERENCES [recruitment].[Skills](SkillId)
);

CREATE TABLE [recruitment].[ResumeProcessingLogs] (
    LogId         BIGINT IDENTITY(1,1) NOT NULL,
    ResumeId      BIGINT               NOT NULL,
    Status        NVARCHAR(50)         NOT NULL,
    ErrorMessage  NVARCHAR(MAX)        NULL,
    CreatedAtUtc  DATETIME2(3)         NOT NULL CONSTRAINT DF_ResumeProcessingLogs_CreatedAtUtc DEFAULT (SYSUTCDATETIME()),
    CONSTRAINT PK_ResumeProcessingLogs PRIMARY KEY CLUSTERED (LogId),
    CONSTRAINT FK_ResumeProcessingLogs_Resumes FOREIGN KEY (ResumeId) REFERENCES [recruitment].[Resumes](ResumeId)
);
GO

/* ============================================================================
   4.5 Applications & Interviews
   ============================================================================ */

CREATE TABLE [recruitment].[Applications] (
    ApplicationId BIGINT IDENTITY(1,1) NOT NULL,
    CandidateId   BIGINT               NOT NULL,
    JobId         BIGINT               NOT NULL,
    AppliedAtUtc  DATETIME2(3)         NOT NULL CONSTRAINT DF_Applications_AppliedAtUtc DEFAULT (SYSUTCDATETIME()),
    Status        NVARCHAR(50)         NOT NULL,
    RowVer        ROWVERSION           NOT NULL,
    CONSTRAINT PK_Applications PRIMARY KEY CLUSTERED (ApplicationId),
    CONSTRAINT FK_Applications_Candidates FOREIGN KEY (CandidateId) REFERENCES [recruitment].[Candidates](CandidateId),
    CONSTRAINT FK_Applications_Jobs FOREIGN KEY (JobId) REFERENCES [recruitment].[Jobs](JobId),
    CONSTRAINT UQ_Applications_Candidate_Job UNIQUE (CandidateId, JobId)
);
CREATE INDEX IX_Applications_JobId_Status ON [recruitment].[Applications](JobId, Status);

CREATE TABLE [recruitment].[ApplicationStatusHistory] (
    HistoryId     BIGINT IDENTITY(1,1) NOT NULL,
    ApplicationId BIGINT               NOT NULL,
    OldStatus     NVARCHAR(50)         NULL,
    NewStatus     NVARCHAR(50)         NOT NULL,
    ChangedBy     BIGINT               NOT NULL,
    ChangedAtUtc  DATETIME2(3)         NOT NULL CONSTRAINT DF_ApplicationStatusHistory_ChangedAtUtc DEFAULT (SYSUTCDATETIME()),
    CONSTRAINT PK_ApplicationStatusHistory PRIMARY KEY CLUSTERED (HistoryId),
    CONSTRAINT FK_ApplicationStatusHistory_Apps FOREIGN KEY (ApplicationId) REFERENCES [recruitment].[Applications](ApplicationId),
    CONSTRAINT FK_ApplicationStatusHistory_Users FOREIGN KEY (ChangedBy) REFERENCES [recruitment].[Users](UserId)
);

CREATE TABLE [recruitment].[ApplicationAssignments] (
    ApplicationId BIGINT               NOT NULL,
    RecruiterId   BIGINT               NOT NULL,
    AssignedAtUtc DATETIME2(3)         NOT NULL CONSTRAINT DF_ApplicationAssignments_AssignedAtUtc DEFAULT (SYSUTCDATETIME()),
    CONSTRAINT PK_ApplicationAssignments PRIMARY KEY CLUSTERED (ApplicationId, RecruiterId),
    CONSTRAINT FK_ApplicationAssignments_Apps FOREIGN KEY (ApplicationId) REFERENCES [recruitment].[Applications](ApplicationId),
    CONSTRAINT FK_ApplicationAssignments_Users FOREIGN KEY (RecruiterId) REFERENCES [recruitment].[Users](UserId)
);

CREATE TABLE [recruitment].[ApplicationComments] (
    CommentId     BIGINT IDENTITY(1,1) NOT NULL,
    ApplicationId BIGINT               NOT NULL,
    Comment       NVARCHAR(MAX)        NOT NULL,
    CreatedBy     BIGINT               NOT NULL,
    CreatedAtUtc  DATETIME2(3)         NOT NULL CONSTRAINT DF_ApplicationComments_CreatedAtUtc DEFAULT (SYSUTCDATETIME()),
    CONSTRAINT PK_ApplicationComments PRIMARY KEY CLUSTERED (CommentId),
    CONSTRAINT FK_ApplicationComments_Apps FOREIGN KEY (ApplicationId) REFERENCES [recruitment].[Applications](ApplicationId),
    CONSTRAINT FK_ApplicationComments_Users FOREIGN KEY (CreatedBy) REFERENCES [recruitment].[Users](UserId)
);

CREATE TABLE [recruitment].[ApplicationRatings] (
    RatingId      BIGINT IDENTITY(1,1) NOT NULL,
    ApplicationId BIGINT               NOT NULL,
    Rating        DECIMAL(3,2)         NOT NULL,
    Feedback      NVARCHAR(MAX)        NULL,
    RatedBy       BIGINT               NULL,
    CreatedAtUtc  DATETIME2(3)         NOT NULL CONSTRAINT DF_ApplicationRatings_CreatedAtUtc DEFAULT (SYSUTCDATETIME()),
    CONSTRAINT PK_ApplicationRatings PRIMARY KEY CLUSTERED (RatingId),
    CONSTRAINT FK_ApplicationRatings_Apps FOREIGN KEY (ApplicationId) REFERENCES [recruitment].[Applications](ApplicationId),
    CONSTRAINT FK_ApplicationRatings_Users FOREIGN KEY (RatedBy) REFERENCES [recruitment].[Users](UserId)
);

CREATE TABLE [recruitment].[InterviewRounds] (
    RoundId       BIGINT IDENTITY(1,1) NOT NULL,
    JobId         BIGINT               NOT NULL,
    RoundName     NVARCHAR(150)        NOT NULL,
    RoundOrder    INT                  NOT NULL,
    CONSTRAINT PK_InterviewRounds PRIMARY KEY CLUSTERED (RoundId),
    CONSTRAINT FK_InterviewRounds_Jobs FOREIGN KEY (JobId) REFERENCES [recruitment].[Jobs](JobId),
    CONSTRAINT UQ_InterviewRounds_Job_Order UNIQUE (JobId, RoundOrder)
);

CREATE TABLE [recruitment].[Interviews] (
    InterviewId      BIGINT IDENTITY(1,1) NOT NULL,
    ApplicationId    BIGINT               NOT NULL,
    RoundId          BIGINT               NOT NULL,
    InterviewDateUtc DATE                 NOT NULL,
    StartTime        TIME(0)              NOT NULL,
    EndTime          TIME(0)              NOT NULL,
    Mode             NVARCHAR(50)         NOT NULL,
    Status           NVARCHAR(50)         NOT NULL,
    CreatedAtUtc     DATETIME2(3)         NOT NULL CONSTRAINT DF_Interviews_CreatedAtUtc DEFAULT (SYSUTCDATETIME()),
    RowVer           ROWVERSION           NOT NULL,
    CONSTRAINT PK_Interviews PRIMARY KEY CLUSTERED (InterviewId),
    CONSTRAINT FK_Interviews_Apps FOREIGN KEY (ApplicationId) REFERENCES [recruitment].[Applications](ApplicationId),
    CONSTRAINT FK_Interviews_Rounds FOREIGN KEY (RoundId) REFERENCES [recruitment].[InterviewRounds](RoundId)
);
CREATE INDEX IX_Interviews_ApplicationId ON [recruitment].[Interviews](ApplicationId);

CREATE TABLE [recruitment].[InterviewPanelMembers] (
    InterviewId   BIGINT               NOT NULL,
    InterviewerId BIGINT               NOT NULL,
    CONSTRAINT PK_InterviewPanelMembers PRIMARY KEY CLUSTERED (InterviewId, InterviewerId),
    CONSTRAINT FK_InterviewPanelMembers_Interviews FOREIGN KEY (InterviewId) REFERENCES [recruitment].[Interviews](InterviewId),
    CONSTRAINT FK_InterviewPanelMembers_Users FOREIGN KEY (InterviewerId) REFERENCES [recruitment].[Users](UserId)
);

CREATE TABLE [recruitment].[InterviewFeedback] (
    FeedbackId     BIGINT IDENTITY(1,1) NOT NULL,
    InterviewId    BIGINT               NOT NULL,
    InterviewerId  BIGINT               NOT NULL,
    Rating         DECIMAL(3,2)         NULL,
    Recommendation NVARCHAR(50)         NULL,
    Comments       NVARCHAR(MAX)        NULL,
    SubmittedAtUtc DATETIME2(3)         NOT NULL CONSTRAINT DF_InterviewFeedback_SubmittedAtUtc DEFAULT (SYSUTCDATETIME()),
    CONSTRAINT PK_InterviewFeedback PRIMARY KEY CLUSTERED (FeedbackId),
    CONSTRAINT FK_InterviewFeedback_Interviews FOREIGN KEY (InterviewId) REFERENCES [recruitment].[Interviews](InterviewId),
    CONSTRAINT FK_InterviewFeedback_Users FOREIGN KEY (InterviewerId) REFERENCES [recruitment].[Users](UserId),
    CONSTRAINT UQ_InterviewFeedback_Interview_Interviewer UNIQUE (InterviewId, InterviewerId)
);

CREATE TABLE [recruitment].[InterviewQuestions] (
    QuestionId    BIGINT IDENTITY(1,1) NOT NULL,
    SkillId       BIGINT               NOT NULL,
    Question      NVARCHAR(MAX)        NOT NULL,
    Difficulty    NVARCHAR(50)         NULL,
    CONSTRAINT PK_InterviewQuestions PRIMARY KEY CLUSTERED (QuestionId),
    CONSTRAINT FK_InterviewQuestions_Skills FOREIGN KEY (SkillId) REFERENCES [recruitment].[Skills](SkillId)
);

CREATE TABLE [recruitment].[InterviewRescheduleHistory] (
    RescheduleId  BIGINT IDENTITY(1,1) NOT NULL,
    InterviewId   BIGINT               NOT NULL,
    OldDateUtc    DATETIME2(3)         NOT NULL,
    NewDateUtc    DATETIME2(3)         NOT NULL,
    Reason        NVARCHAR(500)        NULL,
    ChangedAtUtc  DATETIME2(3)         NOT NULL CONSTRAINT DF_InterviewRescheduleHistory_ChangedAtUtc DEFAULT (SYSUTCDATETIME()),
    CONSTRAINT PK_InterviewRescheduleHistory PRIMARY KEY CLUSTERED (RescheduleId),
    CONSTRAINT FK_InterviewRescheduleHistory_Interviews FOREIGN KEY (InterviewId) REFERENCES [recruitment].[Interviews](InterviewId)
);
GO

/* ============================================================================
   4.6 Assessments, Offers & Onboarding
   ============================================================================ */

CREATE TABLE [recruitment].[Assessments] (
    AssessmentId   BIGINT IDENTITY(1,1) NOT NULL,
    AssessmentName NVARCHAR(200)        NOT NULL,
    AssessmentType NVARCHAR(100)        NOT NULL,
    CreatedAtUtc   DATETIME2(3)         NOT NULL CONSTRAINT DF_Assessments_CreatedAtUtc DEFAULT (SYSUTCDATETIME()),
    CONSTRAINT PK_Assessments PRIMARY KEY CLUSTERED (AssessmentId)
);

CREATE TABLE [recruitment].[AssessmentQuestions] (
    QuestionId    BIGINT IDENTITY(1,1) NOT NULL,
    AssessmentId  BIGINT               NOT NULL,
    QuestionText  NVARCHAR(MAX)        NOT NULL,
    CONSTRAINT PK_AssessmentQuestions PRIMARY KEY CLUSTERED (QuestionId),
    CONSTRAINT FK_AssessmentQuestions_Assessments FOREIGN KEY (AssessmentId) REFERENCES [recruitment].[Assessments](AssessmentId)
);

CREATE TABLE [recruitment].[AssessmentOptions] (
    OptionId      BIGINT IDENTITY(1,1) NOT NULL,
    QuestionId    BIGINT               NOT NULL,
    OptionText    NVARCHAR(500)        NOT NULL,
    IsCorrect     BIT                  NOT NULL CONSTRAINT DF_AssessmentOptions_IsCorrect DEFAULT (0),
    CONSTRAINT PK_AssessmentOptions PRIMARY KEY CLUSTERED (OptionId),
    CONSTRAINT FK_AssessmentOptions_Questions FOREIGN KEY (QuestionId) REFERENCES [recruitment].[AssessmentQuestions](QuestionId)
);

CREATE TABLE [recruitment].[CandidateAssessments] (
    CandidateAssessmentId BIGINT IDENTITY(1,1) NOT NULL,
    ApplicationId         BIGINT               NOT NULL,
    AssessmentId          BIGINT               NOT NULL,
    Status                NVARCHAR(50)         NOT NULL,
    AssignedAtUtc         DATETIME2(3)         NOT NULL CONSTRAINT DF_CandidateAssessments_AssignedAtUtc DEFAULT (SYSUTCDATETIME()),
    RowVer                ROWVERSION           NOT NULL,
    CONSTRAINT PK_CandidateAssessments PRIMARY KEY CLUSTERED (CandidateAssessmentId),
    CONSTRAINT FK_CandidateAssessments_Apps FOREIGN KEY (ApplicationId) REFERENCES [recruitment].[Applications](ApplicationId),
    CONSTRAINT FK_CandidateAssessments_Assessments FOREIGN KEY (AssessmentId) REFERENCES [recruitment].[Assessments](AssessmentId)
);

CREATE TABLE [recruitment].[AssessmentResults] (
    CandidateAssessmentId BIGINT               NOT NULL,
    Score                 DECIMAL(8,2)         NULL,
    Result                NVARCHAR(50)         NULL,
    CompletedAtUtc        DATETIME2(3)         NULL,
    CONSTRAINT PK_AssessmentResults PRIMARY KEY CLUSTERED (CandidateAssessmentId),
    CONSTRAINT FK_AssessmentResults_CandAssessments FOREIGN KEY (CandidateAssessmentId) REFERENCES [recruitment].[CandidateAssessments](CandidateAssessmentId)
);

CREATE TABLE [recruitment].[Offers] (
    OfferId       BIGINT IDENTITY(1,1) NOT NULL,
    ApplicationId BIGINT               NOT NULL,
    OfferedCTC    DECIMAL(18,2)        NOT NULL,
    CurrencyCode  CHAR(3)              NULL,
    JoiningDate   DATE                 NOT NULL,
    Status        NVARCHAR(50)         NOT NULL,
    CreatedAtUtc  DATETIME2(3)         NOT NULL CONSTRAINT DF_Offers_CreatedAtUtc DEFAULT (SYSUTCDATETIME()),
    RowVer        ROWVERSION           NOT NULL,
    CONSTRAINT PK_Offers PRIMARY KEY CLUSTERED (OfferId),
    CONSTRAINT FK_Offers_Apps FOREIGN KEY (ApplicationId) REFERENCES [recruitment].[Applications](ApplicationId),
    CONSTRAINT FK_Offers_Currencies FOREIGN KEY (CurrencyCode) REFERENCES [recruitment].[Currencies](CurrencyCode)
);
CREATE INDEX IX_Offers_ApplicationId ON [recruitment].[Offers](ApplicationId);

CREATE TABLE [recruitment].[OfferComponents] (
    ComponentId   BIGINT IDENTITY(1,1) NOT NULL,
    OfferId       BIGINT               NOT NULL,
    ComponentName NVARCHAR(150)        NOT NULL,
    Amount        DECIMAL(18,2)        NOT NULL,
    CONSTRAINT PK_OfferComponents PRIMARY KEY CLUSTERED (ComponentId),
    CONSTRAINT FK_OfferComponents_Offers FOREIGN KEY (OfferId) REFERENCES [recruitment].[Offers](OfferId)
);

CREATE TABLE [recruitment].[OfferApprovals] (
    ApprovalId    BIGINT IDENTITY(1,1) NOT NULL,
    OfferId       BIGINT               NOT NULL,
    ApproverId    BIGINT               NOT NULL,
    Status        NVARCHAR(50)         NOT NULL,
    Comments      NVARCHAR(1000)       NULL,
    ActionDateUtc DATETIME2(3)         NULL,
    CONSTRAINT PK_OfferApprovals PRIMARY KEY CLUSTERED (ApprovalId),
    CONSTRAINT FK_OfferApprovals_Offers FOREIGN KEY (OfferId) REFERENCES [recruitment].[Offers](OfferId),
    CONSTRAINT FK_OfferApprovals_Users FOREIGN KEY (ApproverId) REFERENCES [recruitment].[Users](UserId)
);

CREATE TABLE [recruitment].[OfferDocuments] (
    DocumentId    BIGINT IDENTITY(1,1) NOT NULL,
    OfferId       BIGINT               NOT NULL,
    DocumentName  NVARCHAR(255)        NOT NULL,
    BlobPath      NVARCHAR(1000)       NOT NULL,
    UploadedAtUtc DATETIME2(3)         NOT NULL CONSTRAINT DF_OfferDocuments_UploadedAtUtc DEFAULT (SYSUTCDATETIME()),
    CONSTRAINT PK_OfferDocuments PRIMARY KEY CLUSTERED (DocumentId),
    CONSTRAINT FK_OfferDocuments_Offers FOREIGN KEY (OfferId) REFERENCES [recruitment].[Offers](OfferId)
);

CREATE TABLE [recruitment].[OfferHistory] (
    HistoryId     BIGINT IDENTITY(1,1) NOT NULL,
    OfferId       BIGINT               NOT NULL,
    OldStatus     NVARCHAR(50)         NULL,
    NewStatus     NVARCHAR(50)         NOT NULL,
    ChangedAtUtc  DATETIME2(3)         NOT NULL CONSTRAINT DF_OfferHistory_ChangedAtUtc DEFAULT (SYSUTCDATETIME()),
    CONSTRAINT PK_OfferHistory PRIMARY KEY CLUSTERED (HistoryId),
    CONSTRAINT FK_OfferHistory_Offers FOREIGN KEY (OfferId) REFERENCES [recruitment].[Offers](OfferId)
);

CREATE TABLE [recruitment].[Onboarding] (
    OnboardingId  BIGINT IDENTITY(1,1) NOT NULL,
    CandidateId   BIGINT               NOT NULL,
    ApplicationId BIGINT               NOT NULL,
    JoiningDate   DATE                 NOT NULL,
    Status        NVARCHAR(50)         NOT NULL,
    CreatedAtUtc  DATETIME2(3)         NOT NULL CONSTRAINT DF_Onboarding_CreatedAtUtc DEFAULT (SYSUTCDATETIME()),
    RowVer        ROWVERSION           NOT NULL,
    CONSTRAINT PK_Onboarding PRIMARY KEY CLUSTERED (OnboardingId),
    CONSTRAINT FK_Onboarding_Candidates FOREIGN KEY (CandidateId) REFERENCES [recruitment].[Candidates](CandidateId),
    CONSTRAINT FK_Onboarding_Apps FOREIGN KEY (ApplicationId) REFERENCES [recruitment].[Applications](ApplicationId),
    CONSTRAINT UQ_Onboarding_ApplicationId UNIQUE (ApplicationId) -- 1 to 0/1 relationship
);

CREATE TABLE [recruitment].[OnboardingTasks] (
    TaskId        BIGINT IDENTITY(1,1) NOT NULL,
    TaskName      NVARCHAR(200)        NOT NULL,
    IsMandatory   BIT                  NOT NULL CONSTRAINT DF_OnboardingTasks_IsMandatory DEFAULT (1),
    CONSTRAINT PK_OnboardingTasks PRIMARY KEY CLUSTERED (TaskId)
);

CREATE TABLE [recruitment].[OnboardingTaskAssignments] (
    OnboardingId  BIGINT               NOT NULL,
    TaskId        BIGINT               NOT NULL,
    AssignedTo    BIGINT               NULL,
    Status        NVARCHAR(50)         NOT NULL,
    CONSTRAINT PK_OnboardingTaskAssignments PRIMARY KEY CLUSTERED (OnboardingId, TaskId),
    CONSTRAINT FK_OnboardingTaskAssignments_Onboarding FOREIGN KEY (OnboardingId) REFERENCES [recruitment].[Onboarding](OnboardingId),
    CONSTRAINT FK_OnboardingTaskAssignments_Tasks FOREIGN KEY (TaskId) REFERENCES [recruitment].[OnboardingTasks](TaskId),
    CONSTRAINT FK_OnboardingTaskAssignments_Users FOREIGN KEY (AssignedTo) REFERENCES [recruitment].[Users](UserId)
);

CREATE TABLE [recruitment].[CandidateJoiningDocuments] (
    DocumentId    BIGINT IDENTITY(1,1) NOT NULL,
    OnboardingId  BIGINT               NOT NULL,
    DocumentType  NVARCHAR(100)        NOT NULL,
    BlobPath      NVARCHAR(1000)       NOT NULL,
    UploadedAtUtc DATETIME2(3)         NOT NULL CONSTRAINT DF_CandidateJoiningDocuments_UploadedAtUtc DEFAULT (SYSUTCDATETIME()),
    CONSTRAINT PK_CandidateJoiningDocuments PRIMARY KEY CLUSTERED (DocumentId),
    CONSTRAINT FK_CandidateJoiningDocuments_Onboarding FOREIGN KEY (OnboardingId) REFERENCES [recruitment].[Onboarding](OnboardingId)
);

CREATE TABLE [recruitment].[EmployeeConversions] (
    OnboardingId   BIGINT               NOT NULL,
    EmployeeId     NVARCHAR(100)        NOT NULL,
    ConvertedAtUtc DATETIME2(3)         NOT NULL CONSTRAINT DF_EmployeeConversions_ConvertedAtUtc DEFAULT (SYSUTCDATETIME()),
    CONSTRAINT PK_EmployeeConversions PRIMARY KEY CLUSTERED (OnboardingId),
    CONSTRAINT FK_EmployeeConversions_Onboarding FOREIGN KEY (OnboardingId) REFERENCES [recruitment].[Onboarding](OnboardingId)
);
GO

/* ============================================================================
   4.7 Communications, Reports & Audit
   ============================================================================ */

CREATE TABLE [recruitment].[EmailTemplates] (
    TemplateId    BIGINT IDENTITY(1,1) NOT NULL,
    CompanyId     BIGINT               NOT NULL,
    Name          NVARCHAR(150)        NOT NULL,
    Subject       NVARCHAR(300)        NOT NULL,
    Body          NVARCHAR(MAX)        NOT NULL,
    IsActive      BIT                  NOT NULL CONSTRAINT DF_EmailTemplates_IsActive DEFAULT (1),
    RowVer        ROWVERSION           NOT NULL,
    CONSTRAINT PK_EmailTemplates PRIMARY KEY CLUSTERED (TemplateId),
    CONSTRAINT FK_EmailTemplates_Companies FOREIGN KEY (CompanyId) REFERENCES [recruitment].[Companies](CompanyId),
    CONSTRAINT UQ_EmailTemplates_Company_Name UNIQUE (CompanyId, Name)
);

CREATE TABLE [recruitment].[EmailTemplateVariables] (
    VariableId    BIGINT IDENTITY(1,1) NOT NULL,
    TemplateId    BIGINT               NOT NULL,
    VariableName  NVARCHAR(100)        NOT NULL,
    CONSTRAINT PK_EmailTemplateVariables PRIMARY KEY CLUSTERED (VariableId),
    CONSTRAINT FK_EmailTemplateVariables_Templates FOREIGN KEY (TemplateId) REFERENCES [recruitment].[EmailTemplates](TemplateId)
);

CREATE TABLE [recruitment].[EmailQueue] (
    EmailId       BIGINT IDENTITY(1,1) NOT NULL,
    Recipient     NVARCHAR(256)        NOT NULL,
    Subject       NVARCHAR(300)        NOT NULL,
    Body          NVARCHAR(MAX)        NOT NULL,
    Status        NVARCHAR(50)         NOT NULL,
    RetryCount    INT                  NOT NULL CONSTRAINT DF_EmailQueue_RetryCount DEFAULT (0),
    CreatedAtUtc  DATETIME2(3)         NOT NULL CONSTRAINT DF_EmailQueue_CreatedAtUtc DEFAULT (SYSUTCDATETIME()),
    CONSTRAINT PK_EmailQueue PRIMARY KEY CLUSTERED (EmailId)
);
CREATE INDEX IX_EmailQueue_Status ON [recruitment].[EmailQueue](Status, CreatedAtUtc);

CREATE TABLE [recruitment].[EmailLogs] (
    EmailLogId    BIGINT IDENTITY(1,1) NOT NULL,
    EmailId       BIGINT               NOT NULL,
    SentAtUtc     DATETIME2(3)         NOT NULL CONSTRAINT DF_EmailLogs_SentAtUtc DEFAULT (SYSUTCDATETIME()),
    Status        NVARCHAR(50)         NOT NULL,
    ErrorMessage  NVARCHAR(MAX)        NULL,
    CONSTRAINT PK_EmailLogs PRIMARY KEY CLUSTERED (EmailLogId),
    CONSTRAINT FK_EmailLogs_EmailQueue FOREIGN KEY (EmailId) REFERENCES [recruitment].[EmailQueue](EmailId)
);

CREATE TABLE [recruitment].[Notifications] (
    NotificationId BIGINT IDENTITY(1,1) NOT NULL,
    UserId         BIGINT               NOT NULL,
    Title          NVARCHAR(200)        NOT NULL,
    Message        NVARCHAR(1000)       NOT NULL,
    IsRead         BIT                  NOT NULL CONSTRAINT DF_Notifications_IsRead DEFAULT (0),
    CreatedAtUtc   DATETIME2(3)         NOT NULL CONSTRAINT DF_Notifications_CreatedAtUtc DEFAULT (SYSUTCDATETIME()),
    CONSTRAINT PK_Notifications PRIMARY KEY CLUSTERED (NotificationId),
    CONSTRAINT FK_Notifications_Users FOREIGN KEY (UserId) REFERENCES [recruitment].[Users](UserId)
);
CREATE INDEX IX_Notifications_UserId_IsRead ON [recruitment].[Notifications](UserId, IsRead);

CREATE TABLE [recruitment].[NotificationPreferences] (
    UserId        BIGINT               NOT NULL,
    EmailEnabled  BIT                  NOT NULL CONSTRAINT DF_NotificationPreferences_Email DEFAULT (1),
    InAppEnabled  BIT                  NOT NULL CONSTRAINT DF_NotificationPreferences_InApp DEFAULT (1),
    CONSTRAINT PK_NotificationPreferences PRIMARY KEY CLUSTERED (UserId),
    CONSTRAINT FK_NotificationPreferences_Users FOREIGN KEY (UserId) REFERENCES [recruitment].[Users](UserId)
);

CREATE TABLE [recruitment].[SavedReports] (
    ReportId      BIGINT IDENTITY(1,1) NOT NULL,
    UserId        BIGINT               NOT NULL,
    ReportName    NVARCHAR(200)        NOT NULL,
    Definition    NVARCHAR(MAX)        NOT NULL,
    CreatedAtUtc  DATETIME2(3)         NOT NULL CONSTRAINT DF_SavedReports_CreatedAtUtc DEFAULT (SYSUTCDATETIME()),
    CONSTRAINT PK_SavedReports PRIMARY KEY CLUSTERED (ReportId),
    CONSTRAINT FK_SavedReports_Users FOREIGN KEY (UserId) REFERENCES [recruitment].[Users](UserId)
);

CREATE TABLE [recruitment].[ReportSchedules] (
    ScheduleId    BIGINT IDENTITY(1,1) NOT NULL,
    ReportId      BIGINT               NOT NULL,
    Schedule      NVARCHAR(100)        NOT NULL, -- e.g., CRON expression
    IsActive      BIT                  NOT NULL CONSTRAINT DF_ReportSchedules_IsActive DEFAULT (1),
    CONSTRAINT PK_ReportSchedules PRIMARY KEY CLUSTERED (ScheduleId),
    CONSTRAINT FK_ReportSchedules_Reports FOREIGN KEY (ReportId) REFERENCES [recruitment].[SavedReports](ReportId)
);

CREATE TABLE [recruitment].[ExportHistory] (
    ExportId      BIGINT IDENTITY(1,1) NOT NULL,
    UserId        BIGINT               NOT NULL,
    FilePath      NVARCHAR(1000)       NOT NULL,
    CreatedAtUtc  DATETIME2(3)         NOT NULL CONSTRAINT DF_ExportHistory_CreatedAtUtc DEFAULT (SYSUTCDATETIME()),
    CONSTRAINT PK_ExportHistory PRIMARY KEY CLUSTERED (ExportId),
    CONSTRAINT FK_ExportHistory_Users FOREIGN KEY (UserId) REFERENCES [recruitment].[Users](UserId)
);

CREATE TABLE [recruitment].[AuditLogs] (
    AuditLogId    BIGINT IDENTITY(1,1) NOT NULL,
    EntityName    NVARCHAR(150)        NOT NULL,
    EntityId      BIGINT               NOT NULL,
    Action        NVARCHAR(50)         NOT NULL,
    OldValues     NVARCHAR(MAX)        NULL,
    NewValues     NVARCHAR(MAX)        NULL,
    UserId        BIGINT               NULL,
    CreatedAtUtc  DATETIME2(3)         NOT NULL CONSTRAINT DF_AuditLogs_CreatedAtUtc DEFAULT (SYSUTCDATETIME()),
    CONSTRAINT PK_AuditLogs PRIMARY KEY CLUSTERED (AuditLogId),
    CONSTRAINT FK_AuditLogs_Users FOREIGN KEY (UserId) REFERENCES [recruitment].[Users](UserId)
);
CREATE INDEX IX_AuditLogs_Entity ON [recruitment].[AuditLogs](EntityName, EntityId);

CREATE TABLE [recruitment].[SystemSettings] (
    SettingKey    NVARCHAR(150)        NOT NULL,
    SettingValue  NVARCHAR(MAX)        NULL,
    UpdatedAtUtc  DATETIME2(3)         NOT NULL CONSTRAINT DF_SystemSettings_UpdatedAtUtc DEFAULT (SYSUTCDATETIME()),
    CONSTRAINT PK_SystemSettings PRIMARY KEY CLUSTERED (SettingKey)
);

CREATE TABLE [recruitment].[FileAttachments] (
    AttachmentId  BIGINT IDENTITY(1,1) NOT NULL,
    EntityType    NVARCHAR(100)        NOT NULL,
    EntityId      BIGINT               NOT NULL,
    FileName      NVARCHAR(255)        NOT NULL,
    BlobPath      NVARCHAR(1000)       NOT NULL,
    UploadedAtUtc DATETIME2(3)         NOT NULL CONSTRAINT DF_FileAttachments_UploadedAtUtc DEFAULT (SYSUTCDATETIME()),
    CONSTRAINT PK_FileAttachments PRIMARY KEY CLUSTERED (AttachmentId)
);
CREATE INDEX IX_FileAttachments_Entity ON [recruitment].[FileAttachments](EntityType, EntityId);

CREATE TABLE [recruitment].[BackgroundJobLogs] (
    JobLogId       BIGINT IDENTITY(1,1) NOT NULL,
    JobName        NVARCHAR(200)        NOT NULL,
    Status         NVARCHAR(50)         NOT NULL,
    StartedAtUtc   DATETIME2(3)         NOT NULL,
    CompletedAtUtc DATETIME2(3)         NULL,
    ErrorMessage   NVARCHAR(MAX)        NULL,
    CONSTRAINT PK_BackgroundJobLogs PRIMARY KEY CLUSTERED (JobLogId)
);
GO