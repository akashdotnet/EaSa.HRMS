-- SQL Server HRMS schema. Run this against an empty database.
-- This script creates tables only; it does not create or select a database.
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
SET ANSI_PADDING ON;
SET ANSI_WARNINGS ON;
SET ARITHABORT ON;
SET CONCAT_NULL_YIELDS_NULL ON;
SET NUMERIC_ROUNDABORT OFF;
SET XACT_ABORT ON;
GO

-- Geographic and organization masters
CREATE TABLE dbo.Currencies (
	CurrencyId INT IDENTITY(1,1) CONSTRAINT PK_Currencies PRIMARY KEY,
	CurrencyCode CHAR(3) NOT NULL CONSTRAINT UQ_Currencies_Code UNIQUE,
	CurrencyName NVARCHAR(100) NOT NULL,
	Symbol NVARCHAR(10) NULL,
	IsActive BIT NOT NULL CONSTRAINT DF_Currencies_IsActive DEFAULT (1)
);

CREATE TABLE dbo.Countries (
	CountryId INT IDENTITY(1,1) CONSTRAINT PK_Countries PRIMARY KEY,
	CountryCode CHAR(2) NOT NULL CONSTRAINT UQ_Countries_Code UNIQUE,
	CountryName NVARCHAR(100) NOT NULL CONSTRAINT UQ_Countries_Name UNIQUE,
	IsActive BIT NOT NULL CONSTRAINT DF_Countries_IsActive DEFAULT (1)
);

CREATE TABLE dbo.States (
	StateId INT IDENTITY(1,1) CONSTRAINT PK_States PRIMARY KEY,
	CountryId INT NOT NULL,
	StateCode NVARCHAR(20) NULL,
	StateName NVARCHAR(100) NOT NULL,
	IsActive BIT NOT NULL CONSTRAINT DF_States_IsActive DEFAULT (1),
	CONSTRAINT FK_States_Countries FOREIGN KEY (CountryId) REFERENCES dbo.Countries(CountryId),
	CONSTRAINT UQ_States_Country_Name UNIQUE (CountryId, StateName)
);

CREATE TABLE dbo.Cities (
	CityId INT IDENTITY(1,1) CONSTRAINT PK_Cities PRIMARY KEY,
	StateId INT NOT NULL,
	CityName NVARCHAR(100) NOT NULL,
	IsActive BIT NOT NULL CONSTRAINT DF_Cities_IsActive DEFAULT (1),
	CONSTRAINT FK_Cities_States FOREIGN KEY (StateId) REFERENCES dbo.States(StateId),
	CONSTRAINT UQ_Cities_State_Name UNIQUE (StateId, CityName)
);

CREATE TABLE dbo.Companies (
	CompanyId INT IDENTITY(1,1) CONSTRAINT PK_Companies PRIMARY KEY,
	CompanyCode NVARCHAR(20) NOT NULL CONSTRAINT UQ_Companies_Code UNIQUE,
	CompanyName NVARCHAR(200) NOT NULL,
	LegalName NVARCHAR(250) NULL,
	RegistrationNumber NVARCHAR(100) NULL,
	CountryId INT NULL,
	CurrencyId INT NULL,
	IsActive BIT NOT NULL CONSTRAINT DF_Companies_IsActive DEFAULT (1),
	CreatedAt DATETIME2(0) NOT NULL CONSTRAINT DF_Companies_CreatedAt DEFAULT (SYSUTCDATETIME()),
	CONSTRAINT FK_Companies_Countries FOREIGN KEY (CountryId) REFERENCES dbo.Countries(CountryId),
	CONSTRAINT FK_Companies_Currencies FOREIGN KEY (CurrencyId) REFERENCES dbo.Currencies(CurrencyId)
);

CREATE TABLE dbo.Branches (
	BranchId INT IDENTITY(1,1) CONSTRAINT PK_Branches PRIMARY KEY,
	CompanyId INT NOT NULL,
	BranchCode NVARCHAR(20) NOT NULL,
	BranchName NVARCHAR(150) NOT NULL,
	AddressLine1 NVARCHAR(200) NULL,
	AddressLine2 NVARCHAR(200) NULL,
	CountryId INT NULL,
	StateId INT NULL,
	CityId INT NULL,
	PostalCode NVARCHAR(20) NULL,
	IsActive BIT NOT NULL CONSTRAINT DF_Branches_IsActive DEFAULT (1),
	CONSTRAINT FK_Branches_Companies FOREIGN KEY (CompanyId) REFERENCES dbo.Companies(CompanyId),
	CONSTRAINT FK_Branches_Countries FOREIGN KEY (CountryId) REFERENCES dbo.Countries(CountryId),
	CONSTRAINT FK_Branches_States FOREIGN KEY (StateId) REFERENCES dbo.States(StateId),
	CONSTRAINT FK_Branches_Cities FOREIGN KEY (CityId) REFERENCES dbo.Cities(CityId),
	CONSTRAINT UQ_Branches_Company_Code UNIQUE (CompanyId, BranchCode)
);

CREATE TABLE dbo.Divisions (
	DivisionId INT IDENTITY(1,1) CONSTRAINT PK_Divisions PRIMARY KEY,
	CompanyId INT NOT NULL,
	DivisionCode NVARCHAR(20) NOT NULL,
	DivisionName NVARCHAR(150) NOT NULL,
	IsActive BIT NOT NULL CONSTRAINT DF_Divisions_IsActive DEFAULT (1),
	CONSTRAINT FK_Divisions_Companies FOREIGN KEY (CompanyId) REFERENCES dbo.Companies(CompanyId),
	CONSTRAINT UQ_Divisions_Company_Code UNIQUE (CompanyId, DivisionCode)
);

CREATE TABLE dbo.BusinessUnits (
	BusinessUnitId INT IDENTITY(1,1) CONSTRAINT PK_BusinessUnits PRIMARY KEY,
	CompanyId INT NOT NULL,
	DivisionId INT NULL,
	BusinessUnitCode NVARCHAR(20) NOT NULL,
	BusinessUnitName NVARCHAR(150) NOT NULL,
	IsActive BIT NOT NULL CONSTRAINT DF_BusinessUnits_IsActive DEFAULT (1),
	CONSTRAINT FK_BusinessUnits_Companies FOREIGN KEY (CompanyId) REFERENCES dbo.Companies(CompanyId),
	CONSTRAINT FK_BusinessUnits_Divisions FOREIGN KEY (DivisionId) REFERENCES dbo.Divisions(DivisionId),
	CONSTRAINT UQ_BusinessUnits_Company_Code UNIQUE (CompanyId, BusinessUnitCode)
);

CREATE TABLE dbo.Departments (
	DepartmentId INT IDENTITY(1,1) CONSTRAINT PK_Departments PRIMARY KEY,
	CompanyId INT NOT NULL,
	ParentDepartmentId INT NULL,
	DepartmentCode NVARCHAR(20) NOT NULL,
	DepartmentName NVARCHAR(150) NOT NULL,
	IsActive BIT NOT NULL CONSTRAINT DF_Departments_IsActive DEFAULT (1),
	CONSTRAINT FK_Departments_Companies FOREIGN KEY (CompanyId) REFERENCES dbo.Companies(CompanyId),
	CONSTRAINT FK_Departments_Parent FOREIGN KEY (ParentDepartmentId) REFERENCES dbo.Departments(DepartmentId),
	CONSTRAINT UQ_Departments_Company_Code UNIQUE (CompanyId, DepartmentCode)
);

CREATE TABLE dbo.JobGrades (
	JobGradeId INT IDENTITY(1,1) CONSTRAINT PK_JobGrades PRIMARY KEY,
	CompanyId INT NOT NULL,
	GradeCode NVARCHAR(20) NOT NULL,
	GradeName NVARCHAR(100) NOT NULL,
	Description NVARCHAR(300) NULL,
	IsActive BIT NOT NULL CONSTRAINT DF_JobGrades_IsActive DEFAULT (1),
	CONSTRAINT FK_JobGrades_Companies FOREIGN KEY (CompanyId) REFERENCES dbo.Companies(CompanyId),
	CONSTRAINT UQ_JobGrades_Company_Code UNIQUE (CompanyId, GradeCode)
);

CREATE TABLE dbo.Designations (
	DesignationId INT IDENTITY(1,1) CONSTRAINT PK_Designations PRIMARY KEY,
	CompanyId INT NOT NULL,
	JobGradeId INT NULL,
	DesignationCode NVARCHAR(20) NOT NULL,
	DesignationName NVARCHAR(150) NOT NULL,
	IsActive BIT NOT NULL CONSTRAINT DF_Designations_IsActive DEFAULT (1),
	CONSTRAINT FK_Designations_Companies FOREIGN KEY (CompanyId) REFERENCES dbo.Companies(CompanyId),
	CONSTRAINT FK_Designations_JobGrades FOREIGN KEY (JobGradeId) REFERENCES dbo.JobGrades(JobGradeId),
	CONSTRAINT UQ_Designations_Company_Code UNIQUE (CompanyId, DesignationCode)
);

CREATE TABLE dbo.CostCenters (
	CostCenterId INT IDENTITY(1,1) CONSTRAINT PK_CostCenters PRIMARY KEY,
	CompanyId INT NOT NULL,
	CostCenterCode NVARCHAR(30) NOT NULL,
	CostCenterName NVARCHAR(150) NOT NULL,
	IsActive BIT NOT NULL CONSTRAINT DF_CostCenters_Active DEFAULT (1),
	CONSTRAINT FK_CostCenters_Companies FOREIGN KEY (CompanyId) REFERENCES dbo.Companies(CompanyId),
	CONSTRAINT UQ_CostCenters_Company_Code UNIQUE (CompanyId, CostCenterCode)
);

CREATE TABLE dbo.EmploymentTypes (
	EmploymentTypeId INT IDENTITY(1,1) CONSTRAINT PK_EmploymentTypes PRIMARY KEY,
	TypeCode NVARCHAR(20) NOT NULL CONSTRAINT UQ_EmploymentTypes_Code UNIQUE,
	TypeName NVARCHAR(100) NOT NULL,
	IsActive BIT NOT NULL CONSTRAINT DF_EmploymentTypes_IsActive DEFAULT (1)
);

CREATE TABLE dbo.EmployeeStatuses (
	EmployeeStatusId INT IDENTITY(1,1) CONSTRAINT PK_EmployeeStatuses PRIMARY KEY,
	StatusCode NVARCHAR(20) NOT NULL CONSTRAINT UQ_EmployeeStatuses_Code UNIQUE,
	StatusName NVARCHAR(100) NOT NULL,
	IsActive BIT NOT NULL CONSTRAINT DF_EmployeeStatuses_IsActive DEFAULT (1)
);

