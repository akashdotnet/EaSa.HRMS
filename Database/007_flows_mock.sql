SET XACT_ABORT ON;

BEGIN TRY
    BEGIN TRANSACTION;

    DECLARE @CompanyId BIGINT, @DepartmentId BIGINT, @JobLevelId BIGINT;
    DECLARE @DesignationId BIGINT, @LocationId BIGINT, @EmploymentTypeId BIGINT;
    DECLARE @SkillId BIGINT, @SourceId BIGINT, @RecruiterId BIGINT, @ManagerId BIGINT;
    DECLARE @RecruiterRoleId BIGINT, @ManagerRoleId BIGINT, @RequisitionId BIGINT;
    DECLARE @JobId BIGINT, @CandidateId BIGINT, @ApplicationId BIGINT;
    DECLARE @RoundId BIGINT, @InterviewId BIGINT, @AssessmentId BIGINT;
    DECLARE @CandidateAssessmentId BIGINT, @OfferId BIGINT, @OnboardingId BIGINT;
    DECLARE @PasswordHash NVARCHAR(512) =
        N'AQAAAAIAAYagAAAAEAARIjNEVWZ3iJmqu8zd7v9asR8DfPFP4IeRk2GglFaikziDjYabf9mpV7tFN8XlNw==';

    -- Company and recruiting masters
    IF NOT EXISTS (SELECT 1 FROM recruitment.Companies WHERE Code = N'DEMO')
        INSERT recruitment.Companies (CompanyName, Code) VALUES (N'Demo Technology Ltd', N'DEMO');
    SELECT @CompanyId = CompanyId FROM recruitment.Companies WHERE Code = N'DEMO';

    IF NOT EXISTS (SELECT 1 FROM recruitment.Departments WHERE CompanyId = @CompanyId AND Code = N'ENG')
        INSERT recruitment.Departments (CompanyId, Name, Code)
        VALUES (@CompanyId, N'Engineering', N'ENG');
    SELECT @DepartmentId = DepartmentId FROM recruitment.Departments WHERE CompanyId = @CompanyId AND Code = N'ENG';

    IF NOT EXISTS (SELECT 1 FROM recruitment.JobLevels WHERE Name = N'Senior')
        INSERT recruitment.JobLevels (Name, [Rank]) VALUES (N'Senior', 3);
    SELECT @JobLevelId = JobLevelId FROM recruitment.JobLevels WHERE Name = N'Senior';

    IF NOT EXISTS (SELECT 1 FROM recruitment.Designations WHERE CompanyId = @CompanyId AND Name = N'Senior Software Engineer')
        INSERT recruitment.Designations (CompanyId, Name, JobLevelId)
        VALUES (@CompanyId, N'Senior Software Engineer', @JobLevelId);
    SELECT @DesignationId = DesignationId FROM recruitment.Designations
    WHERE CompanyId = @CompanyId AND Name = N'Senior Software Engineer';

    IF NOT EXISTS (SELECT 1 FROM recruitment.Locations WHERE CompanyId = @CompanyId AND Name = N'Bengaluru')
        INSERT recruitment.Locations (CompanyId, Name, City, State, Country)
        VALUES (@CompanyId, N'Bengaluru', N'Bengaluru', N'Karnataka', N'India');
    SELECT @LocationId = LocationId FROM recruitment.Locations
    WHERE CompanyId = @CompanyId AND Name = N'Bengaluru';

    IF NOT EXISTS (SELECT 1 FROM recruitment.EmploymentTypes WHERE Name = N'Full-time')
        INSERT recruitment.EmploymentTypes (Name) VALUES (N'Full-time');
    SELECT @EmploymentTypeId = EmploymentTypeId FROM recruitment.EmploymentTypes WHERE Name = N'Full-time';

    IF NOT EXISTS (SELECT 1 FROM recruitment.Skills WHERE Name = N'C#')
        INSERT recruitment.Skills (Name, Category) VALUES (N'C#', N'Programming');
    SELECT @SkillId = SkillId FROM recruitment.Skills WHERE Name = N'C#';

    IF NOT EXISTS (SELECT 1 FROM recruitment.Sources WHERE Name = N'LinkedIn')
        INSERT recruitment.Sources (Name) VALUES (N'LinkedIn');
    SELECT @SourceId = SourceId FROM recruitment.Sources WHERE Name = N'LinkedIn';

    IF NOT EXISTS (SELECT 1 FROM recruitment.Currencies WHERE CurrencyCode = 'INR')
        INSERT recruitment.Currencies (CurrencyCode, CurrencyName) VALUES ('INR', N'Indian Rupee');

    -- Demo users, roles, and permissions
    IF NOT EXISTS (SELECT 1 FROM recruitment.Users WHERE Email = N'recruiter.demo@example.com')
        INSERT recruitment.Users (CompanyId, Name, Email, PasswordHash)
        VALUES (@CompanyId, N'Demo Recruiter', N'recruiter.demo@example.com', @PasswordHash);
    SELECT @RecruiterId = UserId FROM recruitment.Users WHERE Email = N'recruiter.demo@example.com';

    IF NOT EXISTS (SELECT 1 FROM recruitment.Users WHERE Email = N'manager.demo@example.com')
        INSERT recruitment.Users (CompanyId, Name, Email, PasswordHash)
        VALUES (@CompanyId, N'Demo Hiring Manager', N'manager.demo@example.com', @PasswordHash);
    SELECT @ManagerId = UserId FROM recruitment.Users WHERE Email = N'manager.demo@example.com';

    IF NOT EXISTS (SELECT 1 FROM recruitment.Roles WHERE CompanyId = @CompanyId AND RoleName = N'Recruiter')
        INSERT recruitment.Roles (CompanyId, RoleName) VALUES (@CompanyId, N'Recruiter');
    SELECT @RecruiterRoleId = RoleId FROM recruitment.Roles
    WHERE CompanyId = @CompanyId AND RoleName = N'Recruiter';

    IF NOT EXISTS (SELECT 1 FROM recruitment.Roles WHERE CompanyId = @CompanyId AND RoleName = N'Hiring Manager')
        INSERT recruitment.Roles (CompanyId, RoleName) VALUES (@CompanyId, N'Hiring Manager');
    SELECT @ManagerRoleId = RoleId FROM recruitment.Roles
    WHERE CompanyId = @CompanyId AND RoleName = N'Hiring Manager';

    IF NOT EXISTS (SELECT 1 FROM recruitment.Permissions WHERE PermissionCode = N'recruitment.read')
        INSERT recruitment.Permissions (PermissionCode, Description)
        VALUES (N'recruitment.read', N'View recruitment records');
    IF NOT EXISTS (SELECT 1 FROM recruitment.Permissions WHERE PermissionCode = N'recruitment.write')
        INSERT recruitment.Permissions (PermissionCode, Description)
        VALUES (N'recruitment.write', N'Manage recruitment records');
    IF NOT EXISTS (SELECT 1 FROM recruitment.Permissions WHERE PermissionCode = N'recruitment.approve')
        INSERT recruitment.Permissions (PermissionCode, Description)
        VALUES (N'recruitment.approve', N'Approve recruitment requests and offers');

    IF NOT EXISTS (SELECT 1 FROM recruitment.UserRoles WHERE UserId = @RecruiterId AND RoleId = @RecruiterRoleId)
        INSERT recruitment.UserRoles (UserId, RoleId) VALUES (@RecruiterId, @RecruiterRoleId);
    IF NOT EXISTS (SELECT 1 FROM recruitment.UserRoles WHERE UserId = @ManagerId AND RoleId = @ManagerRoleId)
        INSERT recruitment.UserRoles (UserId, RoleId) VALUES (@ManagerId, @ManagerRoleId);

    INSERT recruitment.RolePermissions (RoleId, PermissionId)
    SELECT @RecruiterRoleId, PermissionId FROM recruitment.Permissions
    WHERE PermissionCode IN (N'recruitment.read', N'recruitment.write')
      AND NOT EXISTS (
          SELECT 1 FROM recruitment.RolePermissions rp
          WHERE rp.RoleId = @RecruiterRoleId AND rp.PermissionId = recruitment.Permissions.PermissionId
      );

    INSERT recruitment.RolePermissions (RoleId, PermissionId)
    SELECT @ManagerRoleId, PermissionId FROM recruitment.Permissions
    WHERE PermissionCode IN (N'recruitment.read', N'recruitment.approve')
      AND NOT EXISTS (
          SELECT 1 FROM recruitment.RolePermissions rp
          WHERE rp.RoleId = @ManagerRoleId AND rp.PermissionId = recruitment.Permissions.PermissionId
      );

    -- Requisition and approval
    IF NOT EXISTS (
        SELECT 1 FROM recruitment.JobRequisitions
        WHERE CompanyId = @CompanyId AND DepartmentId = @DepartmentId
          AND DesignationId = @DesignationId AND RequestedBy = @RecruiterId
          AND Status = N'Approved'
    )
        INSERT recruitment.JobRequisitions
            (CompanyId, DepartmentId, DesignationId, RequestedBy, Positions, Status)
        VALUES
            (@CompanyId, @DepartmentId, @DesignationId, @RecruiterId, 1, N'Approved');

    SELECT TOP (1) @RequisitionId = RequisitionId FROM recruitment.JobRequisitions
    WHERE CompanyId = @CompanyId AND DepartmentId = @DepartmentId
      AND DesignationId = @DesignationId AND RequestedBy = @RecruiterId
      AND Status = N'Approved'
    ORDER BY RequisitionId DESC;

    IF NOT EXISTS (
        SELECT 1 FROM recruitment.RequisitionApprovals
        WHERE RequisitionId = @RequisitionId AND ApproverId = @ManagerId
    )
        INSERT recruitment.RequisitionApprovals (RequisitionId, ApproverId, Status, Comments, ActionDateUtc)
        VALUES (@RequisitionId, @ManagerId, N'Approved', N'Demo requisition approved.', SYSUTCDATETIME());

    IF NOT EXISTS (
        SELECT 1 FROM recruitment.RequisitionSkills
        WHERE RequisitionId = @RequisitionId AND SkillId = @SkillId
    )
        INSERT recruitment.RequisitionSkills (RequisitionId, SkillId, IsMandatory)
        VALUES (@RequisitionId, @SkillId, 1);

    -- Job
    IF NOT EXISTS (SELECT 1 FROM recruitment.Jobs WHERE RequisitionId = @RequisitionId)
        INSERT recruitment.Jobs
            (RequisitionId, JobTitle, Description, LocationId, EmploymentTypeId, Status)
        VALUES
            (@RequisitionId, N'Senior Software Engineer',
             N'Build and maintain recruitment platform services using C# and SQL Server.',
             @LocationId, @EmploymentTypeId, N'Published');

    SELECT TOP (1) @JobId = JobId FROM recruitment.Jobs
    WHERE RequisitionId = @RequisitionId ORDER BY JobId DESC;

    IF NOT EXISTS (SELECT 1 FROM recruitment.JobSkills WHERE JobId = @JobId AND SkillId = @SkillId)
        INSERT recruitment.JobSkills (JobId, SkillId, IsMandatory) VALUES (@JobId, @SkillId, 1);
    IF NOT EXISTS (SELECT 1 FROM recruitment.JobLocations WHERE JobId = @JobId AND LocationId = @LocationId)
        INSERT recruitment.JobLocations (JobId, LocationId) VALUES (@JobId, @LocationId);
    IF NOT EXISTS (SELECT 1 FROM recruitment.JobPublishChannels WHERE JobId = @JobId AND Channel = N'Company Website')
        INSERT recruitment.JobPublishChannels (JobId, Channel) VALUES (@JobId, N'Company Website');

    IF NOT EXISTS (SELECT 1 FROM recruitment.InterviewRounds WHERE JobId = @JobId AND RoundOrder = 1)
        INSERT recruitment.InterviewRounds (JobId, RoundName, RoundOrder)
        VALUES (@JobId, N'Technical Interview', 1);
    SELECT @RoundId = RoundId FROM recruitment.InterviewRounds WHERE JobId = @JobId AND RoundOrder = 1;

    -- Candidate profile, resume, source, and application
    IF NOT EXISTS (SELECT 1 FROM recruitment.Candidates WHERE CompanyId = @CompanyId AND Email = N'alex.candidate@example.com')
        INSERT recruitment.Candidates (CompanyId, FirstName, LastName, Email, Phone, CurrentLocation)
        VALUES (@CompanyId, N'Alex', N'Candidate', N'alex.candidate@example.com', N'+91-9000000001', N'Bengaluru');
    SELECT @CandidateId = CandidateId FROM recruitment.Candidates
    WHERE CompanyId = @CompanyId AND Email = N'alex.candidate@example.com';

    IF NOT EXISTS (SELECT 1 FROM recruitment.CandidateProfiles WHERE CandidateId = @CandidateId)
        INSERT recruitment.CandidateProfiles
            (CandidateId, TotalExperience, CurrentCompany, CurrentCTC, ExpectedCTC, CurrencyCode, NoticePeriodDays)
        VALUES (@CandidateId, 6.5, N'Example Systems', 1800000, 2400000, 'INR', 30);

    IF NOT EXISTS (SELECT 1 FROM recruitment.CandidateSkills WHERE CandidateId = @CandidateId AND SkillId = @SkillId)
        INSERT recruitment.CandidateSkills (CandidateId, SkillId, ExperienceYears)
        VALUES (@CandidateId, @SkillId, 5.0);
    IF NOT EXISTS (SELECT 1 FROM recruitment.CandidateSources WHERE CandidateId = @CandidateId AND SourceId = @SourceId)
        INSERT recruitment.CandidateSources (CandidateId, SourceId, ReferredBy)
        VALUES (@CandidateId, @SourceId, @RecruiterId);
    IF NOT EXISTS (SELECT 1 FROM recruitment.Resumes WHERE CandidateId = @CandidateId AND FileName = N'alex-candidate-resume.pdf')
        INSERT recruitment.Resumes (CandidateId, FileName, BlobPath)
        VALUES (@CandidateId, N'alex-candidate-resume.pdf', N'demo/candidates/alex-candidate-resume.pdf');
    IF NOT EXISTS (SELECT 1 FROM recruitment.CandidateNotes WHERE CandidateId = @CandidateId)
        INSERT recruitment.CandidateNotes (CandidateId, Notes, CreatedBy)
        VALUES (@CandidateId, N'Demo candidate; available for interview.', @RecruiterId);

    IF NOT EXISTS (SELECT 1 FROM recruitment.Applications WHERE CandidateId = @CandidateId AND JobId = @JobId)
        INSERT recruitment.Applications (CandidateId, JobId, Status)
        VALUES (@CandidateId, @JobId, N'Hired');
    SELECT @ApplicationId = ApplicationId FROM recruitment.Applications
    WHERE CandidateId = @CandidateId AND JobId = @JobId;

    IF NOT EXISTS (SELECT 1 FROM recruitment.ApplicationAssignments WHERE ApplicationId = @ApplicationId AND RecruiterId = @RecruiterId)
        INSERT recruitment.ApplicationAssignments (ApplicationId, RecruiterId)
        VALUES (@ApplicationId, @RecruiterId);
    IF NOT EXISTS (SELECT 1 FROM recruitment.ApplicationStatusHistory WHERE ApplicationId = @ApplicationId)
        INSERT recruitment.ApplicationStatusHistory (ApplicationId, OldStatus, NewStatus, ChangedBy)
        VALUES (@ApplicationId, N'New', N'Hired', @ManagerId);
    IF NOT EXISTS (SELECT 1 FROM recruitment.ApplicationComments WHERE ApplicationId = @ApplicationId)
        INSERT recruitment.ApplicationComments (ApplicationId, Comment, CreatedBy)
        VALUES (@ApplicationId, N'Demo application completed successfully.', @RecruiterId);

    -- Interview and feedback
    IF NOT EXISTS (
        SELECT 1 FROM recruitment.Interviews
        WHERE ApplicationId = @ApplicationId AND RoundId = @RoundId
    )
        INSERT recruitment.Interviews
            (ApplicationId, RoundId, InterviewDateUtc, StartTime, EndTime, Mode, Status)
        VALUES
            (@ApplicationId, @RoundId, '2027-01-10', '10:00', '11:00', N'Video', N'Completed');

    SELECT TOP (1) @InterviewId = InterviewId FROM recruitment.Interviews
    WHERE ApplicationId = @ApplicationId AND RoundId = @RoundId ORDER BY InterviewId DESC;

    IF NOT EXISTS (SELECT 1 FROM recruitment.InterviewPanelMembers WHERE InterviewId = @InterviewId AND InterviewerId = @ManagerId)
        INSERT recruitment.InterviewPanelMembers (InterviewId, InterviewerId)
        VALUES (@InterviewId, @ManagerId);
    IF NOT EXISTS (SELECT 1 FROM recruitment.InterviewFeedback WHERE InterviewId = @InterviewId AND InterviewerId = @ManagerId)
        INSERT recruitment.InterviewFeedback (InterviewId, InterviewerId, Rating, Recommendation, Comments)
        VALUES (@InterviewId, @ManagerId, 4.5, N'Hire', N'Strong technical skills and communication.');

    -- Assessment and result
    IF NOT EXISTS (
        SELECT 1 FROM recruitment.Assessments
        WHERE AssessmentName = N'SQL Server Developer Screening'
          AND AssessmentType = N'Technical'
    )
        INSERT recruitment.Assessments (AssessmentName, AssessmentType)
        VALUES (N'SQL Server Developer Screening', N'Technical');
    SELECT @AssessmentId = AssessmentId FROM recruitment.Assessments
    WHERE AssessmentName = N'SQL Server Developer Screening' AND AssessmentType = N'Technical';

    IF NOT EXISTS (SELECT 1 FROM recruitment.AssessmentQuestions WHERE AssessmentId = @AssessmentId)
        INSERT recruitment.AssessmentQuestions (AssessmentId, QuestionText)
        VALUES (@AssessmentId, N'What is the purpose of a SQL Server index?');

    IF NOT EXISTS (
        SELECT 1 FROM recruitment.CandidateAssessments
        WHERE ApplicationId = @ApplicationId AND AssessmentId = @AssessmentId
    )
        INSERT recruitment.CandidateAssessments (ApplicationId, AssessmentId, Status)
        VALUES (@ApplicationId, @AssessmentId, N'Completed');
    SELECT TOP (1) @CandidateAssessmentId = CandidateAssessmentId
    FROM recruitment.CandidateAssessments
    WHERE ApplicationId = @ApplicationId AND AssessmentId = @AssessmentId
    ORDER BY CandidateAssessmentId DESC;

    IF EXISTS (SELECT 1 FROM recruitment.AssessmentResults WHERE CandidateAssessmentId = @CandidateAssessmentId)
        UPDATE recruitment.AssessmentResults
        SET Score = 92, Result = N'Passed', CompletedAtUtc = SYSUTCDATETIME()
        WHERE CandidateAssessmentId = @CandidateAssessmentId;
    ELSE
        INSERT recruitment.AssessmentResults (CandidateAssessmentId, Score, Result, CompletedAtUtc)
        VALUES (@CandidateAssessmentId, 92, N'Passed', SYSUTCDATETIME());

    -- Accepted offer and onboarding
    IF NOT EXISTS (SELECT 1 FROM recruitment.Offers WHERE ApplicationId = @ApplicationId)
        INSERT recruitment.Offers (ApplicationId, OfferedCTC, CurrencyCode, JoiningDate, Status)
        VALUES (@ApplicationId, 2400000, 'INR', '2027-02-01', N'Accepted');
    SELECT TOP (1) @OfferId = OfferId FROM recruitment.Offers
    WHERE ApplicationId = @ApplicationId ORDER BY OfferId DESC;

    IF NOT EXISTS (SELECT 1 FROM recruitment.OfferApprovals WHERE OfferId = @OfferId AND ApproverId = @ManagerId)
        INSERT recruitment.OfferApprovals (OfferId, ApproverId, Status, Comments, ActionDateUtc)
        VALUES (@OfferId, @ManagerId, N'Approved', N'Demo offer approved.', SYSUTCDATETIME());
    IF NOT EXISTS (SELECT 1 FROM recruitment.OfferComponents WHERE OfferId = @OfferId AND ComponentName = N'Base Salary')
        INSERT recruitment.OfferComponents (OfferId, ComponentName, Amount)
        VALUES (@OfferId, N'Base Salary', 2400000);
    IF NOT EXISTS (SELECT 1 FROM recruitment.OfferHistory WHERE OfferId = @OfferId)
        INSERT recruitment.OfferHistory (OfferId, OldStatus, NewStatus)
        VALUES (@OfferId, N'Draft', N'Accepted');

    IF NOT EXISTS (SELECT 1 FROM recruitment.Onboarding WHERE ApplicationId = @ApplicationId)
        INSERT recruitment.Onboarding (CandidateId, ApplicationId, JoiningDate, Status)
        VALUES (@CandidateId, @ApplicationId, '2027-02-01', N'InProgress');
    SELECT @OnboardingId = OnboardingId FROM recruitment.Onboarding WHERE ApplicationId = @ApplicationId;

    IF NOT EXISTS (SELECT 1 FROM recruitment.OnboardingTasks WHERE TaskName = N'Complete identity verification')
        INSERT recruitment.OnboardingTasks (TaskName, IsMandatory)
        VALUES (N'Complete identity verification', 1);
    IF NOT EXISTS (SELECT 1 FROM recruitment.OnboardingTasks WHERE TaskName = N'Submit signed offer letter')
        INSERT recruitment.OnboardingTasks (TaskName, IsMandatory)
        VALUES (N'Submit signed offer letter', 1);

    INSERT recruitment.OnboardingTaskAssignments (OnboardingId, TaskId, AssignedTo, Status)
    SELECT @OnboardingId, TaskId, @RecruiterId, N'Pending'
    FROM recruitment.OnboardingTasks t
    WHERE t.TaskName IN (N'Complete identity verification', N'Submit signed offer letter')
      AND NOT EXISTS (
          SELECT 1 FROM recruitment.OnboardingTaskAssignments a
          WHERE a.OnboardingId = @OnboardingId AND a.TaskId = t.TaskId
      );

    IF NOT EXISTS (SELECT 1 FROM recruitment.CandidateJoiningDocuments WHERE OnboardingId = @OnboardingId)
        INSERT recruitment.CandidateJoiningDocuments (OnboardingId, DocumentType, BlobPath)
        VALUES (@OnboardingId, N'Identity Document', N'demo/onboarding/alex-identity.pdf');

    IF NOT EXISTS (SELECT 1 FROM recruitment.EmployeeConversions WHERE OnboardingId = @OnboardingId)
        INSERT recruitment.EmployeeConversions (OnboardingId, EmployeeId)
        VALUES (@OnboardingId, N'DEMO-EMP-001');

    COMMIT TRANSACTION;

    SELECT @CompanyId AS CompanyId, @RecruiterId AS RecruiterUserId, @ManagerId AS ManagerUserId,
           @RequisitionId AS RequisitionId, @JobId AS JobId, @CandidateId AS CandidateId,
           @ApplicationId AS ApplicationId, @InterviewId AS InterviewId, @OfferId AS OfferId,
           @OnboardingId AS OnboardingId;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;



