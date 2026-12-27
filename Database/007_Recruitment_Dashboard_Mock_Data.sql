-- Demo dashboard data for the recruitment schema.
-- Run after 005_Recruitment_Table1.sql and 006_Authentication_Sessions.sql.
-- Rerunnable: this script only creates missing DEMO company records.
-- Demo logins: recruiter.demo@example.com / manager.demo@example.com
-- Demo password: RecruitmentDemo!2026
-- All generated candidate names, emails, and file paths are fictional.

SET XACT_ABORT ON;

BEGIN TRY
	BEGIN TRANSACTION;

	DECLARE @CompanyId BIGINT;
	DECLARE @DepartmentId BIGINT;
	DECLARE @JobLevelId BIGINT;
	DECLARE @DesignationId BIGINT;
	DECLARE @LocationId BIGINT;
	DECLARE @EmploymentTypeId BIGINT;
	DECLARE @SkillId BIGINT;
	DECLARE @SourceId BIGINT;
	DECLARE @RecruiterId BIGINT;
	DECLARE @ManagerId BIGINT;
	DECLARE @RecruiterRoleId BIGINT;
	DECLARE @ManagerRoleId BIGINT;
	DECLARE @RequisitionId BIGINT;
	DECLARE @AssessmentId BIGINT;
	DECLARE @PasswordHash NVARCHAR(512) =
		N'AQAAAAIAAYagAAAAEAARIjNEVWZ3iJmqu8zd7v9asR8DfPFP4IeRk2GglFaikziDjYabf9mpV7tFN8XlNw==';

	IF NOT EXISTS (SELECT 1 FROM recruitment.Companies WHERE Code = N'DEMO')
		INSERT recruitment.Companies (CompanyName, Code)
		VALUES (N'BODH Demo Recruiting', N'DEMO');
	SELECT @CompanyId = CompanyId FROM recruitment.Companies WHERE Code = N'DEMO';

	IF NOT EXISTS (SELECT 1 FROM recruitment.Departments WHERE CompanyId = @CompanyId AND Code = N'ENG')
		INSERT recruitment.Departments (CompanyId, Name, Code)
		VALUES (@CompanyId, N'Engineering', N'ENG');
	SELECT @DepartmentId = DepartmentId FROM recruitment.Departments
	WHERE CompanyId = @CompanyId AND Code = N'ENG';

	IF NOT EXISTS (SELECT 1 FROM recruitment.JobLevels WHERE Name = N'Senior')
		INSERT recruitment.JobLevels (Name, [Rank]) VALUES (N'Senior', 3);
	SELECT @JobLevelId = JobLevelId FROM recruitment.JobLevels WHERE Name = N'Senior';

	IF NOT EXISTS (SELECT 1 FROM recruitment.Designations WHERE CompanyId = @CompanyId AND Name = N'Software Engineer')
		INSERT recruitment.Designations (CompanyId, Name, JobLevelId)
		VALUES (@CompanyId, N'Software Engineer', @JobLevelId);
	SELECT @DesignationId = DesignationId FROM recruitment.Designations
	WHERE CompanyId = @CompanyId AND Name = N'Software Engineer';

	IF NOT EXISTS (SELECT 1 FROM recruitment.Locations WHERE CompanyId = @CompanyId AND Name = N'Bengaluru')
		INSERT recruitment.Locations (CompanyId, Name, City, State, Country)
		VALUES (@CompanyId, N'Bengaluru', N'Bengaluru', N'Karnataka', N'India');
	SELECT @LocationId = LocationId FROM recruitment.Locations
	WHERE CompanyId = @CompanyId AND Name = N'Bengaluru';

	IF NOT EXISTS (SELECT 1 FROM recruitment.EmploymentTypes WHERE Name = N'Full-time')
		INSERT recruitment.EmploymentTypes (Name) VALUES (N'Full-time');
	SELECT @EmploymentTypeId = EmploymentTypeId FROM recruitment.EmploymentTypes
	WHERE Name = N'Full-time';

	IF NOT EXISTS (SELECT 1 FROM recruitment.Skills WHERE Name = N'C#')
		INSERT recruitment.Skills (Name, Category) VALUES (N'C#', N'Programming');
	SELECT @SkillId = SkillId FROM recruitment.Skills WHERE Name = N'C#';

	IF NOT EXISTS (SELECT 1 FROM recruitment.Sources WHERE Name = N'LinkedIn')
		INSERT recruitment.Sources (Name) VALUES (N'LinkedIn');
	SELECT @SourceId = SourceId FROM recruitment.Sources WHERE Name = N'LinkedIn';

	IF NOT EXISTS (SELECT 1 FROM recruitment.Currencies WHERE CurrencyCode = 'INR')
		INSERT recruitment.Currencies (CurrencyCode, CurrencyName) VALUES ('INR', N'Indian Rupee');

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
		VALUES (N'recruitment.approve', N'Approve requisitions and offers');

	IF NOT EXISTS (SELECT 1 FROM recruitment.UserRoles WHERE UserId = @RecruiterId AND RoleId = @RecruiterRoleId)
		INSERT recruitment.UserRoles (UserId, RoleId) VALUES (@RecruiterId, @RecruiterRoleId);
	IF NOT EXISTS (SELECT 1 FROM recruitment.UserRoles WHERE UserId = @ManagerId AND RoleId = @ManagerRoleId)
		INSERT recruitment.UserRoles (UserId, RoleId) VALUES (@ManagerId, @ManagerRoleId);

	INSERT recruitment.RolePermissions (RoleId, PermissionId)
	SELECT @RecruiterRoleId, p.PermissionId
	FROM recruitment.Permissions p
	WHERE p.PermissionCode IN (N'recruitment.read', N'recruitment.write')
	  AND NOT EXISTS (SELECT 1 FROM recruitment.RolePermissions rp
					  WHERE rp.RoleId = @RecruiterRoleId AND rp.PermissionId = p.PermissionId);

	INSERT recruitment.RolePermissions (RoleId, PermissionId)
	SELECT @ManagerRoleId, p.PermissionId
	FROM recruitment.Permissions p
	WHERE p.PermissionCode IN (N'recruitment.read', N'recruitment.approve')
	  AND NOT EXISTS (SELECT 1 FROM recruitment.RolePermissions rp
					  WHERE rp.RoleId = @ManagerRoleId AND rp.PermissionId = p.PermissionId);

	IF NOT EXISTS (
		SELECT 1 FROM recruitment.JobRequisitions
		WHERE CompanyId = @CompanyId AND DepartmentId = @DepartmentId
		  AND DesignationId = @DesignationId AND RequestedBy = @RecruiterId
		  AND Status = N'Approved')
		INSERT recruitment.JobRequisitions
			(CompanyId, DepartmentId, DesignationId, RequestedBy, Positions, Status)
		VALUES (@CompanyId, @DepartmentId, @DesignationId, @RecruiterId, 24, N'Approved');

	SELECT TOP (1) @RequisitionId = RequisitionId FROM recruitment.JobRequisitions
	WHERE CompanyId = @CompanyId AND DepartmentId = @DepartmentId
	  AND DesignationId = @DesignationId AND RequestedBy = @RecruiterId
	  AND Status = N'Approved'
	ORDER BY RequisitionId DESC;

	IF NOT EXISTS (SELECT 1 FROM recruitment.RequisitionApprovals
				   WHERE RequisitionId = @RequisitionId AND ApproverId = @ManagerId)
		INSERT recruitment.RequisitionApprovals (RequisitionId, ApproverId, Status, Comments, ActionDateUtc)
		VALUES (@RequisitionId, @ManagerId, N'Approved', N'Demo requisition approved.', SYSUTCDATETIME());

	IF NOT EXISTS (SELECT 1 FROM recruitment.RequisitionSkills
				   WHERE RequisitionId = @RequisitionId AND SkillId = @SkillId)
		INSERT recruitment.RequisitionSkills (RequisitionId, SkillId, IsMandatory)
		VALUES (@RequisitionId, @SkillId, 1);

	;WITH JobNumbers AS (
		SELECT 1 AS Number
		UNION ALL SELECT Number + 1 FROM JobNumbers WHERE Number < 24
	)
	INSERT recruitment.Jobs (RequisitionId, JobTitle, Description, LocationId, EmploymentTypeId, Status)
	SELECT @RequisitionId,
		   N'Software Engineer - ' + RIGHT(N'000' + CONVERT(NVARCHAR(3), n.Number), 3),
		   N'Demo role for the recruitment dashboard preview.',
		   @LocationId, @EmploymentTypeId, N'Open'
	FROM JobNumbers n
	WHERE NOT EXISTS (
		SELECT 1 FROM recruitment.Jobs j
		WHERE j.RequisitionId = @RequisitionId
		  AND j.JobTitle = N'Software Engineer - ' + RIGHT(N'000' + CONVERT(NVARCHAR(3), n.Number), 3)
	)
	OPTION (MAXRECURSION 0);

	INSERT recruitment.JobSkills (JobId, SkillId, IsMandatory)
	SELECT j.JobId, @SkillId, 1 FROM recruitment.Jobs j
	WHERE j.RequisitionId = @RequisitionId
	  AND NOT EXISTS (SELECT 1 FROM recruitment.JobSkills js WHERE js.JobId = j.JobId AND js.SkillId = @SkillId);

	INSERT recruitment.JobLocations (JobId, LocationId)
	SELECT j.JobId, @LocationId FROM recruitment.Jobs j
	WHERE j.RequisitionId = @RequisitionId
	  AND NOT EXISTS (SELECT 1 FROM recruitment.JobLocations jl WHERE jl.JobId = j.JobId AND jl.LocationId = @LocationId);

	IF NOT EXISTS (SELECT 1 FROM recruitment.InterviewRounds ir
				   JOIN recruitment.Jobs j ON j.JobId = ir.JobId
				   WHERE j.RequisitionId = @RequisitionId AND ir.RoundOrder = 1)
		INSERT recruitment.InterviewRounds (JobId, RoundName, RoundOrder)
		SELECT j.JobId, N'Technical Interview', 1 FROM recruitment.Jobs j
		WHERE j.RequisitionId = @RequisitionId
		  AND NOT EXISTS (SELECT 1 FROM recruitment.InterviewRounds ir
						  WHERE ir.JobId = j.JobId AND ir.RoundOrder = 1);

	;WITH CandidateNumbers AS (
		SELECT 1 AS Number
		UNION ALL SELECT Number + 1 FROM CandidateNumbers WHERE Number < 186
	)
	INSERT recruitment.Candidates (CompanyId, FirstName, LastName, Email, Phone, CurrentLocation)
	SELECT @CompanyId,
		   CASE n.Number WHEN 1 THEN N'Alex' WHEN 2 THEN N'Priya' WHEN 3 THEN N'Jordan' ELSE N'Demo' END,
		   CASE n.Number WHEN 1 THEN N'Morgan' WHEN 2 THEN N'Sharma' WHEN 3 THEN N'Lee'
				ELSE N'Candidate ' + RIGHT(N'000' + CONVERT(NVARCHAR(3), n.Number), 3) END,
		   N'dashboard.candidate' + RIGHT(N'000' + CONVERT(NVARCHAR(3), n.Number), 3) + N'@demo.bodhhrms.local',
		   N'+91-90000' + RIGHT(N'00000' + CONVERT(NVARCHAR(5), n.Number), 5),
		   CASE n.Number % 3 WHEN 0 THEN N'Bengaluru' WHEN 1 THEN N'Pune' ELSE N'Hyderabad' END
	FROM CandidateNumbers n
	WHERE NOT EXISTS (
		SELECT 1 FROM recruitment.Candidates c
		WHERE c.CompanyId = @CompanyId
		  AND c.Email = N'dashboard.candidate' + RIGHT(N'000' + CONVERT(NVARCHAR(3), n.Number), 3) + N'@demo.bodhhrms.local'
	)
	OPTION (MAXRECURSION 0);

	INSERT recruitment.CandidateProfiles (CandidateId, TotalExperience, CurrentCompany, CurrentCTC, ExpectedCTC, CurrencyCode, NoticePeriodDays)
	SELECT c.CandidateId, 2.5 + (ROW_NUMBER() OVER (ORDER BY c.Email) % 8),
		   N'Demo Systems', 1200000, 1800000, 'INR', 30
	FROM recruitment.Candidates c
	WHERE c.CompanyId = @CompanyId AND c.Email LIKE N'dashboard.candidate%@demo.bodhhrms.local'
	  AND NOT EXISTS (SELECT 1 FROM recruitment.CandidateProfiles cp WHERE cp.CandidateId = c.CandidateId);

	INSERT recruitment.CandidateSkills (CandidateId, SkillId, ExperienceYears)
	SELECT c.CandidateId, @SkillId, 3.0
	FROM recruitment.Candidates c
	WHERE c.CompanyId = @CompanyId AND c.Email LIKE N'dashboard.candidate%@demo.bodhhrms.local'
	  AND NOT EXISTS (SELECT 1 FROM recruitment.CandidateSkills cs WHERE cs.CandidateId = c.CandidateId AND cs.SkillId = @SkillId);

	INSERT recruitment.CandidateSources (CandidateId, SourceId, ReferredBy)
	SELECT c.CandidateId, @SourceId, @RecruiterId
	FROM recruitment.Candidates c
	WHERE c.CompanyId = @CompanyId AND c.Email LIKE N'dashboard.candidate%@demo.bodhhrms.local'
	  AND NOT EXISTS (SELECT 1 FROM recruitment.CandidateSources cs WHERE cs.CandidateId = c.CandidateId AND cs.SourceId = @SourceId);

	INSERT recruitment.Resumes (CandidateId, FileName, BlobPath)
	SELECT c.CandidateId, REPLACE(c.Email, N'@demo.bodhhrms.local', N'.pdf'),
		   N'demo-resumes/' + REPLACE(c.Email, N'@demo.bodhhrms.local', N'.pdf')
	FROM recruitment.Candidates c
	WHERE c.CompanyId = @CompanyId AND c.Email LIKE N'dashboard.candidate%@demo.bodhhrms.local'
	  AND NOT EXISTS (SELECT 1 FROM recruitment.Resumes r WHERE r.CandidateId = c.CandidateId);

	;WITH ApplicationRows AS (
		SELECT c.CandidateId,
			   ROW_NUMBER() OVER (ORDER BY c.Email) AS Number,
			   j.JobId,
			   CASE
				   WHEN ROW_NUMBER() OVER (ORDER BY c.Email) <= 52 THEN N'Applied'
				   WHEN ROW_NUMBER() OVER (ORDER BY c.Email) <= 107 THEN N'Screening'
				   WHEN ROW_NUMBER() OVER (ORDER BY c.Email) <= 151 THEN N'Interview'
				   WHEN ROW_NUMBER() OVER (ORDER BY c.Email) <= 165 THEN N'Offer'
				   ELSE N'Hired'
			   END AS ApplicationStatus
		FROM recruitment.Candidates c
		JOIN recruitment.Jobs j ON j.RequisitionId = @RequisitionId
		  AND j.JobTitle = N'Software Engineer - ' + RIGHT(N'000' + CONVERT(NVARCHAR(3),
			  ((CONVERT(INT, RIGHT(LEFT(c.Email, CHARINDEX(N'@', c.Email) - 1), 3)) - 1) % 24) + 1), 3)
		WHERE c.CompanyId = @CompanyId AND c.Email LIKE N'dashboard.candidate%@demo.bodhhrms.local'
	)
	INSERT recruitment.Applications (CandidateId, JobId, AppliedAtUtc, Status)
	SELECT ar.CandidateId, ar.JobId,
		   DATEADD(DAY, -((ar.Number - 1) % 26), DATEADD(MONTH, -((ar.Number - 1) % 6), SYSUTCDATETIME())),
		   ar.ApplicationStatus
	FROM ApplicationRows ar
	WHERE NOT EXISTS (SELECT 1 FROM recruitment.Applications a
					  WHERE a.CandidateId = ar.CandidateId AND a.JobId = ar.JobId);

	INSERT recruitment.ApplicationAssignments (ApplicationId, RecruiterId)
	SELECT a.ApplicationId, @RecruiterId FROM recruitment.Applications a
	JOIN recruitment.Candidates c ON c.CandidateId = a.CandidateId
	WHERE c.CompanyId = @CompanyId AND c.Email LIKE N'dashboard.candidate%@demo.bodhhrms.local'
	  AND NOT EXISTS (SELECT 1 FROM recruitment.ApplicationAssignments aa
					  WHERE aa.ApplicationId = a.ApplicationId AND aa.RecruiterId = @RecruiterId);

	INSERT recruitment.ApplicationStatusHistory (ApplicationId, OldStatus, NewStatus, ChangedBy)
	SELECT a.ApplicationId, NULL, a.Status, @RecruiterId
	FROM recruitment.Applications a
	JOIN recruitment.Candidates c ON c.CandidateId = a.CandidateId
	WHERE c.CompanyId = @CompanyId AND c.Email LIKE N'dashboard.candidate%@demo.bodhhrms.local'
	  AND NOT EXISTS (SELECT 1 FROM recruitment.ApplicationStatusHistory h
					  WHERE h.ApplicationId = a.ApplicationId AND h.NewStatus = a.Status);

	INSERT recruitment.ApplicationComments (ApplicationId, Comment, CreatedBy)
	SELECT a.ApplicationId, N'Dashboard demo application; sample record for UI preview.', @RecruiterId
	FROM recruitment.Applications a
	JOIN recruitment.Candidates c ON c.CandidateId = a.CandidateId
	WHERE c.CompanyId = @CompanyId AND c.Email LIKE N'dashboard.candidate%@demo.bodhhrms.local'
	  AND NOT EXISTS (SELECT 1 FROM recruitment.ApplicationComments ac WHERE ac.ApplicationId = a.ApplicationId);

	INSERT recruitment.Interviews (ApplicationId, RoundId, InterviewDateUtc, StartTime, EndTime, Mode, Status)
	SELECT ranked.ApplicationId,
		   ir.RoundId,
		   DATEADD(DAY, 1 + ((ranked.Number - 1) % 6), CONVERT(DATE, SYSUTCDATETIME())),
		   CONVERT(TIME(0), DATEADD(MINUTE, (ranked.Number % 8) * 30, CONVERT(DATETIME, '09:00'))),
		   CONVERT(TIME(0), DATEADD(MINUTE, 60 + (ranked.Number % 8) * 30, CONVERT(DATETIME, '09:00'))),
		   N'Video', N'Scheduled'
	FROM (
		SELECT a.ApplicationId, j.JobId, ROW_NUMBER() OVER (ORDER BY a.ApplicationId) AS Number
		FROM recruitment.Applications a
		JOIN recruitment.Candidates c ON c.CandidateId = a.CandidateId
		JOIN recruitment.Jobs j ON j.JobId = a.JobId
		WHERE c.CompanyId = @CompanyId
		  AND c.Email LIKE N'dashboard.candidate%@demo.bodhhrms.local'
		  AND a.Status = N'Interview'
	) ranked
	JOIN recruitment.InterviewRounds ir ON ir.JobId = ranked.JobId AND ir.RoundOrder = 1
	WHERE ranked.Number <= 12
	  AND NOT EXISTS (SELECT 1 FROM recruitment.Interviews i
					  WHERE i.ApplicationId = ranked.ApplicationId AND i.RoundId = ir.RoundId);

	INSERT recruitment.InterviewPanelMembers (InterviewId, InterviewerId)
	SELECT i.InterviewId, @ManagerId FROM recruitment.Interviews i
	JOIN recruitment.Applications a ON a.ApplicationId = i.ApplicationId
	JOIN recruitment.Candidates c ON c.CandidateId = a.CandidateId
	WHERE c.CompanyId = @CompanyId AND c.Email LIKE N'dashboard.candidate%@demo.bodhhrms.local'
	  AND NOT EXISTS (SELECT 1 FROM recruitment.InterviewPanelMembers pm
					  WHERE pm.InterviewId = i.InterviewId AND pm.InterviewerId = @ManagerId);

	IF NOT EXISTS (SELECT 1 FROM recruitment.Assessments
				   WHERE AssessmentName = N'Demo Technical Screening' AND AssessmentType = N'Technical')
		INSERT recruitment.Assessments (AssessmentName, AssessmentType)
		VALUES (N'Demo Technical Screening', N'Technical');
	SELECT @AssessmentId = AssessmentId FROM recruitment.Assessments
	WHERE AssessmentName = N'Demo Technical Screening' AND AssessmentType = N'Technical';

	IF NOT EXISTS (SELECT 1 FROM recruitment.AssessmentQuestions WHERE AssessmentId = @AssessmentId)
		INSERT recruitment.AssessmentQuestions (AssessmentId, QuestionText)
		VALUES (@AssessmentId, N'How would you improve the performance of a slow SQL query?');

	INSERT recruitment.CandidateAssessments (ApplicationId, AssessmentId, Status)
	SELECT a.ApplicationId, @AssessmentId, N'Completed'
	FROM recruitment.Applications a
	JOIN recruitment.Candidates c ON c.CandidateId = a.CandidateId
	WHERE c.CompanyId = @CompanyId AND c.Email LIKE N'dashboard.candidate%@demo.bodhhrms.local'
	  AND a.Status IN (N'Interview', N'Offer', N'Hired')
	  AND NOT EXISTS (SELECT 1 FROM recruitment.CandidateAssessments ca
					  WHERE ca.ApplicationId = a.ApplicationId AND ca.AssessmentId = @AssessmentId);

	INSERT recruitment.AssessmentResults (CandidateAssessmentId, Score, Result, CompletedAtUtc)
	SELECT ca.CandidateAssessmentId, 85, N'Passed', SYSUTCDATETIME()
	FROM recruitment.CandidateAssessments ca
	JOIN recruitment.Applications a ON a.ApplicationId = ca.ApplicationId
	JOIN recruitment.Candidates c ON c.CandidateId = a.CandidateId
	WHERE c.CompanyId = @CompanyId AND ca.AssessmentId = @AssessmentId
	  AND NOT EXISTS (SELECT 1 FROM recruitment.AssessmentResults ar
					  WHERE ar.CandidateAssessmentId = ca.CandidateAssessmentId);

	INSERT recruitment.Offers (ApplicationId, OfferedCTC, CurrencyCode, JoiningDate, Status)
	SELECT ranked.ApplicationId, 2400000, 'INR', DATEADD(DAY, 30, CONVERT(DATE, SYSUTCDATETIME())), N'PendingApproval'
	FROM (
		SELECT a.ApplicationId, ROW_NUMBER() OVER (ORDER BY a.ApplicationId) AS Number
		FROM recruitment.Applications a
		JOIN recruitment.Candidates c ON c.CandidateId = a.CandidateId
		WHERE c.CompanyId = @CompanyId AND c.Email LIKE N'dashboard.candidate%@demo.bodhhrms.local'
		  AND a.Status = N'Offer'
	) ranked
	WHERE ranked.Number <= 5
	  AND NOT EXISTS (SELECT 1 FROM recruitment.Offers o WHERE o.ApplicationId = ranked.ApplicationId);

	INSERT recruitment.OfferApprovals (OfferId, ApproverId, Status, Comments)
	SELECT o.OfferId, @ManagerId, N'Pending', N'Awaiting demo approval.'
	FROM recruitment.Offers o
	JOIN recruitment.Applications a ON a.ApplicationId = o.ApplicationId
	JOIN recruitment.Candidates c ON c.CandidateId = a.CandidateId
	WHERE c.CompanyId = @CompanyId AND c.Email LIKE N'dashboard.candidate%@demo.bodhhrms.local'
	  AND o.Status = N'PendingApproval'
	  AND NOT EXISTS (SELECT 1 FROM recruitment.OfferApprovals oa
					  WHERE oa.OfferId = o.OfferId AND oa.ApproverId = @ManagerId);

	INSERT recruitment.OfferHistory (OfferId, OldStatus, NewStatus)
	SELECT o.OfferId, N'Draft', N'PendingApproval'
	FROM recruitment.Offers o
	JOIN recruitment.Applications a ON a.ApplicationId = o.ApplicationId
	JOIN recruitment.Candidates c ON c.CandidateId = a.CandidateId
	WHERE c.CompanyId = @CompanyId AND c.Email LIKE N'dashboard.candidate%@demo.bodhhrms.local'
	  AND o.Status = N'PendingApproval'
	  AND NOT EXISTS (SELECT 1 FROM recruitment.OfferHistory oh
					  WHERE oh.OfferId = o.OfferId AND oh.NewStatus = N'PendingApproval');

	INSERT recruitment.OfferComponents (OfferId, ComponentName, Amount)
	SELECT o.OfferId, N'Annual Base Salary', 2400000
	FROM recruitment.Offers o
	JOIN recruitment.Applications a ON a.ApplicationId = o.ApplicationId
	JOIN recruitment.Candidates c ON c.CandidateId = a.CandidateId
	WHERE c.CompanyId = @CompanyId AND c.Email LIKE N'dashboard.candidate%@demo.bodhhrms.local'
	  AND o.Status = N'PendingApproval'
	  AND NOT EXISTS (SELECT 1 FROM recruitment.OfferComponents oc
					  WHERE oc.OfferId = o.OfferId AND oc.ComponentName = N'Annual Base Salary');

	INSERT recruitment.Onboarding (CandidateId, ApplicationId, JoiningDate, Status)
	SELECT a.CandidateId, a.ApplicationId,
		   DATEADD(DAY, 45, CONVERT(DATE, SYSUTCDATETIME())), N'InProgress'
	FROM recruitment.Applications a
	JOIN recruitment.Candidates c ON c.CandidateId = a.CandidateId
	WHERE c.CompanyId = @CompanyId AND c.Email LIKE N'dashboard.candidate%@demo.bodhhrms.local'
	  AND a.Status = N'Hired'
	  AND NOT EXISTS (SELECT 1 FROM recruitment.Onboarding ob WHERE ob.ApplicationId = a.ApplicationId);

	IF NOT EXISTS (SELECT 1 FROM recruitment.OnboardingTasks WHERE TaskName = N'Complete identity verification')
		INSERT recruitment.OnboardingTasks (TaskName, IsMandatory)
		VALUES (N'Complete identity verification', 1);
	IF NOT EXISTS (SELECT 1 FROM recruitment.OnboardingTasks WHERE TaskName = N'Submit signed offer letter')
		INSERT recruitment.OnboardingTasks (TaskName, IsMandatory)
		VALUES (N'Submit signed offer letter', 1);

	INSERT recruitment.OnboardingTaskAssignments (OnboardingId, TaskId, AssignedTo, Status)
	SELECT ob.OnboardingId, t.TaskId, @RecruiterId, N'Pending'
	FROM recruitment.Onboarding ob
	JOIN recruitment.Candidates c ON c.CandidateId = ob.CandidateId
	CROSS JOIN recruitment.OnboardingTasks t
	WHERE c.CompanyId = @CompanyId AND c.Email LIKE N'dashboard.candidate%@demo.bodhhrms.local'
	  AND t.TaskName IN (N'Complete identity verification', N'Submit signed offer letter')
	  AND NOT EXISTS (SELECT 1 FROM recruitment.OnboardingTaskAssignments ota
					  WHERE ota.OnboardingId = ob.OnboardingId AND ota.TaskId = t.TaskId);

	COMMIT TRANSACTION;

	-- Dashboard-oriented counts for this demo company.
	SELECT @CompanyId AS DemoCompanyId,
		   (SELECT COUNT(*) FROM recruitment.Jobs j
			JOIN recruitment.JobRequisitions r ON r.RequisitionId = j.RequisitionId
			WHERE r.CompanyId = @CompanyId AND j.Status = N'Open') AS OpenPositions,
		   (SELECT COUNT(*) FROM recruitment.Candidates c
			WHERE c.CompanyId = @CompanyId AND c.Email LIKE N'dashboard.candidate%@demo.bodhhrms.local') AS DemoCandidates,
		   (SELECT COUNT(*) FROM recruitment.Interviews i
			JOIN recruitment.Applications a ON a.ApplicationId = i.ApplicationId
			JOIN recruitment.Candidates c ON c.CandidateId = a.CandidateId
			WHERE c.CompanyId = @CompanyId AND i.Status = N'Scheduled'
			  AND i.InterviewDateUtc >= CONVERT(DATE, SYSUTCDATETIME())
			  AND i.InterviewDateUtc < DATEADD(DAY, 7, CONVERT(DATE, SYSUTCDATETIME()))) AS InterviewsNext7Days,
		   (SELECT COUNT(*) FROM recruitment.Offers o
			JOIN recruitment.Applications a ON a.ApplicationId = o.ApplicationId
			JOIN recruitment.Candidates c ON c.CandidateId = a.CandidateId
			WHERE c.CompanyId = @CompanyId AND o.Status = N'PendingApproval') AS OffersAwaitingApproval;
END TRY
BEGIN CATCH
	IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
	THROW;
END CATCH;