CREATE TABLE dbo.Genders (
	GenderId INT IDENTITY(1,1) CONSTRAINT PK_Genders PRIMARY KEY,
	GenderCode NVARCHAR(20) NOT NULL CONSTRAINT UQ_Genders_Code UNIQUE,
	GenderName NVARCHAR(100) NOT NULL,
	IsActive BIT NOT NULL CONSTRAINT DF_Genders_IsActive DEFAULT (1)
);

CREATE TABLE dbo.MaritalStatuses (
	MaritalStatusId INT IDENTITY(1,1) CONSTRAINT PK_MaritalStatuses PRIMARY KEY,
	StatusCode NVARCHAR(20) NOT NULL CONSTRAINT UQ_MaritalStatuses_Code UNIQUE,
	StatusName NVARCHAR(100) NOT NULL,
	IsActive BIT NOT NULL CONSTRAINT DF_MaritalStatuses_IsActive DEFAULT (1)
);

CREATE TABLE dbo.BloodGroups (
	BloodGroupId INT IDENTITY(1,1) CONSTRAINT PK_BloodGroups PRIMARY KEY,
	BloodGroupName NVARCHAR(10) NOT NULL CONSTRAINT UQ_BloodGroups_Name UNIQUE,
	IsActive BIT NOT NULL CONSTRAINT DF_BloodGroups_IsActive DEFAULT (1)
);

CREATE TABLE dbo.RelationshipTypes (
	RelationshipTypeId INT IDENTITY(1,1) CONSTRAINT PK_RelationshipTypes PRIMARY KEY,
	RelationshipCode NVARCHAR(20) NOT NULL CONSTRAINT UQ_RelationshipTypes_Code UNIQUE,
	RelationshipName NVARCHAR(100) NOT NULL,
	IsActive BIT NOT NULL CONSTRAINT DF_RelationshipTypes_IsActive DEFAULT (1)
);

CREATE TABLE dbo.DocumentTypes (
	DocumentTypeId INT IDENTITY(1,1) CONSTRAINT PK_DocumentTypes PRIMARY KEY,
	DocumentCode NVARCHAR(30) NOT NULL CONSTRAINT UQ_DocumentTypes_Code UNIQUE,
	DocumentName NVARCHAR(150) NOT NULL,
	RequiresExpiryDate BIT NOT NULL CONSTRAINT DF_DocumentTypes_Expiry DEFAULT (0),
	IsActive BIT NOT NULL CONSTRAINT DF_DocumentTypes_IsActive DEFAULT (1)
);

CREATE TABLE dbo.EducationLevels (
	EducationLevelId INT IDENTITY(1,1) CONSTRAINT PK_EducationLevels PRIMARY KEY,
	LevelCode NVARCHAR(20) NOT NULL CONSTRAINT UQ_EducationLevels_Code UNIQUE,
	LevelName NVARCHAR(100) NOT NULL,
	IsActive BIT NOT NULL CONSTRAINT DF_EducationLevels_IsActive DEFAULT (1)
);

CREATE TABLE dbo.Skills (
	SkillId INT IDENTITY(1,1) CONSTRAINT PK_Skills PRIMARY KEY,
	SkillName NVARCHAR(100) NOT NULL CONSTRAINT UQ_Skills_Name UNIQUE,
	IsActive BIT NOT NULL CONSTRAINT DF_Skills_IsActive DEFAULT (1)
);

CREATE TABLE dbo.WorkModes (
	WorkModeId INT IDENTITY(1,1) CONSTRAINT PK_WorkModes PRIMARY KEY,
	WorkModeCode NVARCHAR(20) NOT NULL CONSTRAINT UQ_WorkModes_Code UNIQUE,
	WorkModeName NVARCHAR(100) NOT NULL,
	IsActive BIT NOT NULL CONSTRAINT DF_WorkModes_IsActive DEFAULT (1)
);

CREATE TABLE dbo.WorkLocations (
	WorkLocationId INT IDENTITY(1,1) CONSTRAINT PK_WorkLocations PRIMARY KEY,
	CompanyId INT NOT NULL,
	BranchId INT NULL,
	LocationCode NVARCHAR(20) NOT NULL,
	LocationName NVARCHAR(150) NOT NULL,
	IsRemote BIT NOT NULL CONSTRAINT DF_WorkLocations_IsRemote DEFAULT (0),
	IsActive BIT NOT NULL CONSTRAINT DF_WorkLocations_IsActive DEFAULT (1),
	CONSTRAINT FK_WorkLocations_Companies FOREIGN KEY (CompanyId) REFERENCES dbo.Companies(CompanyId),
	CONSTRAINT FK_WorkLocations_Branches FOREIGN KEY (BranchId) REFERENCES dbo.Branches(BranchId),
	CONSTRAINT UQ_WorkLocations_Company_Code UNIQUE (CompanyId, LocationCode)
);

-- Employee master and employee-related records
CREATE TABLE dbo.Employees (
	EmployeeId INT IDENTITY(1,1) CONSTRAINT PK_Employees PRIMARY KEY,
	CompanyId INT NOT NULL,
	EmployeeNumber NVARCHAR(30) NOT NULL,
	FirstName NVARCHAR(100) NOT NULL,
	MiddleName NVARCHAR(100) NULL,
	LastName NVARCHAR(100) NOT NULL,
	PreferredName NVARCHAR(100) NULL,
	DateOfBirth DATE NULL,
	GenderId INT NULL,
	MaritalStatusId INT NULL,
	BloodGroupId INT NULL,
	NationalityCountryId INT NULL,
	PersonalEmail NVARCHAR(254) NULL,
	CompanyEmail NVARCHAR(254) NULL,
	MobilePhone NVARCHAR(30) NULL,
	HireDate DATE NOT NULL,
	TerminationDate DATE NULL,
	IsDeleted BIT NOT NULL CONSTRAINT DF_Employees_IsDeleted DEFAULT (0),
	DeletedAt DATETIME2(0) NULL,
	EmployeeStatusId INT NOT NULL,
	CreatedAt DATETIME2(0) NOT NULL CONSTRAINT DF_Employees_CreatedAt DEFAULT (SYSUTCDATETIME()),
	UpdatedAt DATETIME2(0) NULL,
	RowVersion ROWVERSION NOT NULL,
	CONSTRAINT FK_Employees_Companies FOREIGN KEY (CompanyId) REFERENCES dbo.Companies(CompanyId),
	CONSTRAINT FK_Employees_Genders FOREIGN KEY (GenderId) REFERENCES dbo.Genders(GenderId),
	CONSTRAINT FK_Employees_MaritalStatuses FOREIGN KEY (MaritalStatusId) REFERENCES dbo.MaritalStatuses(MaritalStatusId),
	CONSTRAINT FK_Employees_BloodGroups FOREIGN KEY (BloodGroupId) REFERENCES dbo.BloodGroups(BloodGroupId),
	CONSTRAINT FK_Employees_Nationality FOREIGN KEY (NationalityCountryId) REFERENCES dbo.Countries(CountryId),
	CONSTRAINT FK_Employees_Statuses FOREIGN KEY (EmployeeStatusId) REFERENCES dbo.EmployeeStatuses(EmployeeStatusId),
	CONSTRAINT UQ_Employees_Company_Number UNIQUE (CompanyId, EmployeeNumber),
	CONSTRAINT CK_Employees_Dates CHECK (TerminationDate IS NULL OR TerminationDate >= HireDate)
);
CREATE UNIQUE INDEX UX_Employees_CompanyEmail ON dbo.Employees(CompanyId, CompanyEmail) WHERE CompanyEmail IS NOT NULL;

CREATE TABLE dbo.EmployeeEmploymentHistory (
	EmploymentHistoryId BIGINT IDENTITY(1,1) CONSTRAINT PK_EmployeeEmploymentHistory PRIMARY KEY,
	EmployeeId INT NOT NULL,
	CompanyId INT NOT NULL,
	BusinessUnitId INT NULL,
	DepartmentId INT NULL,
	DesignationId INT NULL,
	JobGradeId INT NULL,
	BranchId INT NULL,
	WorkLocationId INT NULL,
	WorkModeId INT NULL,
	EmploymentTypeId INT NOT NULL,
	ManagerEmployeeId INT NULL,
	CostCenterId INT NULL,
	EffectiveFrom DATE NOT NULL,
	EffectiveTo DATE NULL,
	ChangeReason NVARCHAR(300) NULL,
	CONSTRAINT FK_EmploymentHistory_Employees FOREIGN KEY (EmployeeId) REFERENCES dbo.Employees(EmployeeId),
	CONSTRAINT FK_EmploymentHistory_Companies FOREIGN KEY (CompanyId) REFERENCES dbo.Companies(CompanyId),
	CONSTRAINT FK_EmploymentHistory_BusinessUnits FOREIGN KEY (BusinessUnitId) REFERENCES dbo.BusinessUnits(BusinessUnitId),
	CONSTRAINT FK_EmploymentHistory_Departments FOREIGN KEY (DepartmentId) REFERENCES dbo.Departments(DepartmentId),
	CONSTRAINT FK_EmploymentHistory_Designations FOREIGN KEY (DesignationId) REFERENCES dbo.Designations(DesignationId),
	CONSTRAINT FK_EmploymentHistory_JobGrades FOREIGN KEY (JobGradeId) REFERENCES dbo.JobGrades(JobGradeId),
	CONSTRAINT FK_EmploymentHistory_Branches FOREIGN KEY (BranchId) REFERENCES dbo.Branches(BranchId),
	CONSTRAINT FK_EmploymentHistory_WorkLocations FOREIGN KEY (WorkLocationId) REFERENCES dbo.WorkLocations(WorkLocationId),
	CONSTRAINT FK_EmploymentHistory_WorkModes FOREIGN KEY (WorkModeId) REFERENCES dbo.WorkModes(WorkModeId),
	CONSTRAINT FK_EmploymentHistory_EmploymentTypes FOREIGN KEY (EmploymentTypeId) REFERENCES dbo.EmploymentTypes(EmploymentTypeId),
	CONSTRAINT FK_EmploymentHistory_Manager FOREIGN KEY (ManagerEmployeeId) REFERENCES dbo.Employees(EmployeeId),
	CONSTRAINT FK_EmploymentHistory_CostCenters FOREIGN KEY (CostCenterId) REFERENCES dbo.CostCenters(CostCenterId),
	CONSTRAINT CK_EmploymentHistory_Dates CHECK (EffectiveTo IS NULL OR EffectiveTo >= EffectiveFrom)
);
CREATE INDEX IX_EmploymentHistory_Employee_Dates ON dbo.EmployeeEmploymentHistory(EmployeeId, EffectiveFrom DESC, EffectiveTo);
CREATE UNIQUE INDEX UX_EmploymentHistory_Current ON dbo.EmployeeEmploymentHistory(EmployeeId) WHERE EffectiveTo IS NULL;