--DECLARE @CompanyId BIGINT =
--    (SELECT CompanyId FROM recruitment.Companies WHERE Code = N'DEMO');
--DECLARE @RecruiterId BIGINT =
--    (SELECT UserId FROM recruitment.Users WHERE Email = N'recruiter.demo@example.com');
--DECLARE @ManagerId BIGINT =
--    (SELECT UserId FROM recruitment.Users WHERE Email = N'manager.demo@example.com');
--DECLARE @CandidateId BIGINT =
--    (SELECT CandidateId FROM recruitment.Candidates
--     WHERE CompanyId = @CompanyId AND Email = N'alex.candidate@example.com');
--DECLARE @ApplicationId BIGINT =
--    (SELECT a.ApplicationId FROM recruitment.Applications a
--     JOIN recruitment.Jobs j ON j.JobId = a.JobId
--     JOIN recruitment.JobRequisitions r ON r.RequisitionId = j.RequisitionId
--     WHERE a.CandidateId = @CandidateId AND r.CompanyId = @CompanyId);

-- Company and master data
SELECT * FROM recruitment.Companies WHERE CompanyId = @CompanyId;
SELECT * FROM recruitment.Departments WHERE CompanyId = @CompanyId;
SELECT * FROM recruitment.Designations WHERE CompanyId = @CompanyId;
SELECT * FROM recruitment.Locations WHERE CompanyId = @CompanyId;
SELECT * FROM recruitment.EmploymentTypes;
SELECT * FROM recruitment.Skills WHERE Name = N'C#';
SELECT * FROM recruitment.Sources WHERE Name = N'LinkedIn';
SELECT * FROM recruitment.Currencies WHERE CurrencyCode = 'INR';