CREATE TABLE dbo.EmployeeAddresses (
	EmployeeAddressId INT IDENTITY(1,1) CONSTRAINT PK_EmployeeAddresses PRIMARY KEY,
	EmployeeId INT NOT NULL,
	AddressType NVARCHAR(20) NOT NULL,
	AddressLine1 NVARCHAR(200) NOT NULL,
	AddressLine2 NVARCHAR(200) NULL,
	CountryId INT NULL,
	StateId INT NULL,
	CityId INT NULL,
	PostalCode NVARCHAR(20) NULL,
	IsPrimary BIT NOT NULL CONSTRAINT DF_EmployeeAddresses_IsPrimary DEFAULT (0),
	CONSTRAINT FK_EmployeeAddresses_Employees FOREIGN KEY (EmployeeId) REFERENCES dbo.Employees(EmployeeId),
	CONSTRAINT FK_EmployeeAddresses_Countries FOREIGN KEY (CountryId) REFERENCES dbo.Countries(CountryId),
	CONSTRAINT FK_EmployeeAddresses_States FOREIGN KEY (StateId) REFERENCES dbo.States(StateId),
	CONSTRAINT FK_EmployeeAddresses_Cities FOREIGN KEY (CityId) REFERENCES dbo.Cities(CityId)
);
CREATE UNIQUE INDEX UX_EmployeeAddresses_Primary ON dbo.EmployeeAddresses(EmployeeId) WHERE IsPrimary = 1;

CREATE TABLE dbo.EmployeeContacts (
	EmployeeContactId INT IDENTITY(1,1) CONSTRAINT PK_EmployeeContacts PRIMARY KEY,
	EmployeeId INT NOT NULL,
	RelationshipTypeId INT NOT NULL,
	ContactName NVARCHAR(200) NOT NULL,
	Phone NVARCHAR(30) NOT NULL,
	Email NVARCHAR(254) NULL,
	IsEmergencyContact BIT NOT NULL CONSTRAINT DF_EmployeeContacts_Emergency DEFAULT (0),
	IsDependent BIT NOT NULL CONSTRAINT DF_EmployeeContacts_Dependent DEFAULT (0),
	CONSTRAINT FK_EmployeeContacts_Employees FOREIGN KEY (EmployeeId) REFERENCES dbo.Employees(EmployeeId),
	CONSTRAINT FK_EmployeeContacts_RelationshipTypes FOREIGN KEY (RelationshipTypeId) REFERENCES dbo.RelationshipTypes(RelationshipTypeId)
);

CREATE TABLE dbo.EmployeeDependents (
	EmployeeDependentId INT IDENTITY(1,1) CONSTRAINT PK_EmployeeDependents PRIMARY KEY,
	EmployeeId INT NOT NULL,
	RelationshipTypeId INT NOT NULL,
	FirstName NVARCHAR(100) NOT NULL,
	LastName NVARCHAR(100) NOT NULL,
	DateOfBirth DATE NULL,
	GenderId INT NULL,
	IsBeneficiary BIT NOT NULL CONSTRAINT DF_EmployeeDependents_Beneficiary DEFAULT (0),
	IsActive BIT NOT NULL CONSTRAINT DF_EmployeeDependents_Active DEFAULT (1),
	CONSTRAINT FK_EmployeeDependents_Employees FOREIGN KEY (EmployeeId) REFERENCES dbo.Employees(EmployeeId),
	CONSTRAINT FK_EmployeeDependents_Relationships FOREIGN KEY (RelationshipTypeId) REFERENCES dbo.RelationshipTypes(RelationshipTypeId),
	CONSTRAINT FK_EmployeeDependents_Genders FOREIGN KEY (GenderId) REFERENCES dbo.Genders(GenderId)
);

CREATE TABLE dbo.EmployeeEducation (
	EmployeeEducationId INT IDENTITY(1,1) CONSTRAINT PK_EmployeeEducation PRIMARY KEY,
	EmployeeId INT NOT NULL,
	EducationLevelId INT NULL,
	InstitutionName NVARCHAR(200) NOT NULL,
	Qualification NVARCHAR(200) NULL,
	FieldOfStudy NVARCHAR(150) NULL,
	StartDate DATE NULL,
	EndDate DATE NULL,
	Result NVARCHAR(50) NULL,
	CONSTRAINT FK_EmployeeEducation_Employees FOREIGN KEY (EmployeeId) REFERENCES dbo.Employees(EmployeeId),
	CONSTRAINT FK_EmployeeEducation_Levels FOREIGN KEY (EducationLevelId) REFERENCES dbo.EducationLevels(EducationLevelId),
	CONSTRAINT CK_EmployeeEducation_Dates CHECK (EndDate IS NULL OR StartDate IS NULL OR EndDate >= StartDate)
);

CREATE TABLE dbo.EmployeeDocuments (
	EmployeeDocumentId BIGINT IDENTITY(1,1) CONSTRAINT PK_EmployeeDocuments PRIMARY KEY,
	EmployeeId INT NOT NULL,
	DocumentTypeId INT NOT NULL,
	DocumentNumber NVARCHAR(100) NULL,
	FileReference NVARCHAR(500) NOT NULL,
	IssueDate DATE NULL,
	ExpiryDate DATE NULL,
	UploadedAt DATETIME2(0) NOT NULL CONSTRAINT DF_EmployeeDocuments_UploadedAt DEFAULT (SYSUTCDATETIME()),
	CONSTRAINT FK_EmployeeDocuments_Employees FOREIGN KEY (EmployeeId) REFERENCES dbo.Employees(EmployeeId),
	CONSTRAINT FK_EmployeeDocuments_Types FOREIGN KEY (DocumentTypeId) REFERENCES dbo.DocumentTypes(DocumentTypeId),
	CONSTRAINT CK_EmployeeDocuments_Dates CHECK (ExpiryDate IS NULL OR IssueDate IS NULL OR ExpiryDate >= IssueDate)
);

CREATE TABLE dbo.EmployeeBankAccounts (
	EmployeeBankAccountId INT IDENTITY(1,1) CONSTRAINT PK_EmployeeBankAccounts PRIMARY KEY,
	EmployeeId INT NOT NULL,
	BankName NVARCHAR(150) NOT NULL,
	AccountHolderName NVARCHAR(200) NOT NULL,
	AccountNumberEncrypted VARBINARY(MAX) NOT NULL,
	RoutingCodeEncrypted VARBINARY(512) NULL,
	CountryId INT NULL,
	CurrencyId INT NULL,
	IsPrimary BIT NOT NULL CONSTRAINT DF_EmployeeBankAccounts_Primary DEFAULT (0),
	IsActive BIT NOT NULL CONSTRAINT DF_EmployeeBankAccounts_Active DEFAULT (1),
	CONSTRAINT FK_EmployeeBankAccounts_Employees FOREIGN KEY (EmployeeId) REFERENCES dbo.Employees(EmployeeId),
	CONSTRAINT FK_EmployeeBankAccounts_Countries FOREIGN KEY (CountryId) REFERENCES dbo.Countries(CountryId),
	CONSTRAINT FK_EmployeeBankAccounts_Currencies FOREIGN KEY (CurrencyId) REFERENCES dbo.Currencies(CurrencyId)
);
CREATE UNIQUE INDEX UX_EmployeeBankAccounts_Primary ON dbo.EmployeeBankAccounts(EmployeeId) WHERE IsPrimary = 1 AND IsActive = 1;

CREATE TABLE dbo.EmployeeExperiences (
	EmployeeExperienceId BIGINT IDENTITY(1,1) CONSTRAINT PK_EmployeeExperiences PRIMARY KEY,
	EmployeeId INT NOT NULL,
	EmployerName NVARCHAR(200) NOT NULL,
	JobTitle NVARCHAR(150) NULL,
	StartDate DATE NULL,
	EndDate DATE NULL,
	Description NVARCHAR(1000) NULL,
	CONSTRAINT FK_EmployeeExperiences_Employees FOREIGN KEY (EmployeeId) REFERENCES dbo.Employees(EmployeeId),
	CONSTRAINT CK_EmployeeExperiences_Dates CHECK (EndDate IS NULL OR StartDate IS NULL OR EndDate >= StartDate)
);

CREATE TABLE dbo.EmployeeCertifications (
	EmployeeCertificationId BIGINT IDENTITY(1,1) CONSTRAINT PK_EmployeeCertifications PRIMARY KEY,
	EmployeeId INT NOT NULL,
	CertificationName NVARCHAR(200) NOT NULL,
	IssuingOrganization NVARCHAR(200) NULL,
	IssueDate DATE NULL,
	ExpiryDate DATE NULL,
	CredentialReference NVARCHAR(300) NULL,
	CONSTRAINT FK_EmployeeCertifications_Employees FOREIGN KEY (EmployeeId) REFERENCES dbo.Employees(EmployeeId),
	CONSTRAINT CK_EmployeeCertifications_Dates CHECK (ExpiryDate IS NULL OR IssueDate IS NULL OR ExpiryDate >= IssueDate)
);

CREATE TABLE dbo.EmployeeSkills (
	EmployeeId INT NOT NULL,
	SkillId INT NOT NULL,
	ProficiencyLevel TINYINT NULL,
	YearsExperience DECIMAL(4,1) NULL,
	CONSTRAINT PK_EmployeeSkills PRIMARY KEY (EmployeeId, SkillId),
	CONSTRAINT FK_EmployeeSkills_Employees FOREIGN KEY (EmployeeId) REFERENCES dbo.Employees(EmployeeId),
	CONSTRAINT FK_EmployeeSkills_Skills FOREIGN KEY (SkillId) REFERENCES dbo.Skills(SkillId),
	CONSTRAINT CK_EmployeeSkills_Proficiency CHECK (ProficiencyLevel IS NULL OR ProficiencyLevel BETWEEN 1 AND 5),
	CONSTRAINT CK_EmployeeSkills_Experience CHECK (YearsExperience IS NULL OR YearsExperience >= 0)
);

-- User access control. Store a password hash produced by a secure identity library, never a plain password.
CREATE TABLE dbo.Users (
	UserId INT IDENTITY(1,1) CONSTRAINT PK_Users PRIMARY KEY,
	EmployeeId INT NULL,
	UserName NVARCHAR(100) NOT NULL CONSTRAINT UQ_Users_UserName UNIQUE,
	PasswordHash NVARCHAR(500) NOT NULL,
	IsActive BIT NOT NULL CONSTRAINT DF_Users_IsActive DEFAULT (1),
	LastLoginAt DATETIME2(0) NULL,
	CreatedAt DATETIME2(0) NOT NULL CONSTRAINT DF_Users_CreatedAt DEFAULT (SYSUTCDATETIME()),
	CONSTRAINT FK_Users_Employees FOREIGN KEY (EmployeeId) REFERENCES dbo.Employees(EmployeeId)
);

CREATE TABLE dbo.Roles (
	RoleId INT IDENTITY(1,1) CONSTRAINT PK_Roles PRIMARY KEY,
	RoleCode NVARCHAR(50) NOT NULL CONSTRAINT UQ_Roles_Code UNIQUE,
	RoleName NVARCHAR(100) NOT NULL,
	IsActive BIT NOT NULL CONSTRAINT DF_Roles_IsActive DEFAULT (1)
);

CREATE TABLE dbo.Permissions (
	PermissionId INT IDENTITY(1,1) CONSTRAINT PK_Permissions PRIMARY KEY,
	PermissionCode NVARCHAR(100) NOT NULL CONSTRAINT UQ_Permissions_Code UNIQUE,
	PermissionName NVARCHAR(150) NOT NULL
);

CREATE TABLE dbo.UserRoles (
	UserId INT NOT NULL,
	RoleId INT NOT NULL,
	CONSTRAINT PK_UserRoles PRIMARY KEY (UserId, RoleId),
	CONSTRAINT FK_UserRoles_Users FOREIGN KEY (UserId) REFERENCES dbo.Users(UserId),
	CONSTRAINT FK_UserRoles_Roles FOREIGN KEY (RoleId) REFERENCES dbo.Roles(RoleId)
);

CREATE TABLE dbo.RolePermissions (
	RoleId INT NOT NULL,
	PermissionId INT NOT NULL,
	CONSTRAINT PK_RolePermissions PRIMARY KEY (RoleId, PermissionId),
	CONSTRAINT FK_RolePermissions_Roles FOREIGN KEY (RoleId) REFERENCES dbo.Roles(RoleId),
	CONSTRAINT FK_RolePermissions_Permissions FOREIGN KEY (PermissionId) REFERENCES dbo.Permissions(PermissionId)
);

-- Leave, shifts, holidays, and attendance
CREATE TABLE dbo.LeaveTypes (
	LeaveTypeId INT IDENTITY(1,1) CONSTRAINT PK_LeaveTypes PRIMARY KEY,
	CompanyId INT NOT NULL,
	LeaveCode NVARCHAR(20) NOT NULL,
	LeaveName NVARCHAR(100) NOT NULL,
	IsPaid BIT NOT NULL CONSTRAINT DF_LeaveTypes_Paid DEFAULT (1),
	RequiresApproval BIT NOT NULL CONSTRAINT DF_LeaveTypes_Approval DEFAULT (1),
	IsActive BIT NOT NULL CONSTRAINT DF_LeaveTypes_Active DEFAULT (1),
	CONSTRAINT FK_LeaveTypes_Companies FOREIGN KEY (CompanyId) REFERENCES dbo.Companies(CompanyId),
	CONSTRAINT UQ_LeaveTypes_Company_Code UNIQUE (CompanyId, LeaveCode)
);

CREATE TABLE dbo.LeavePolicies (
	LeavePolicyId INT IDENTITY(1,1) CONSTRAINT PK_LeavePolicies PRIMARY KEY,
	CompanyId INT NOT NULL,
	LeaveTypeId INT NOT NULL,
	EmploymentTypeId INT NULL,
	AnnualEntitlement DECIMAL(8,2) NOT NULL,
	CarryForwardLimit DECIMAL(8,2) NOT NULL CONSTRAINT DF_LeavePolicies_Carry DEFAULT (0),
	IsActive BIT NOT NULL CONSTRAINT DF_LeavePolicies_Active DEFAULT (1),
	CONSTRAINT FK_LeavePolicies_Companies FOREIGN KEY (CompanyId) REFERENCES dbo.Companies(CompanyId),
	CONSTRAINT FK_LeavePolicies_LeaveTypes FOREIGN KEY (LeaveTypeId) REFERENCES dbo.LeaveTypes(LeaveTypeId),
	CONSTRAINT FK_LeavePolicies_EmploymentTypes FOREIGN KEY (EmploymentTypeId) REFERENCES dbo.EmploymentTypes(EmploymentTypeId),
	CONSTRAINT CK_LeavePolicies_Entitlement CHECK (AnnualEntitlement >= 0 AND CarryForwardLimit >= 0)
);

CREATE TABLE dbo.Shifts (
	ShiftId INT IDENTITY(1,1) CONSTRAINT PK_Shifts PRIMARY KEY,
	CompanyId INT NOT NULL,
	ShiftCode NVARCHAR(20) NOT NULL,
	ShiftName NVARCHAR(100) NOT NULL,
	StartTime TIME(0) NOT NULL,
	EndTime TIME(0) NOT NULL,
	IsActive BIT NOT NULL CONSTRAINT DF_Shifts_Active DEFAULT (1),
	CONSTRAINT FK_Shifts_Companies FOREIGN KEY (CompanyId) REFERENCES dbo.Companies(CompanyId),
	CONSTRAINT UQ_Shifts_Company_Code UNIQUE (CompanyId, ShiftCode)
);

CREATE TABLE dbo.EmployeeShiftAssignments (
	EmployeeShiftAssignmentId BIGINT IDENTITY(1,1) CONSTRAINT PK_EmployeeShiftAssignments PRIMARY KEY,
	EmployeeId INT NOT NULL,
	ShiftId INT NOT NULL,
	EffectiveFrom DATE NOT NULL,
	EffectiveTo DATE NULL,
	CONSTRAINT FK_ShiftAssignments_Employees FOREIGN KEY (EmployeeId) REFERENCES dbo.Employees(EmployeeId),
	CONSTRAINT FK_ShiftAssignments_Shifts FOREIGN KEY (ShiftId) REFERENCES dbo.Shifts(ShiftId),
	CONSTRAINT CK_ShiftAssignments_Dates CHECK (EffectiveTo IS NULL OR EffectiveTo >= EffectiveFrom)
);

CREATE TABLE dbo.HolidayCalendars (
	HolidayCalendarId INT IDENTITY(1,1) CONSTRAINT PK_HolidayCalendars PRIMARY KEY,
	CompanyId INT NOT NULL,
	CalendarCode NVARCHAR(20) NOT NULL,
	CalendarName NVARCHAR(100) NOT NULL,
	IsActive BIT NOT NULL CONSTRAINT DF_HolidayCalendars_Active DEFAULT (1),
	CONSTRAINT FK_HolidayCalendars_Companies FOREIGN KEY (CompanyId) REFERENCES dbo.Companies(CompanyId),
	CONSTRAINT UQ_HolidayCalendars_Company_Code UNIQUE (CompanyId, CalendarCode)
);

CREATE TABLE dbo.Holidays (
	HolidayId INT IDENTITY(1,1) CONSTRAINT PK_Holidays PRIMARY KEY,
	HolidayCalendarId INT NOT NULL,
	HolidayName NVARCHAR(150) NOT NULL,
	HolidayDate DATE NOT NULL,
	IsOptional BIT NOT NULL CONSTRAINT DF_Holidays_Optional DEFAULT (0),
	CONSTRAINT FK_Holidays_Calendars FOREIGN KEY (HolidayCalendarId) REFERENCES dbo.HolidayCalendars(HolidayCalendarId),
	CONSTRAINT UQ_Holidays_Calendar_Date UNIQUE (HolidayCalendarId, HolidayDate)
);

CREATE TABLE dbo.AttendanceStatuses (
	AttendanceStatusId INT IDENTITY(1,1) CONSTRAINT PK_AttendanceStatuses PRIMARY KEY,
	StatusCode NVARCHAR(20) NOT NULL CONSTRAINT UQ_AttendanceStatuses_Code UNIQUE,
	StatusName NVARCHAR(100) NOT NULL,
	IsActive BIT NOT NULL CONSTRAINT DF_AttendanceStatuses_Active DEFAULT (1)
);

CREATE TABLE dbo.AttendanceRecords (
	AttendanceRecordId BIGINT IDENTITY(1,1) CONSTRAINT PK_AttendanceRecords PRIMARY KEY,
	EmployeeId INT NOT NULL,
	AttendanceDate DATE NOT NULL,
	ShiftId INT NULL,
	AttendanceStatusId INT NOT NULL,
	CheckInAt DATETIME2(0) NULL,
	CheckOutAt DATETIME2(0) NULL,
	WorkedMinutes INT NULL,
	OvertimeMinutes INT NOT NULL CONSTRAINT DF_AttendanceRecords_Overtime DEFAULT (0),
	Notes NVARCHAR(500) NULL,
	CreatedAt DATETIME2(0) NOT NULL CONSTRAINT DF_AttendanceRecords_CreatedAt DEFAULT (SYSUTCDATETIME()),
	CONSTRAINT FK_Attendance_Employees FOREIGN KEY (EmployeeId) REFERENCES dbo.Employees(EmployeeId),
	CONSTRAINT FK_Attendance_Shifts FOREIGN KEY (ShiftId) REFERENCES dbo.Shifts(ShiftId),
	CONSTRAINT FK_Attendance_Statuses FOREIGN KEY (AttendanceStatusId) REFERENCES dbo.AttendanceStatuses(AttendanceStatusId),
	CONSTRAINT UQ_Attendance_Employee_Date UNIQUE (EmployeeId, AttendanceDate),
	CONSTRAINT CK_Attendance_Minutes CHECK ((WorkedMinutes IS NULL OR WorkedMinutes >= 0) AND OvertimeMinutes >= 0),
	CONSTRAINT CK_Attendance_CheckTimes CHECK (CheckOutAt IS NULL OR CheckInAt IS NULL OR CheckOutAt >= CheckInAt)
);

CREATE TABLE dbo.AttendancePunches (
	AttendancePunchId BIGINT IDENTITY(1,1) CONSTRAINT PK_AttendancePunches PRIMARY KEY,
	EmployeeId INT NOT NULL,
	PunchedAt DATETIME2(0) NOT NULL,
	PunchType NVARCHAR(10) NOT NULL,
	Source NVARCHAR(50) NULL,
	ExternalReference NVARCHAR(100) NULL,
	CONSTRAINT FK_AttendancePunches_Employees FOREIGN KEY (EmployeeId) REFERENCES dbo.Employees(EmployeeId),
	CONSTRAINT CK_AttendancePunches_Type CHECK (PunchType IN ('IN', 'OUT'))
);
CREATE INDEX IX_AttendancePunches_Employee_Time ON dbo.AttendancePunches(EmployeeId, PunchedAt);