-- Demo users, roles, and permissions
SELECT u.UserId, u.Name, u.Email, r.RoleName, p.PermissionCode
FROM recruitment.Users u
LEFT JOIN recruitment.UserRoles ur ON ur.UserId = u.UserId
LEFT JOIN recruitment.Roles r ON r.RoleId = ur.RoleId
LEFT JOIN recruitment.RolePermissions rp ON rp.RoleId = r.RoleId
LEFT JOIN recruitment.Permissions p ON p.PermissionId = rp.PermissionId
WHERE u.UserId IN (@RecruiterId, @ManagerId)
ORDER BY u.Email, r.RoleName, p.PermissionCode;

-- Requisition, approval, and required skills
SELECT r.*, d.Name AS DepartmentName, des.Name AS DesignationName,
       requester.Name AS RequestedByName
FROM recruitment.JobRequisitions r
JOIN recruitment.Departments d ON d.DepartmentId = r.DepartmentId
JOIN recruitment.Designations des ON des.DesignationId = r.DesignationId
JOIN recruitment.Users requester ON requester.UserId = r.RequestedBy
WHERE r.CompanyId = @CompanyId;

SELECT a.*, u.Name AS ApproverName
FROM recruitment.RequisitionApprovals a
JOIN recruitment.Users u ON u.UserId = a.ApproverId
JOIN recruitment.JobRequisitions r ON r.RequisitionId = a.RequisitionId
WHERE r.CompanyId = @CompanyId;