-- Leave requests and a ledger so every grant, adjustment, and use is traceable.
CREATE TABLE dbo.LeaveRequests (
	LeaveRequestId BIGINT IDENTITY(1,1) CONSTRAINT PK_LeaveRequests PRIMARY KEY,
	EmployeeId INT NOT NULL,
	LeaveTypeId INT NOT NULL,
	StartDate DATE NOT NULL,
	EndDate DATE NOT NULL,
	RequestedDays DECIMAL(6,2) NOT NULL,
	Reason NVARCHAR(1000) NULL,
	RequestStatus NVARCHAR(20) NOT NULL CONSTRAINT DF_LeaveRequests_Status DEFAULT ('PENDING'),
	ApprovedByEmployeeId INT NULL,
	DecisionAt DATETIME2(0) NULL,
	DecisionNote NVARCHAR(1000) NULL,
	RequestedAt DATETIME2(0) NOT NULL CONSTRAINT DF_LeaveRequests_RequestedAt DEFAULT (SYSUTCDATETIME()),
	CONSTRAINT FK_LeaveRequests_Employees FOREIGN KEY (EmployeeId) REFERENCES dbo.Employees(EmployeeId),
	CONSTRAINT FK_LeaveRequests_LeaveTypes FOREIGN KEY (LeaveTypeId) REFERENCES dbo.LeaveTypes(LeaveTypeId),
	CONSTRAINT FK_LeaveRequests_Approver FOREIGN KEY (ApprovedByEmployeeId) REFERENCES dbo.Employees(EmployeeId),
	CONSTRAINT CK_LeaveRequests_Dates CHECK (EndDate >= StartDate),
	CONSTRAINT CK_LeaveRequests_Days CHECK (RequestedDays > 0),
	CONSTRAINT CK_LeaveRequests_Status CHECK (RequestStatus IN ('PENDING', 'APPROVED', 'REJECTED', 'CANCELLED'))
);
CREATE INDEX IX_LeaveRequests_Employee_Dates ON dbo.LeaveRequests(EmployeeId, StartDate, EndDate);

CREATE TABLE dbo.LeaveBalanceTransactions (
	LeaveBalanceTransactionId BIGINT IDENTITY(1,1) CONSTRAINT PK_LeaveBalanceTransactions PRIMARY KEY,
	EmployeeId INT NOT NULL,
	LeaveTypeId INT NOT NULL,
	EffectiveDate DATE NOT NULL,
	DaysChange DECIMAL(8,2) NOT NULL,
	TransactionType NVARCHAR(20) NOT NULL,
	LeaveRequestId BIGINT NULL,
	Notes NVARCHAR(500) NULL,
	CreatedAt DATETIME2(0) NOT NULL CONSTRAINT DF_LeaveBalanceTransactions_CreatedAt DEFAULT (SYSUTCDATETIME()),
	CONSTRAINT FK_LeaveBalanceTransactions_Employees FOREIGN KEY (EmployeeId) REFERENCES dbo.Employees(EmployeeId),
	CONSTRAINT FK_LeaveBalanceTransactions_LeaveTypes FOREIGN KEY (LeaveTypeId) REFERENCES dbo.LeaveTypes(LeaveTypeId),
	CONSTRAINT FK_LeaveBalanceTransactions_Requests FOREIGN KEY (LeaveRequestId) REFERENCES dbo.LeaveRequests(LeaveRequestId),
	CONSTRAINT CK_LeaveBalanceTransactions_Type CHECK (TransactionType IN ('GRANT', 'ADJUSTMENT', 'USAGE', 'REVERSAL'))
);
CREATE INDEX IX_LeaveBalanceTransactions_Employee_Type_Date ON dbo.LeaveBalanceTransactions(EmployeeId, LeaveTypeId, EffectiveDate) INCLUDE (DaysChange);
CREATE UNIQUE INDEX UX_LeaveBalanceTransactions_RequestUsage ON dbo.LeaveBalanceTransactions(LeaveRequestId) WHERE LeaveRequestId IS NOT NULL AND TransactionType = 'USAGE';

CREATE TABLE dbo.LeaveApprovalHistory (
	LeaveApprovalHistoryId BIGINT IDENTITY(1,1) CONSTRAINT PK_LeaveApprovalHistory PRIMARY KEY,
	LeaveRequestId BIGINT NOT NULL,
	ActionByEmployeeId INT NOT NULL,
	Action NVARCHAR(20) NOT NULL,
	ActionAt DATETIME2(0) NOT NULL CONSTRAINT DF_LeaveApprovalHistory_ActionAt DEFAULT (SYSUTCDATETIME()),
	Comments NVARCHAR(1000) NULL,
	CONSTRAINT FK_LeaveApprovalHistory_Requests FOREIGN KEY (LeaveRequestId) REFERENCES dbo.LeaveRequests(LeaveRequestId),
	CONSTRAINT FK_LeaveApprovalHistory_Employees FOREIGN KEY (ActionByEmployeeId) REFERENCES dbo.Employees(EmployeeId),
	CONSTRAINT CK_LeaveApprovalHistory_Action CHECK (Action IN ('SUBMITTED', 'APPROVED', 'REJECTED', 'CANCELLED'))
);

CREATE TABLE dbo.ApprovalWorkflows (
	ApprovalWorkflowId INT IDENTITY(1,1) CONSTRAINT PK_ApprovalWorkflows PRIMARY KEY,
	CompanyId INT NOT NULL,
	WorkflowCode NVARCHAR(30) NOT NULL,
	WorkflowName NVARCHAR(150) NOT NULL,
	EntityName NVARCHAR(128) NOT NULL,
	IsActive BIT NOT NULL CONSTRAINT DF_ApprovalWorkflows_Active DEFAULT (1),
	CONSTRAINT FK_ApprovalWorkflows_Companies FOREIGN KEY (CompanyId) REFERENCES dbo.Companies(CompanyId),
	CONSTRAINT UQ_ApprovalWorkflows_Company_Code UNIQUE (CompanyId, WorkflowCode)
);

CREATE TABLE dbo.ApprovalWorkflowSteps (
	ApprovalWorkflowStepId INT IDENTITY(1,1) CONSTRAINT PK_ApprovalWorkflowSteps PRIMARY KEY,
	ApprovalWorkflowId INT NOT NULL,
	StepNumber SMALLINT NOT NULL,
	ApproverRoleId INT NULL,
	ApproverEmployeeId INT NULL,
	CONSTRAINT FK_ApprovalWorkflowSteps_Workflows FOREIGN KEY (ApprovalWorkflowId) REFERENCES dbo.ApprovalWorkflows(ApprovalWorkflowId),
	CONSTRAINT FK_ApprovalWorkflowSteps_Roles FOREIGN KEY (ApproverRoleId) REFERENCES dbo.Roles(RoleId),
	CONSTRAINT FK_ApprovalWorkflowSteps_Employees FOREIGN KEY (ApproverEmployeeId) REFERENCES dbo.Employees(EmployeeId),
	CONSTRAINT UQ_ApprovalWorkflowSteps_Number UNIQUE (ApprovalWorkflowId, StepNumber),
	CONSTRAINT CK_ApprovalWorkflowSteps_Number CHECK (StepNumber > 0),
	CONSTRAINT CK_ApprovalWorkflowSteps_Approver CHECK (ApproverRoleId IS NOT NULL OR ApproverEmployeeId IS NOT NULL)
);

CREATE TABLE dbo.ApprovalInstances (
	ApprovalInstanceId BIGINT IDENTITY(1,1) CONSTRAINT PK_ApprovalInstances PRIMARY KEY,
	ApprovalWorkflowId INT NOT NULL,
	EntityName NVARCHAR(128) NOT NULL,
	EntityId NVARCHAR(100) NOT NULL,
	RequestedByUserId INT NOT NULL,
	CurrentStepNumber SMALLINT NOT NULL,
	InstanceStatus NVARCHAR(20) NOT NULL CONSTRAINT DF_ApprovalInstances_Status DEFAULT ('PENDING'),
	RequestedAt DATETIME2(0) NOT NULL CONSTRAINT DF_ApprovalInstances_RequestedAt DEFAULT (SYSUTCDATETIME()),
	CompletedAt DATETIME2(0) NULL,
	CONSTRAINT FK_ApprovalInstances_Workflows FOREIGN KEY (ApprovalWorkflowId) REFERENCES dbo.ApprovalWorkflows(ApprovalWorkflowId),
	CONSTRAINT FK_ApprovalInstances_Users FOREIGN KEY (RequestedByUserId) REFERENCES dbo.Users(UserId),
	CONSTRAINT CK_ApprovalInstances_Status CHECK (InstanceStatus IN ('PENDING', 'APPROVED', 'REJECTED', 'CANCELLED')),
	CONSTRAINT CK_ApprovalInstances_Step CHECK (CurrentStepNumber > 0)
);
CREATE INDEX IX_ApprovalInstances_Entity ON dbo.ApprovalInstances(EntityName, EntityId, RequestedAt DESC);

CREATE TABLE dbo.ApprovalActions (
	ApprovalActionId BIGINT IDENTITY(1,1) CONSTRAINT PK_ApprovalActions PRIMARY KEY,
	ApprovalInstanceId BIGINT NOT NULL,
	StepNumber SMALLINT NOT NULL,
	ActionByUserId INT NOT NULL,
	Action NVARCHAR(20) NOT NULL,
	ActionAt DATETIME2(0) NOT NULL CONSTRAINT DF_ApprovalActions_ActionAt DEFAULT (SYSUTCDATETIME()),
	Comments NVARCHAR(1000) NULL,
	CONSTRAINT FK_ApprovalActions_Instances FOREIGN KEY (ApprovalInstanceId) REFERENCES dbo.ApprovalInstances(ApprovalInstanceId),
	CONSTRAINT FK_ApprovalActions_Users FOREIGN KEY (ActionByUserId) REFERENCES dbo.Users(UserId),
	CONSTRAINT CK_ApprovalActions_Action CHECK (Action IN ('SUBMITTED', 'APPROVED', 'REJECTED', 'CANCELLED'))
);

-- Payroll configuration and immutable payroll results
CREATE TABLE dbo.PayFrequencies (
	PayFrequencyId INT IDENTITY(1,1) CONSTRAINT PK_PayFrequencies PRIMARY KEY,
	FrequencyCode NVARCHAR(20) NOT NULL CONSTRAINT UQ_PayFrequencies_Code UNIQUE,
	FrequencyName NVARCHAR(100) NOT NULL,
	IsActive BIT NOT NULL CONSTRAINT DF_PayFrequencies_Active DEFAULT (1)
);

CREATE TABLE dbo.PayComponents (
	PayComponentId INT IDENTITY(1,1) CONSTRAINT PK_PayComponents PRIMARY KEY,
	CompanyId INT NOT NULL,
	ComponentCode NVARCHAR(30) NOT NULL,
	ComponentName NVARCHAR(100) NOT NULL,
	ComponentType NVARCHAR(30) NOT NULL,
	IsTaxable BIT NOT NULL CONSTRAINT DF_PayComponents_Taxable DEFAULT (0),
	IsActive BIT NOT NULL CONSTRAINT DF_PayComponents_Active DEFAULT (1),
	CONSTRAINT FK_PayComponents_Companies FOREIGN KEY (CompanyId) REFERENCES dbo.Companies(CompanyId),
	CONSTRAINT UQ_PayComponents_Company_Code UNIQUE (CompanyId, ComponentCode),
	CONSTRAINT CK_PayComponents_Type CHECK (ComponentType IN ('EARNING', 'DEDUCTION', 'EMPLOYER_CONTRIBUTION'))
);