SELECT rs.*, s.Name AS SkillName
FROM recruitment.RequisitionSkills rs
JOIN recruitment.Skills s ON s.SkillId = rs.SkillId
JOIN recruitment.JobRequisitions r ON r.RequisitionId = rs.RequisitionId
WHERE r.CompanyId = @CompanyId;

-- Job, locations, skills, publishing channels, and interview rounds
SELECT j.*, l.Name AS LocationName, et.Name AS EmploymentType,
       r.Status AS RequisitionStatus
FROM recruitment.Jobs j
JOIN recruitment.JobRequisitions r ON r.RequisitionId = j.RequisitionId
JOIN recruitment.Locations l ON l.LocationId = j.LocationId
JOIN recruitment.EmploymentTypes et ON et.EmploymentTypeId = j.EmploymentTypeId
WHERE r.CompanyId = @CompanyId;

SELECT js.*, s.Name AS SkillName
FROM recruitment.JobSkills js
JOIN recruitment.Skills s ON s.SkillId = js.SkillId
JOIN recruitment.Jobs j ON j.JobId = js.JobId
JOIN recruitment.JobRequisitions r ON r.RequisitionId = j.RequisitionId
WHERE r.CompanyId = @CompanyId;

SELECT jl.*, l.Name AS LocationName
FROM recruitment.JobLocations jl
JOIN recruitment.Locations l ON l.LocationId = jl.LocationId
JOIN recruitment.Jobs j ON j.JobId = jl.JobId
JOIN recruitment.JobRequisitions r ON r.RequisitionId = j.RequisitionId
WHERE r.CompanyId = @CompanyId;