CREATE TABLE dbo.EmployeePayComponents (
	EmployeePayComponentId BIGINT IDENTITY(1,1) CONSTRAINT PK_EmployeePayComponents PRIMARY KEY,
	EmployeeId INT NOT NULL,
	PayComponentId INT NOT NULL,
	Amount DECIMAL(19,4) NOT NULL,
	CurrencyId INT NOT NULL,
	EffectiveFrom DATE NOT NULL,
	EffectiveTo DATE NULL,
	CONSTRAINT FK_EmployeePayComponents_Employees FOREIGN KEY (EmployeeId) REFERENCES dbo.Employees(EmployeeId),
	CONSTRAINT FK_EmployeePayComponents_Components FOREIGN KEY (PayComponentId) REFERENCES dbo.PayComponents(PayComponentId),
	CONSTRAINT FK_EmployeePayComponents_Currencies FOREIGN KEY (CurrencyId) REFERENCES dbo.Currencies(CurrencyId),
	CONSTRAINT CK_EmployeePayComponents_Amount CHECK (Amount >= 0),
	CONSTRAINT CK_EmployeePayComponents_Dates CHECK (EffectiveTo IS NULL OR EffectiveTo >= EffectiveFrom)
);

CREATE TABLE dbo.PayrollRuns (
	PayrollRunId BIGINT IDENTITY(1,1) CONSTRAINT PK_PayrollRuns PRIMARY KEY,
	CompanyId INT NOT NULL,
	PayFrequencyId INT NOT NULL,
	PeriodStart DATE NOT NULL,
	PeriodEnd DATE NOT NULL,
	PaymentDate DATE NULL,
	RunStatus NVARCHAR(20) NOT NULL CONSTRAINT DF_PayrollRuns_Status DEFAULT ('DRAFT'),
	CreatedAt DATETIME2(0) NOT NULL CONSTRAINT DF_PayrollRuns_CreatedAt DEFAULT (SYSUTCDATETIME()),
	CONSTRAINT FK_PayrollRuns_Companies FOREIGN KEY (CompanyId) REFERENCES dbo.Companies(CompanyId),
	CONSTRAINT FK_PayrollRuns_Frequencies FOREIGN KEY (PayFrequencyId) REFERENCES dbo.PayFrequencies(PayFrequencyId),
	CONSTRAINT UQ_PayrollRuns_Period UNIQUE (CompanyId, PayFrequencyId, PeriodStart, PeriodEnd),
	CONSTRAINT CK_PayrollRuns_Period CHECK (PeriodEnd >= PeriodStart),
	CONSTRAINT CK_PayrollRuns_Status CHECK (RunStatus IN ('DRAFT', 'PROCESSING', 'APPROVED', 'PAID', 'CANCELLED'))
);

CREATE TABLE dbo.PayrollEntries (
	PayrollEntryId BIGINT IDENTITY(1,1) CONSTRAINT PK_PayrollEntries PRIMARY KEY,
	PayrollRunId BIGINT NOT NULL,
	EmployeeId INT NOT NULL,
	CurrencyId INT NOT NULL,
	GrossPay DECIMAL(19,4) NOT NULL CONSTRAINT DF_PayrollEntries_Gross DEFAULT (0),
	TotalDeductions DECIMAL(19,4) NOT NULL CONSTRAINT DF_PayrollEntries_Deductions DEFAULT (0),
	NetPay DECIMAL(19,4) NOT NULL CONSTRAINT DF_PayrollEntries_Net DEFAULT (0),
	CONSTRAINT FK_PayrollEntries_Runs FOREIGN KEY (PayrollRunId) REFERENCES dbo.PayrollRuns(PayrollRunId),
	CONSTRAINT FK_PayrollEntries_Employees FOREIGN KEY (EmployeeId) REFERENCES dbo.Employees(EmployeeId),
	CONSTRAINT FK_PayrollEntries_Currencies FOREIGN KEY (CurrencyId) REFERENCES dbo.Currencies(CurrencyId),
	CONSTRAINT UQ_PayrollEntries_Run_Employee UNIQUE (PayrollRunId, EmployeeId),
	CONSTRAINT CK_PayrollEntries_Amounts CHECK (GrossPay >= 0 AND TotalDeductions >= 0)
);

CREATE TABLE dbo.PayrollEntryDetails (
	PayrollEntryDetailId BIGINT IDENTITY(1,1) CONSTRAINT PK_PayrollEntryDetails PRIMARY KEY,
	PayrollEntryId BIGINT NOT NULL,
	PayComponentId INT NOT NULL,
	ComponentNameSnapshot NVARCHAR(100) NOT NULL,
	Amount DECIMAL(19,4) NOT NULL,
	Notes NVARCHAR(300) NULL,
	CONSTRAINT FK_PayrollDetails_Entries FOREIGN KEY (PayrollEntryId) REFERENCES dbo.PayrollEntries(PayrollEntryId),
	CONSTRAINT FK_PayrollDetails_Components FOREIGN KEY (PayComponentId) REFERENCES dbo.PayComponents(PayComponentId)
);

CREATE TABLE dbo.PayrollAdjustments (
	PayrollAdjustmentId BIGINT IDENTITY(1,1) CONSTRAINT PK_PayrollAdjustments PRIMARY KEY,
	EmployeeId INT NOT NULL,
	PayComponentId INT NOT NULL,
	CurrencyId INT NOT NULL,
	Amount DECIMAL(19,4) NOT NULL,
	EffectiveDate DATE NOT NULL,
	Description NVARCHAR(500) NOT NULL,
	AdjustmentStatus NVARCHAR(20) NOT NULL CONSTRAINT DF_PayrollAdjustments_Status DEFAULT ('PENDING'),
	CreatedByUserId INT NOT NULL,
	ApprovedByUserId INT NULL,
	PayrollEntryId BIGINT NULL,
	CreatedAt DATETIME2(0) NOT NULL CONSTRAINT DF_PayrollAdjustments_CreatedAt DEFAULT (SYSUTCDATETIME()),
	CONSTRAINT FK_PayrollAdjustments_Employees FOREIGN KEY (EmployeeId) REFERENCES dbo.Employees(EmployeeId),
	CONSTRAINT FK_PayrollAdjustments_Components FOREIGN KEY (PayComponentId) REFERENCES dbo.PayComponents(PayComponentId),
	CONSTRAINT FK_PayrollAdjustments_Currencies FOREIGN KEY (CurrencyId) REFERENCES dbo.Currencies(CurrencyId),
	CONSTRAINT FK_PayrollAdjustments_Creators FOREIGN KEY (CreatedByUserId) REFERENCES dbo.Users(UserId),
	CONSTRAINT FK_PayrollAdjustments_Approvers FOREIGN KEY (ApprovedByUserId) REFERENCES dbo.Users(UserId),
	CONSTRAINT FK_PayrollAdjustments_Entries FOREIGN KEY (PayrollEntryId) REFERENCES dbo.PayrollEntries(PayrollEntryId),
	CONSTRAINT CK_PayrollAdjustments_Amount CHECK (Amount <> 0),
	CONSTRAINT CK_PayrollAdjustments_Status CHECK (AdjustmentStatus IN ('PENDING', 'APPROVED', 'REJECTED', 'APPLIED'))
);

CREATE TABLE dbo.EmployeeTaxWithholdings (
	EmployeeTaxWithholdingId BIGINT IDENTITY(1,1) CONSTRAINT PK_EmployeeTaxWithholdings PRIMARY KEY,
	EmployeeId INT NOT NULL,
	CountryId INT NOT NULL,
	TaxYear SMALLINT NOT NULL,
	TaxCode NVARCHAR(50) NULL,
	TaxIdentifierEncrypted VARBINARY(MAX) NULL,
	DeclarationEncrypted VARBINARY(MAX) NULL,
	EffectiveFrom DATE NOT NULL,
	EffectiveTo DATE NULL,
	IsActive BIT NOT NULL CONSTRAINT DF_EmployeeTaxWithholdings_Active DEFAULT (1),
	CONSTRAINT FK_EmployeeTaxWithholdings_Employees FOREIGN KEY (EmployeeId) REFERENCES dbo.Employees(EmployeeId),
	CONSTRAINT FK_EmployeeTaxWithholdings_Countries FOREIGN KEY (CountryId) REFERENCES dbo.Countries(CountryId),
	CONSTRAINT CK_EmployeeTaxWithholdings_Dates CHECK (EffectiveTo IS NULL OR EffectiveTo >= EffectiveFrom)
);

CREATE TABLE dbo.StatutoryContributionTypes (
	StatutoryContributionTypeId INT IDENTITY(1,1) CONSTRAINT PK_StatutoryContributionTypes PRIMARY KEY,
	CompanyId INT NOT NULL,
	CountryId INT NOT NULL,
	ContributionCode NVARCHAR(30) NOT NULL,
	ContributionName NVARCHAR(150) NOT NULL,
	EmployeeRatePercent DECIMAL(9,6) NOT NULL CONSTRAINT DF_StatutoryContributions_EmployeeRate DEFAULT (0),
	EmployerRatePercent DECIMAL(9,6) NOT NULL CONSTRAINT DF_StatutoryContributions_EmployerRate DEFAULT (0),
	EffectiveFrom DATE NOT NULL,
	EffectiveTo DATE NULL,
	IsActive BIT NOT NULL CONSTRAINT DF_StatutoryContributions_Active DEFAULT (1),
	CONSTRAINT FK_StatutoryContributionTypes_Companies FOREIGN KEY (CompanyId) REFERENCES dbo.Companies(CompanyId),
	CONSTRAINT FK_StatutoryContributionTypes_Countries FOREIGN KEY (CountryId) REFERENCES dbo.Countries(CountryId),
	CONSTRAINT UQ_StatutoryContributionTypes_Code UNIQUE (CompanyId, CountryId, ContributionCode, EffectiveFrom),
	CONSTRAINT CK_StatutoryContributionTypes_Rates CHECK (EmployeeRatePercent BETWEEN 0 AND 100 AND EmployerRatePercent BETWEEN 0 AND 100),
	CONSTRAINT CK_StatutoryContributionTypes_Dates CHECK (EffectiveTo IS NULL OR EffectiveTo >= EffectiveFrom)
);