SELECT pc.*
FROM recruitment.JobPublishChannels pc
JOIN recruitment.Jobs j ON j.JobId = pc.JobId
JOIN recruitment.JobRequisitions r ON r.RequisitionId = j.RequisitionId
WHERE r.CompanyId = @CompanyId;

SELECT ir.*
FROM recruitment.InterviewRounds ir
JOIN recruitment.Jobs j ON j.JobId = ir.JobId
JOIN recruitment.JobRequisitions r ON r.RequisitionId = j.RequisitionId
WHERE r.CompanyId = @CompanyId;

-- Candidate profile, skills, source, resume, and notes
SELECT c.*, cp.TotalExperience, cp.CurrentCompany, cp.CurrentCTC,
       cp.ExpectedCTC, cp.CurrencyCode, cp.NoticePeriodDays
FROM recruitment.Candidates c
LEFT JOIN recruitment.CandidateProfiles cp ON cp.CandidateId = c.CandidateId
WHERE c.CandidateId = @CandidateId;

SELECT cs.*, s.Name AS SkillName
FROM recruitment.CandidateSkills cs
JOIN recruitment.Skills s ON s.SkillId = cs.SkillId
WHERE cs.CandidateId = @CandidateId;

SELECT cs.*, s.Name AS SourceName, u.Name AS ReferredByName
FROM recruitment.CandidateSources cs
JOIN recruitment.Sources s ON s.SourceId = cs.SourceId
LEFT JOIN recruitment.Users u ON u.UserId = cs.ReferredBy
WHERE cs.CandidateId = @CandidateId;