-- Recruitment
CREATE TABLE dbo.JobRequisitions (
	JobRequisitionId INT IDENTITY(1,1) CONSTRAINT PK_JobRequisitions PRIMARY KEY,
	CompanyId INT NOT NULL,
	DepartmentId INT NULL,
	DesignationId INT NULL,
	RequestedByEmployeeId INT NULL,
	JobTitle NVARCHAR(150) NOT NULL,
	Headcount SMALLINT NOT NULL,
	EmploymentTypeId INT NULL,
	RequisitionStatus NVARCHAR(20) NOT NULL CONSTRAINT DF_JobRequisitions_Status DEFAULT ('DRAFT'),
	OpenedAt DATE NULL,
	ClosedAt DATE NULL,
	CONSTRAINT FK_JobRequisitions_Companies FOREIGN KEY (CompanyId) REFERENCES dbo.Companies(CompanyId),
	CONSTRAINT FK_JobRequisitions_Departments FOREIGN KEY (DepartmentId) REFERENCES dbo.Departments(DepartmentId),
	CONSTRAINT FK_JobRequisitions_Designations FOREIGN KEY (DesignationId) REFERENCES dbo.Designations(DesignationId),
	CONSTRAINT FK_JobRequisitions_Requester FOREIGN KEY (RequestedByEmployeeId) REFERENCES dbo.Employees(EmployeeId),
	CONSTRAINT FK_JobRequisitions_EmploymentTypes FOREIGN KEY (EmploymentTypeId) REFERENCES dbo.EmploymentTypes(EmploymentTypeId),
	CONSTRAINT CK_JobRequisitions_Headcount CHECK (Headcount > 0),
	CONSTRAINT CK_JobRequisitions_Status CHECK (RequisitionStatus IN ('DRAFT', 'OPEN', 'ON_HOLD', 'CLOSED', 'CANCELLED'))
);

CREATE TABLE dbo.Candidates (
	CandidateId INT IDENTITY(1,1) CONSTRAINT PK_Candidates PRIMARY KEY,
	FirstName NVARCHAR(100) NOT NULL,
	LastName NVARCHAR(100) NOT NULL,
	Email NVARCHAR(254) NOT NULL,
	Phone NVARCHAR(30) NULL,
	ResumeFileReference NVARCHAR(500) NULL,
	CreatedAt DATETIME2(0) NOT NULL CONSTRAINT DF_Candidates_CreatedAt DEFAULT (SYSUTCDATETIME())
);
CREATE INDEX IX_Candidates_Email ON dbo.Candidates(Email);

CREATE TABLE dbo.Applications (
	ApplicationId BIGINT IDENTITY(1,1) CONSTRAINT PK_Applications PRIMARY KEY,
	JobRequisitionId INT NOT NULL,
	CandidateId INT NOT NULL,
	ApplicationStatus NVARCHAR(20) NOT NULL CONSTRAINT DF_Applications_Status DEFAULT ('RECEIVED'),
	AppliedAt DATETIME2(0) NOT NULL CONSTRAINT DF_Applications_AppliedAt DEFAULT (SYSUTCDATETIME()),
	CONSTRAINT FK_Applications_Requisitions FOREIGN KEY (JobRequisitionId) REFERENCES dbo.JobRequisitions(JobRequisitionId),
	CONSTRAINT FK_Applications_Candidates FOREIGN KEY (CandidateId) REFERENCES dbo.Candidates(CandidateId),
	CONSTRAINT UQ_Applications_Requisition_Candidate UNIQUE (JobRequisitionId, CandidateId),
	CONSTRAINT CK_Applications_Status CHECK (ApplicationStatus IN ('RECEIVED', 'SCREENING', 'INTERVIEW', 'OFFER', 'HIRED', 'REJECTED', 'WITHDRAWN'))
);

CREATE TABLE dbo.Interviews (
	InterviewId BIGINT IDENTITY(1,1) CONSTRAINT PK_Interviews PRIMARY KEY,
	ApplicationId BIGINT NOT NULL,
	InterviewerEmployeeId INT NULL,
	ScheduledAt DATETIME2(0) NOT NULL,
	InterviewType NVARCHAR(50) NULL,
	InterviewStatus NVARCHAR(20) NOT NULL CONSTRAINT DF_Interviews_Status DEFAULT ('SCHEDULED'),
	Feedback NVARCHAR(2000) NULL,
	CONSTRAINT FK_Interviews_Applications FOREIGN KEY (ApplicationId) REFERENCES dbo.Applications(ApplicationId),
	CONSTRAINT FK_Interviews_Interviewers FOREIGN KEY (InterviewerEmployeeId) REFERENCES dbo.Employees(EmployeeId),
	CONSTRAINT CK_Interviews_Status CHECK (InterviewStatus IN ('SCHEDULED', 'COMPLETED', 'CANCELLED', 'NO_SHOW'))
);

CREATE TABLE dbo.Offers (
	OfferId BIGINT IDENTITY(1,1) CONSTRAINT PK_Offers PRIMARY KEY,
	ApplicationId BIGINT NOT NULL,
	OfferedAt DATE NOT NULL,
	ExpiresAt DATE NULL,
	SalaryAmount DECIMAL(19,4) NULL,
	CurrencyId INT NULL,
	OfferStatus NVARCHAR(20) NOT NULL CONSTRAINT DF_Offers_Status DEFAULT ('DRAFT'),
	CONSTRAINT FK_Offers_Applications FOREIGN KEY (ApplicationId) REFERENCES dbo.Applications(ApplicationId),
	CONSTRAINT FK_Offers_Currencies FOREIGN KEY (CurrencyId) REFERENCES dbo.Currencies(CurrencyId),
	CONSTRAINT CK_Offers_Status CHECK (OfferStatus IN ('DRAFT', 'SENT', 'ACCEPTED', 'DECLINED', 'EXPIRED')),
	CONSTRAINT CK_Offers_Dates CHECK (ExpiresAt IS NULL OR ExpiresAt >= OfferedAt)
);

-- Performance and learning
CREATE TABLE dbo.ReviewCycles (
	ReviewCycleId INT IDENTITY(1,1) CONSTRAINT PK_ReviewCycles PRIMARY KEY,
	CompanyId INT NOT NULL,
	CycleName NVARCHAR(150) NOT NULL,
	StartDate DATE NOT NULL,
	EndDate DATE NOT NULL,
	CycleStatus NVARCHAR(20) NOT NULL CONSTRAINT DF_ReviewCycles_Status DEFAULT ('PLANNED'),
	CONSTRAINT FK_ReviewCycles_Companies FOREIGN KEY (CompanyId) REFERENCES dbo.Companies(CompanyId),
	CONSTRAINT CK_ReviewCycles_Dates CHECK (EndDate >= StartDate),
	CONSTRAINT CK_ReviewCycles_Status CHECK (CycleStatus IN ('PLANNED', 'ACTIVE', 'COMPLETED', 'CANCELLED'))
);

CREATE TABLE dbo.PerformanceReviews (
	PerformanceReviewId BIGINT IDENTITY(1,1) CONSTRAINT PK_PerformanceReviews PRIMARY KEY,
	ReviewCycleId INT NOT NULL,
	EmployeeId INT NOT NULL,
	ReviewerEmployeeId INT NULL,
	Rating DECIMAL(4,2) NULL,
	ReviewStatus NVARCHAR(20) NOT NULL CONSTRAINT DF_PerformanceReviews_Status DEFAULT ('DRAFT'),
	Summary NVARCHAR(2000) NULL,
	SubmittedAt DATETIME2(0) NULL,
	CONSTRAINT FK_PerformanceReviews_Cycles FOREIGN KEY (ReviewCycleId) REFERENCES dbo.ReviewCycles(ReviewCycleId),
	CONSTRAINT FK_PerformanceReviews_Employees FOREIGN KEY (EmployeeId) REFERENCES dbo.Employees(EmployeeId),
	CONSTRAINT FK_PerformanceReviews_Reviewers FOREIGN KEY (ReviewerEmployeeId) REFERENCES dbo.Employees(EmployeeId),
	CONSTRAINT UQ_PerformanceReviews_Cycle_Employee UNIQUE (ReviewCycleId, EmployeeId),
	CONSTRAINT CK_PerformanceReviews_Rating CHECK (Rating IS NULL OR Rating BETWEEN 0 AND 5),
	CONSTRAINT CK_PerformanceReviews_Status CHECK (ReviewStatus IN ('DRAFT', 'SUBMITTED', 'ACKNOWLEDGED', 'CLOSED'))
);

CREATE TABLE dbo.EmployeeGoals (
	EmployeeGoalId BIGINT IDENTITY(1,1) CONSTRAINT PK_EmployeeGoals PRIMARY KEY,
	EmployeeId INT NOT NULL,
	ReviewCycleId INT NULL,
	GoalTitle NVARCHAR(200) NOT NULL,
	Description NVARCHAR(1000) NULL,
	DueDate DATE NULL,
	ProgressPercent TINYINT NOT NULL CONSTRAINT DF_EmployeeGoals_Progress DEFAULT (0),
	GoalStatus NVARCHAR(20) NOT NULL CONSTRAINT DF_EmployeeGoals_Status DEFAULT ('ACTIVE'),
	CONSTRAINT FK_EmployeeGoals_Employees FOREIGN KEY (EmployeeId) REFERENCES dbo.Employees(EmployeeId),
	CONSTRAINT FK_EmployeeGoals_Cycles FOREIGN KEY (ReviewCycleId) REFERENCES dbo.ReviewCycles(ReviewCycleId),
	CONSTRAINT CK_EmployeeGoals_Progress CHECK (ProgressPercent BETWEEN 0 AND 100),
	CONSTRAINT CK_EmployeeGoals_Status CHECK (GoalStatus IN ('ACTIVE', 'COMPLETED', 'CANCELLED'))
);

CREATE TABLE dbo.Courses (
	CourseId INT IDENTITY(1,1) CONSTRAINT PK_Courses PRIMARY KEY,
	CompanyId INT NOT NULL,
	CourseCode NVARCHAR(30) NOT NULL,
	CourseName NVARCHAR(200) NOT NULL,
	Description NVARCHAR(1000) NULL,
	IsActive BIT NOT NULL CONSTRAINT DF_Courses_Active DEFAULT (1),
	CONSTRAINT FK_Courses_Companies FOREIGN KEY (CompanyId) REFERENCES dbo.Companies(CompanyId),
	CONSTRAINT UQ_Courses_Company_Code UNIQUE (CompanyId, CourseCode)
);

CREATE TABLE dbo.EmployeeTraining (
	EmployeeTrainingId BIGINT IDENTITY(1,1) CONSTRAINT PK_EmployeeTraining PRIMARY KEY,
	EmployeeId INT NOT NULL,
	CourseId INT NOT NULL,
	AssignedAt DATE NOT NULL CONSTRAINT DF_EmployeeTraining_AssignedAt DEFAULT (CONVERT(date, SYSUTCDATETIME())),
	CompletedAt DATE NULL,
	TrainingStatus NVARCHAR(20) NOT NULL CONSTRAINT DF_EmployeeTraining_Status DEFAULT ('ASSIGNED'),
	Result NVARCHAR(100) NULL,
	CONSTRAINT FK_EmployeeTraining_Employees FOREIGN KEY (EmployeeId) REFERENCES dbo.Employees(EmployeeId),
	CONSTRAINT FK_EmployeeTraining_Courses FOREIGN KEY (CourseId) REFERENCES dbo.Courses(CourseId),
	CONSTRAINT CK_EmployeeTraining_Status CHECK (TrainingStatus IN ('ASSIGNED', 'IN_PROGRESS', 'COMPLETED', 'CANCELLED')),
	CONSTRAINT CK_EmployeeTraining_Dates CHECK (CompletedAt IS NULL OR CompletedAt >= AssignedAt)
);

-- Benefits, assets, onboarding, and offboarding
CREATE TABLE dbo.BenefitPlans (
	BenefitPlanId INT IDENTITY(1,1) CONSTRAINT PK_BenefitPlans PRIMARY KEY,
	CompanyId INT NOT NULL,
	PlanName NVARCHAR(150) NOT NULL,
	ProviderName NVARCHAR(150) NULL,
	IsActive BIT NOT NULL CONSTRAINT DF_BenefitPlans_Active DEFAULT (1),
	CONSTRAINT FK_BenefitPlans_Companies FOREIGN KEY (CompanyId) REFERENCES dbo.Companies(CompanyId)
);

CREATE TABLE dbo.EmployeeBenefitEnrollments (
	EmployeeBenefitEnrollmentId BIGINT IDENTITY(1,1) CONSTRAINT PK_EmployeeBenefitEnrollments PRIMARY KEY,
	EmployeeId INT NOT NULL,
	BenefitPlanId INT NOT NULL,
	EffectiveFrom DATE NOT NULL,
	EffectiveTo DATE NULL,
	EnrollmentStatus NVARCHAR(20) NOT NULL CONSTRAINT DF_BenefitEnrollments_Status DEFAULT ('ACTIVE'),
	CONSTRAINT FK_BenefitEnrollments_Employees FOREIGN KEY (EmployeeId) REFERENCES dbo.Employees(EmployeeId),
	CONSTRAINT FK_BenefitEnrollments_Plans FOREIGN KEY (BenefitPlanId) REFERENCES dbo.BenefitPlans(BenefitPlanId),
	CONSTRAINT CK_BenefitEnrollments_Dates CHECK (EffectiveTo IS NULL OR EffectiveTo >= EffectiveFrom),
	CONSTRAINT CK_BenefitEnrollments_Status CHECK (EnrollmentStatus IN ('ACTIVE', 'ENDED', 'CANCELLED'))
);

CREATE TABLE dbo.Assets (
	AssetId INT IDENTITY(1,1) CONSTRAINT PK_Assets PRIMARY KEY,
	CompanyId INT NOT NULL,
	AssetTag NVARCHAR(50) NOT NULL,
	AssetType NVARCHAR(100) NOT NULL,
	Description NVARCHAR(300) NULL,
	SerialNumber NVARCHAR(100) NULL,
	AssetStatus NVARCHAR(20) NOT NULL CONSTRAINT DF_Assets_Status DEFAULT ('AVAILABLE'),
	CONSTRAINT FK_Assets_Companies FOREIGN KEY (CompanyId) REFERENCES dbo.Companies(CompanyId),
	CONSTRAINT UQ_Assets_Company_Tag UNIQUE (CompanyId, AssetTag),
	CONSTRAINT CK_Assets_Status CHECK (AssetStatus IN ('AVAILABLE', 'ASSIGNED', 'REPAIR', 'RETIRED'))
);

CREATE TABLE dbo.AssetAssignments (
	AssetAssignmentId BIGINT IDENTITY(1,1) CONSTRAINT PK_AssetAssignments PRIMARY KEY,
	AssetId INT NOT NULL,
	EmployeeId INT NOT NULL,
	AssignedAt DATE NOT NULL,
	ReturnedAt DATE NULL,
	Notes NVARCHAR(500) NULL,
	CONSTRAINT FK_AssetAssignments_Assets FOREIGN KEY (AssetId) REFERENCES dbo.Assets(AssetId),
	CONSTRAINT FK_AssetAssignments_Employees FOREIGN KEY (EmployeeId) REFERENCES dbo.Employees(EmployeeId),
	CONSTRAINT CK_AssetAssignments_Dates CHECK (ReturnedAt IS NULL OR ReturnedAt >= AssignedAt)
);
CREATE UNIQUE INDEX UX_AssetAssignments_Current ON dbo.AssetAssignments(AssetId) WHERE ReturnedAt IS NULL;

CREATE TABLE dbo.OnboardingTasks (
	OnboardingTaskId BIGINT IDENTITY(1,1) CONSTRAINT PK_OnboardingTasks PRIMARY KEY,
	EmployeeId INT NOT NULL,
	TaskName NVARCHAR(200) NOT NULL,
	AssignedToEmployeeId INT NULL,
	DueDate DATE NULL,
	CompletedAt DATETIME2(0) NULL,
	TaskStatus NVARCHAR(20) NOT NULL CONSTRAINT DF_OnboardingTasks_Status DEFAULT ('PENDING'),
	CONSTRAINT FK_OnboardingTasks_Employees FOREIGN KEY (EmployeeId) REFERENCES dbo.Employees(EmployeeId),
	CONSTRAINT FK_OnboardingTasks_Assignees FOREIGN KEY (AssignedToEmployeeId) REFERENCES dbo.Employees(EmployeeId),
	CONSTRAINT CK_OnboardingTasks_Status CHECK (TaskStatus IN ('PENDING', 'IN_PROGRESS', 'COMPLETED', 'CANCELLED'))
);

CREATE TABLE dbo.OffboardingTasks (
	OffboardingTaskId BIGINT IDENTITY(1,1) CONSTRAINT PK_OffboardingTasks PRIMARY KEY,
	EmployeeId INT NOT NULL,
	TaskName NVARCHAR(200) NOT NULL,
	AssignedToEmployeeId INT NULL,
	DueDate DATE NULL,
	CompletedAt DATETIME2(0) NULL,
	TaskStatus NVARCHAR(20) NOT NULL CONSTRAINT DF_OffboardingTasks_Status DEFAULT ('PENDING'),
	CONSTRAINT FK_OffboardingTasks_Employees FOREIGN KEY (EmployeeId) REFERENCES dbo.Employees(EmployeeId),
	CONSTRAINT FK_OffboardingTasks_Assignees FOREIGN KEY (AssignedToEmployeeId) REFERENCES dbo.Employees(EmployeeId),
	CONSTRAINT CK_OffboardingTasks_Status CHECK (TaskStatus IN ('PENDING', 'IN_PROGRESS', 'COMPLETED', 'CANCELLED'))
);

CREATE TABLE dbo.NotificationTemplates (
	NotificationTemplateId INT IDENTITY(1,1) CONSTRAINT PK_NotificationTemplates PRIMARY KEY,
	TemplateCode NVARCHAR(50) NOT NULL CONSTRAINT UQ_NotificationTemplates_Code UNIQUE,
	Channel NVARCHAR(20) NOT NULL,
	SubjectTemplate NVARCHAR(200) NOT NULL,
	BodyTemplate NVARCHAR(MAX) NOT NULL,
	IsActive BIT NOT NULL CONSTRAINT DF_NotificationTemplates_Active DEFAULT (1),
	CONSTRAINT CK_NotificationTemplates_Channel CHECK (Channel IN ('EMAIL', 'SMS', 'IN_APP'))
);

CREATE TABLE dbo.Notifications (
	NotificationId BIGINT IDENTITY(1,1) CONSTRAINT PK_Notifications PRIMARY KEY,
	UserId INT NULL,
	EmployeeId INT NULL,
	NotificationTemplateId INT NULL,
	Channel NVARCHAR(20) NOT NULL,
	Subject NVARCHAR(200) NOT NULL,
	Body NVARCHAR(MAX) NOT NULL,
	PayloadJson NVARCHAR(MAX) NULL,
	DeliveryStatus NVARCHAR(20) NOT NULL CONSTRAINT DF_Notifications_Status DEFAULT ('QUEUED'),
	CreatedAt DATETIME2(0) NOT NULL CONSTRAINT DF_Notifications_CreatedAt DEFAULT (SYSUTCDATETIME()),
	SentAt DATETIME2(0) NULL,
	CONSTRAINT FK_Notifications_Users FOREIGN KEY (UserId) REFERENCES dbo.Users(UserId),
	CONSTRAINT FK_Notifications_Employees FOREIGN KEY (EmployeeId) REFERENCES dbo.Employees(EmployeeId),
	CONSTRAINT FK_Notifications_Templates FOREIGN KEY (NotificationTemplateId) REFERENCES dbo.NotificationTemplates(NotificationTemplateId),
	CONSTRAINT CK_Notifications_Recipient CHECK (UserId IS NOT NULL OR EmployeeId IS NOT NULL),
	CONSTRAINT CK_Notifications_Channel CHECK (Channel IN ('EMAIL', 'SMS', 'IN_APP')),
	CONSTRAINT CK_Notifications_Status CHECK (DeliveryStatus IN ('QUEUED', 'SENT', 'FAILED', 'READ', 'CANCELLED')),
	CONSTRAINT CK_Notifications_Json CHECK (PayloadJson IS NULL OR ISJSON(PayloadJson) = 1)
);
CREATE INDEX IX_Notifications_Queue ON dbo.Notifications(DeliveryStatus, CreatedAt);

-- Generic audit trail. Avoid recording secrets, passwords, bank numbers, or document contents here.
CREATE TABLE dbo.AuditLogs (
	AuditLogId BIGINT IDENTITY(1,1) CONSTRAINT PK_AuditLogs PRIMARY KEY,
	UserId INT NULL,
	CompanyId INT NULL,
	EntityName NVARCHAR(128) NOT NULL,
	EntityId NVARCHAR(100) NOT NULL,
	Action NVARCHAR(20) NOT NULL,
	ChangedAt DATETIME2(0) NOT NULL CONSTRAINT DF_AuditLogs_ChangedAt DEFAULT (SYSUTCDATETIME()),
	DetailsJson NVARCHAR(MAX) NULL,
	CONSTRAINT FK_AuditLogs_Users FOREIGN KEY (UserId) REFERENCES dbo.Users(UserId),
	CONSTRAINT FK_AuditLogs_Companies FOREIGN KEY (CompanyId) REFERENCES dbo.Companies(CompanyId),
	CONSTRAINT CK_AuditLogs_Action CHECK (Action IN ('INSERT', 'UPDATE', 'DELETE', 'LOGIN', 'OTHER')),
	CONSTRAINT CK_AuditLogs_Json CHECK (DetailsJson IS NULL OR ISJSON(DetailsJson) = 1)
);
CREATE INDEX IX_AuditLogs_Entity_Time ON dbo.AuditLogs(EntityName, EntityId, ChangedAt DESC);
GO