SELECT * FROM recruitment.Resumes WHERE CandidateId = @CandidateId;
SELECT * FROM recruitment.CandidateNotes WHERE CandidateId = @CandidateId;

-- Application, recruiter assignment, status history, and comments
SELECT a.*, c.FirstName, c.LastName, c.Email, j.JobTitle
FROM recruitment.Applications a
JOIN recruitment.Candidates c ON c.CandidateId = a.CandidateId
JOIN recruitment.Jobs j ON j.JobId = a.JobId
WHERE a.ApplicationId = @ApplicationId;

SELECT aa.*, u.Name AS RecruiterName
FROM recruitment.ApplicationAssignments aa
JOIN recruitment.Users u ON u.UserId = aa.RecruiterId
WHERE aa.ApplicationId = @ApplicationId;

SELECT h.*, u.Name AS ChangedByName
FROM recruitment.ApplicationStatusHistory h
JOIN recruitment.Users u ON u.UserId = h.ChangedBy
WHERE h.ApplicationId = @ApplicationId;

SELECT c.*, u.Name AS CreatedByName
FROM recruitment.ApplicationComments c
JOIN recruitment.Users u ON u.UserId = c.CreatedBy
WHERE c.ApplicationId = @ApplicationId;

-- Interview and feedback
SELECT i.*, ir.RoundName, ir.RoundOrder
FROM recruitment.Interviews i
JOIN recruitment.InterviewRounds ir ON ir.RoundId = i.RoundId
WHERE i.ApplicationId = @ApplicationId;

SELECT pm.*, u.Name AS InterviewerName
FROM recruitment.InterviewPanelMembers pm
JOIN recruitment.Users u ON u.UserId = pm.InterviewerId
JOIN recruitment.Interviews i ON i.InterviewId = pm.InterviewId
WHERE i.ApplicationId = @ApplicationId;

SELECT f.*, u.Name AS InterviewerName
FROM recruitment.InterviewFeedback f
JOIN recruitment.Users u ON u.UserId = f.InterviewerId
JOIN recruitment.Interviews i ON i.InterviewId = f.InterviewId
WHERE i.ApplicationId = @ApplicationId;

-- Assessment and result
SELECT ca.*, a.AssessmentName, a.AssessmentType,
       ar.Score, ar.Result, ar.CompletedAtUtc
FROM recruitment.CandidateAssessments ca
JOIN recruitment.Assessments a ON a.AssessmentId = ca.AssessmentId
LEFT JOIN recruitment.AssessmentResults ar
    ON ar.CandidateAssessmentId = ca.CandidateAssessmentId
WHERE ca.ApplicationId = @ApplicationId;

SELECT q.*
FROM recruitment.AssessmentQuestions q
JOIN recruitment.Assessments a ON a.AssessmentId = q.AssessmentId
JOIN recruitment.CandidateAssessments ca ON ca.AssessmentId = a.AssessmentId
WHERE ca.ApplicationId = @ApplicationId;

-- Offer and onboarding
SELECT o.*, c.CurrencyName
FROM recruitment.Offers o
LEFT JOIN recruitment.Currencies c ON c.CurrencyCode = o.CurrencyCode
WHERE o.ApplicationId = @ApplicationId;

SELECT oa.*, u.Name AS ApproverName
FROM recruitment.OfferApprovals oa
JOIN recruitment.Users u ON u.UserId = oa.ApproverId
JOIN recruitment.Offers o ON o.OfferId = oa.OfferId
WHERE o.ApplicationId = @ApplicationId;

SELECT oc.*
FROM recruitment.OfferComponents oc
JOIN recruitment.Offers o ON o.OfferId = oc.OfferId
WHERE o.ApplicationId = @ApplicationId;

SELECT oh.*
FROM recruitment.OfferHistory oh
JOIN recruitment.Offers o ON o.OfferId = oh.OfferId
WHERE o.ApplicationId = @ApplicationId;

SELECT ob.*, c.FirstName, c.LastName, c.Email
FROM recruitment.Onboarding ob
JOIN recruitment.Candidates c ON c.CandidateId = ob.CandidateId
WHERE ob.ApplicationId = @ApplicationId;

SELECT ota.*, t.TaskName, u.Name AS AssignedToName
FROM recruitment.OnboardingTaskAssignments ota
JOIN recruitment.OnboardingTasks t ON t.TaskId = ota.TaskId
LEFT JOIN recruitment.Users u ON u.UserId = ota.AssignedTo
JOIN recruitment.Onboarding ob ON ob.OnboardingId = ota.OnboardingId
WHERE ob.ApplicationId = @ApplicationId;

SELECT d.*
FROM recruitment.CandidateJoiningDocuments d
JOIN recruitment.Onboarding ob ON ob.OnboardingId = d.OnboardingId
WHERE ob.ApplicationId = @ApplicationId;

SELECT ec.*
FROM recruitment.EmployeeConversions ec
JOIN recruitment.Onboarding ob ON ob.OnboardingId = ec.OnboardingId
WHERE ob.ApplicationId = @ApplicationId;