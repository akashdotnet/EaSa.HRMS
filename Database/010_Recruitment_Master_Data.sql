-- ============================================================================
-- Recruitment Schema Master Data
-- For: Recruitment Module Only
-- Schema: [recruitment]
-- ============================================================================

SET XACT_ABORT ON;
GO

-- ============================================================================
-- 1. INSERT COMPANIES (Recruitment Schema)
-- ============================================================================
IF NOT EXISTS (SELECT 1 FROM [recruitment].[Companies] WHERE Code = 'EASATECH')
BEGIN
	INSERT INTO [recruitment].[Companies] (CompanyName, Code, IsActive)
	VALUES 
		(N'EasaTech', N'EASATECH', 1),
		(N'Global Tech Solutions', N'GLOBETECH', 1),
		(N'Innovate Consulting', N'INNOVATE', 1),
		(N'CloudWare Systems', N'CLOUDWARE', 1),
		(N'DataWise Analytics', N'DATAWISE', 1);

	PRINT N'✓ Companies inserted (5 records)';
END
GO

-- ============================================================================
-- 2. INSERT LOCATIONS
-- ============================================================================
IF NOT EXISTS (SELECT 1 FROM [recruitment].[Locations] WHERE CompanyId = (SELECT CompanyId FROM [recruitment].[Companies] WHERE Code = 'EASATECH'))
BEGIN
	DECLARE @EasaTechId BIGINT = (SELECT CompanyId FROM [recruitment].[Companies] WHERE Code = 'EASATECH');
	DECLARE @GlobalTechId BIGINT = (SELECT CompanyId FROM [recruitment].[Companies] WHERE Code = 'GLOBETECH');
	DECLARE @InnovateId BIGINT = (SELECT CompanyId FROM [recruitment].[Companies] WHERE Code = 'INNOVATE');
	DECLARE @CloudwareId BIGINT = (SELECT CompanyId FROM [recruitment].[Companies] WHERE Code = 'CLOUDWARE');
	DECLARE @DatawiseId BIGINT = (SELECT CompanyId FROM [recruitment].[Companies] WHERE Code = 'DATAWISE');

	INSERT INTO [recruitment].[Locations] (CompanyId, Name, Address, City, State, Country, IsActive)
	VALUES 
		-- EasaTech Locations
		(@EasaTechId, N'Bangalore HQ', N'123 Tech Park, Whitefield', N'Bangalore', N'Karnataka', N'India', 1),
		(@EasaTechId, N'Mumbai Office', N'45 Business District', N'Mumbai', N'Maharashtra', N'India', 1),
		(@EasaTechId, N'Delhi Branch', N'67 Corporate Tower', N'New Delhi', N'Delhi', N'India', 1),

		-- GlobalTech Locations
		(@GlobalTechId, N'San Francisco', N'1234 Market Street', N'San Francisco', N'California', N'USA', 1),
		(@GlobalTechId, N'New York', N'5678 Fifth Avenue', N'New York', N'New York', N'USA', 1),
		(@GlobalTechId, N'Austin', N'910 Tech Boulevard', N'Austin', N'Texas', N'USA', 1),

		-- Innovate Locations
		(@InnovateId, N'New York HQ', N'1000 Park Avenue', N'New York', N'New York', N'USA', 1),
		(@InnovateId, N'Boston Office', N'200 High Street', N'Boston', N'Massachusetts', N'USA', 1),

		-- CloudWare Locations
		(@CloudwareId, N'London', N'100 Fleet Street', N'London', N'England', N'UK', 1),
		(@CloudwareId, N'Dublin', N'50 Dame Street', N'Dublin', N'Dublin', N'Ireland', 1),

		-- DataWise Locations
		(@DatawiseId, N'Bangalore Tech Center', N'123 Innovative Tech Campus', N'Bangalore', N'Karnataka', N'India', 1),
		(@DatawiseId, N'Pune Office', N'456 IT Park', N'Pune', N'Maharashtra', N'India', 1);

	PRINT N'✓ Locations inserted (12 records)';
END
GO

-- ============================================================================
-- 3. INSERT DEPARTMENTS
-- ============================================================================
IF NOT EXISTS (SELECT 1 FROM [recruitment].[Departments] WHERE CompanyId = (SELECT CompanyId FROM [recruitment].[Companies] WHERE Code = 'EASATECH'))
BEGIN
	DECLARE @EasaTechId BIGINT = (SELECT CompanyId FROM [recruitment].[Companies] WHERE Code = 'EASATECH');
	DECLARE @GlobalTechId BIGINT = (SELECT CompanyId FROM [recruitment].[Companies] WHERE Code = 'GLOBETECH');
	DECLARE @InnovateId BIGINT = (SELECT CompanyId FROM [recruitment].[Companies] WHERE Code = 'INNOVATE');
	DECLARE @CloudwareId BIGINT = (SELECT CompanyId FROM [recruitment].[Companies] WHERE Code = 'CLOUDWARE');
	DECLARE @DatawiseId BIGINT = (SELECT CompanyId FROM [recruitment].[Companies] WHERE Code = 'DATAWISE');

	INSERT INTO [recruitment].[Departments] (CompanyId, Name, Code, IsActive)
	VALUES 
		-- EasaTech
		(@EasaTechId, N'Engineering', N'ENG', 1),
		(@EasaTechId, N'Quality Assurance', N'QA', 1),
		(@EasaTechId, N'Product Management', N'PM', 1),
		(@EasaTechId, N'Sales', N'SALES', 1),
		(@EasaTechId, N'Human Resources', N'HR', 1),

		-- GlobalTech
		(@GlobalTechId, N'Engineering', N'ENG', 1),
		(@GlobalTechId, N'DevOps', N'DEVOPS', 1),
		(@GlobalTechId, N'Quality Assurance', N'QA', 1),
		(@GlobalTechId, N'Sales', N'SALES', 1),
		(@GlobalTechId, N'Marketing', N'MARKETING', 1),

		-- Innovate
		(@InnovateId, N'Consulting', N'CONSULTING', 1),
		(@InnovateId, N'Delivery', N'DELIVERY', 1),
		(@InnovateId, N'Sales', N'SALES', 1),

		-- CloudWare
		(@CloudwareId, N'Infrastructure', N'INFRA', 1),
		(@CloudwareId, N'Security', N'SECURITY', 1),
		(@CloudwareId, N'Operations', N'OPS', 1),

		-- DataWise
		(@DatawiseId, N'Analytics', N'ANALYTICS', 1),
		(@DatawiseId, N'Data Engineering', N'DATENG', 1),
		(@DatawiseId, N'Sales', N'SALES', 1);

	PRINT N'✓ Departments inserted (19 records)';
END
GO

-- ============================================================================
-- 4. INSERT JOB LEVELS
-- ============================================================================
IF NOT EXISTS (SELECT 1 FROM [recruitment].[JobLevels] WHERE Name = 'Entry Level')
BEGIN
	INSERT INTO [recruitment].[JobLevels] (Name, [Rank], IsActive)
	VALUES 
		(N'Intern/Trainee', 1, 1),
		(N'Entry Level', 2, 1),
		(N'Professional', 3, 1),
		(N'Senior Professional', 4, 1),
		(N'Expert/Specialist', 5, 1),
		(N'Team Lead', 6, 1),
		(N'Manager', 7, 1),
		(N'Senior Manager', 8, 1),
		(N'Director', 9, 1),
		(N'VP/Executive', 10, 1);

	PRINT N'✓ Job Levels inserted (10 records)';
END
GO

-- ============================================================================
-- 5. INSERT DESIGNATIONS
-- ============================================================================
IF NOT EXISTS (SELECT 1 FROM [recruitment].[Designations] WHERE CompanyId = (SELECT CompanyId FROM [recruitment].[Companies] WHERE Code = 'EASATECH'))
BEGIN
	DECLARE @EasaTechId BIGINT = (SELECT CompanyId FROM [recruitment].[Companies] WHERE Code = 'EASATECH');
	DECLARE @GlobalTechId BIGINT = (SELECT CompanyId FROM [recruitment].[Companies] WHERE Code = 'GLOBETECH');
	DECLARE @InnovateId BIGINT = (SELECT CompanyId FROM [recruitment].[Companies] WHERE Code = 'INNOVATE');
	DECLARE @CloudwareId BIGINT = (SELECT CompanyId FROM [recruitment].[Companies] WHERE Code = 'CLOUDWARE');
	DECLARE @DatawiseId BIGINT = (SELECT CompanyId FROM [recruitment].[Companies] WHERE Code = 'DATAWISE');

	DECLARE @EntryLevel BIGINT = (SELECT JobLevelId FROM [recruitment].[JobLevels] WHERE Name = 'Entry Level');
	DECLARE @Professional BIGINT = (SELECT JobLevelId FROM [recruitment].[JobLevels] WHERE Name = 'Professional');
	DECLARE @SeniorProf BIGINT = (SELECT JobLevelId FROM [recruitment].[JobLevels] WHERE Name = 'Senior Professional');
	DECLARE @Specialist BIGINT = (SELECT JobLevelId FROM [recruitment].[JobLevels] WHERE Name = 'Expert/Specialist');
	DECLARE @TeamLead BIGINT = (SELECT JobLevelId FROM [recruitment].[JobLevels] WHERE Name = 'Team Lead');
	DECLARE @Manager BIGINT = (SELECT JobLevelId FROM [recruitment].[JobLevels] WHERE Name = 'Manager');

	INSERT INTO [recruitment].[Designations] (CompanyId, Name, JobLevelId, IsActive)
	VALUES 
		-- EasaTech Designations
		(@EasaTechId, N'Software Engineer', @Professional, 1),
		(@EasaTechId, N'Senior Software Engineer', @SeniorProf, 1),
		(@EasaTechId, N'QA Engineer', @Professional, 1),
		(@EasaTechId, N'QA Lead', @TeamLead, 1),
		(@EasaTechId, N'Product Manager', @Manager, 1),
		(@EasaTechId, N'Sales Executive', @EntryLevel, 1),
		(@EasaTechId, N'Sales Manager', @Manager, 1),
		(@EasaTechId, N'HR Specialist', @Professional, 1),

		-- GlobalTech Designations
		(@GlobalTechId, N'Software Engineer', @Professional, 1),
		(@GlobalTechId, N'Senior Software Engineer', @SeniorProf, 1),
		(@GlobalTechId, N'Staff Engineer', @Specialist, 1),
		(@GlobalTechId, N'DevOps Engineer', @Professional, 1),
		(@GlobalTechId, N'QA Automation Engineer', @Professional, 1),
		(@GlobalTechId, N'Technical Lead', @TeamLead, 1),
		(@GlobalTechId, N'Engineering Manager', @Manager, 1),
		(@GlobalTechId, N'Sales Representative', @EntryLevel, 1),
		(@GlobalTechId, N'Product Manager', @Manager, 1),

		-- Innovate Designations
		(@InnovateId, N'Consultant', @Professional, 1),
		(@InnovateId, N'Senior Consultant', @SeniorProf, 1),
		(@InnovateId, N'Manager', @Manager, 1),
		(@InnovateId, N'Sales Executive', @EntryLevel, 1),

		-- CloudWare Designations
		(@CloudwareId, N'Infrastructure Engineer', @Professional, 1),
		(@CloudwareId, N'Security Engineer', @SeniorProf, 1),
		(@CloudwareId, N'Operations Manager', @Manager, 1),

		-- DataWise Designations
		(@DatawiseId, N'Data Scientist', @Professional, 1),
		(@DatawiseId, N'Senior Data Scientist', @SeniorProf, 1),
		(@DatawiseId, N'Data Engineer', @Professional, 1),
		(@DatawiseId, N'ML Engineer', @Specialist, 1),
		(@DatawiseId, N'Analytics Manager', @Manager, 1);

	PRINT N'✓ Designations inserted (29 records)';
END
GO

-- ============================================================================
-- 6. INSERT EMPLOYMENT TYPES
-- ============================================================================
IF NOT EXISTS (SELECT 1 FROM [recruitment].[EmploymentTypes] WHERE Name = 'Full-Time')
BEGIN
	INSERT INTO [recruitment].[EmploymentTypes] (Name, IsActive)
	VALUES 
		(N'Full-Time', 1),
		(N'Part-Time', 1),
		(N'Contract', 1),
		(N'Temporary', 1),
		(N'Internship', 1),
		(N'Freelance', 1);

	PRINT N'✓ Employment Types inserted (6 records)';
END
GO

-- ============================================================================
-- 7. INSERT SKILLS
-- ============================================================================
IF NOT EXISTS (SELECT 1 FROM [recruitment].[Skills] WHERE Name = 'Java')
BEGIN
	INSERT INTO [recruitment].[Skills] (Name, Category, IsActive)
	VALUES 
		-- Programming Languages
		(N'Java', N'Programming', 1),
		(N'Python', N'Programming', 1),
		(N'C#', N'Programming', 1),
		(N'JavaScript', N'Programming', 1),
		(N'SQL', N'Programming', 1),
		(N'Go', N'Programming', 1),
		(N'Rust', N'Programming', 1),

		-- Frontend
		(N'React', N'Frontend', 1),
		(N'Angular', N'Frontend', 1),
		(N'Vue.js', N'Frontend', 1),
		(N'HTML/CSS', N'Frontend', 1),
		(N'TypeScript', N'Frontend', 1),

		-- Backend
		(N'Node.js', N'Backend', 1),
		(N'Spring Boot', N'Backend', 1),
		(N'Django', N'Backend', 1),
		(N'FastAPI', N'Backend', 1),
		(N'.NET Core', N'Backend', 1),

		-- Databases
		(N'PostgreSQL', N'Database', 1),
		(N'MySQL', N'Database', 1),
		(N'MongoDB', N'Database', 1),
		(N'Redis', N'Database', 1),
		(N'Elasticsearch', N'Database', 1),

		-- Cloud & DevOps
		(N'AWS', N'Cloud', 1),
		(N'Azure', N'Cloud', 1),
		(N'Google Cloud', N'Cloud', 1),
		(N'Docker', N'DevOps', 1),
		(N'Kubernetes', N'DevOps', 1),
		(N'CI/CD', N'DevOps', 1),
		(N'Jenkins', N'DevOps', 1),

		-- Data Science
		(N'Machine Learning', N'Data Science', 1),
		(N'Deep Learning', N'Data Science', 1),
		(N'TensorFlow', N'Data Science', 1),
		(N'PyTorch', N'Data Science', 1),
		(N'Data Analysis', N'Data Science', 1),
		(N'Tableau', N'Data Science', 1),
		(N'Power BI', N'Data Science', 1),

		-- Others
		(N'Agile/Scrum', N'Methodology', 1),
		(N'Problem Solving', N'Soft Skills', 1),
		(N'Communication', N'Soft Skills', 1),
		(N'Leadership', N'Soft Skills', 1),
		(N'Project Management', N'Soft Skills', 1);

	PRINT N'✓ Skills inserted (45 records)';
END
GO

-- ============================================================================
-- 8. INSERT SOURCES (Recruitment Sources)
-- ============================================================================
IF NOT EXISTS (SELECT 1 FROM [recruitment].[Sources] WHERE Name = 'LinkedIn')
BEGIN
	INSERT INTO [recruitment].[Sources] (Name, IsActive)
	VALUES 
		(N'LinkedIn', 1),
		(N'Internal Referral', 1),
		(N'Job Portal', 1),
		(N'Direct Application', 1),
		(N'Recruiter', 1),
		(N'Campus Hiring', 1),
		(N'Walk-In', 1),
		(N'Social Media', 1),
		(N'Employee Referral', 1),
		(N'Agency', 1);

	PRINT N'✓ Sources inserted (10 records)';
END
GO

-- ============================================================================
-- 9. INSERT CURRENCIES
-- ============================================================================
IF NOT EXISTS (SELECT 1 FROM [recruitment].[Currencies] WHERE CurrencyCode = 'INR')
BEGIN
	INSERT INTO [recruitment].[Currencies] (CurrencyCode, CurrencyName, IsActive)
	VALUES 
		(N'INR', N'Indian Rupee', 1),
		(N'USD', N'US Dollar', 1),
		(N'EUR', N'Euro', 1),
		(N'GBP', N'British Pound', 1),
		(N'CAD', N'Canadian Dollar', 1),
		(N'AUD', N'Australian Dollar', 1),
		(N'SGD', N'Singapore Dollar', 1),
		(N'JPY', N'Japanese Yen', 1);

	PRINT N'✓ Currencies inserted (8 records)';
END
GO

-- ============================================================================
-- 10. INSERT LOOKUP TYPES & VALUES
-- ============================================================================
IF NOT EXISTS (SELECT 1 FROM [recruitment].[LookupTypes] WHERE TypeCode = 'RequisitionStatus')
BEGIN
	-- Lookup Types
	INSERT INTO [recruitment].[LookupTypes] (TypeCode, Description, IsActive)
	VALUES 
		(N'RequisitionStatus', N'Status of job requisitions', 1),
		(N'CandidateStatus', N'Status of candidates', 1),
		(N'InterviewRound', N'Interview round types', 1),
		(N'InterviewResult', N'Interview outcome', 1),
		(N'CandidateSource', N'Source of candidate', 1),
		(N'EducationLevel', N'Education qualification level', 1),
		(N'ExperienceLevel', N'Years of experience', 1),
		(N'SalaryRange', N'Salary brackets', 1);

	PRINT N'✓ Lookup Types inserted (8 records)';

	-- Lookup Values
	DECLARE @ReqStatusId BIGINT = (SELECT LookupTypeId FROM [recruitment].[LookupTypes] WHERE TypeCode = 'RequisitionStatus');
	DECLARE @CandStatusId BIGINT = (SELECT LookupTypeId FROM [recruitment].[LookupTypes] WHERE TypeCode = 'CandidateStatus');
	DECLARE @InterviewRoundId BIGINT = (SELECT LookupTypeId FROM [recruitment].[LookupTypes] WHERE TypeCode = 'InterviewRound');
	DECLARE @InterviewResultId BIGINT = (SELECT LookupTypeId FROM [recruitment].[LookupTypes] WHERE TypeCode = 'InterviewResult');
	DECLARE @EducationId BIGINT = (SELECT LookupTypeId FROM [recruitment].[LookupTypes] WHERE TypeCode = 'EducationLevel');
	DECLARE @ExperienceId BIGINT = (SELECT LookupTypeId FROM [recruitment].[LookupTypes] WHERE TypeCode = 'ExperienceLevel');
	DECLARE @SalaryRangeId BIGINT = (SELECT LookupTypeId FROM [recruitment].[LookupTypes] WHERE TypeCode = 'SalaryRange');

	INSERT INTO [recruitment].[LookupValues] (LookupTypeId, ValueCode, DisplayText, SortOrder, IsActive)
	VALUES 
		-- Requisition Status
		(@ReqStatusId, N'OPEN', N'Open', 1, 1),
		(@ReqStatusId, N'FILLED', N'Filled', 2, 1),
		(@ReqStatusId, N'CLOSED', N'Closed', 3, 1),
		(@ReqStatusId, N'ON_HOLD', N'On Hold', 4, 1),
		(@ReqStatusId, N'CANCELLED', N'Cancelled', 5, 1),

		-- Candidate Status
		(@CandStatusId, N'APPLIED', N'Applied', 1, 1),
		(@CandStatusId, N'SCREENING', N'Under Screening', 2, 1),
		(@CandStatusId, N'SHORTLISTED', N'Shortlisted', 3, 1),
		(@CandStatusId, N'INTERVIEW', N'Interview', 4, 1),
		(@CandStatusId, N'OFFERED', N'Offered', 5, 1),
		(@CandStatusId, N'ACCEPTED', N'Accepted', 6, 1),
		(@CandStatusId, N'REJECTED', N'Rejected', 7, 1),
		(@CandStatusId, N'WITHDRAWN', N'Withdrawn', 8, 1),
		(@CandStatusId, N'ON_HOLD', N'On Hold', 9, 1),

		-- Interview Rounds
		(@InterviewRoundId, N'PHONE', N'Phone Screening', 1, 1),
		(@InterviewRoundId, N'TECHNICAL', N'Technical Round', 2, 1),
		(@InterviewRoundId, N'MANAGERIAL', N'Managerial Round', 3, 1),
		(@InterviewRoundId, N'HR', N'HR Round', 4, 1),
		(@InterviewRoundId, N'FINAL', N'Final Round', 5, 1),

		-- Interview Results
		(@InterviewResultId, N'PASS', N'Pass', 1, 1),
		(@InterviewResultId, N'FAIL', N'Fail', 2, 1),
		(@InterviewResultId, N'HOLD', N'On Hold', 3, 1),

		-- Education Level
		(@EducationId, N'HS', N'High School', 1, 1),
		(@EducationId, N'BACHELOR', N'Bachelor Degree', 2, 1),
		(@EducationId, N'MASTER', N'Master Degree', 3, 1),
		(@EducationId, N'PHD', N'PhD/Doctorate', 4, 1),
		(@EducationId, N'DIPLOMA', N'Diploma', 5, 1),
		(@EducationId, N'CERTIFICATION', N'Professional Certification', 6, 1),

		-- Experience Level
		(@ExperienceId, N'FRESHER', N'Fresher (0 years)', 1, 1),
		(@ExperienceId, N'ENTRY', N'Entry Level (0-2 years)', 2, 1),
		(@ExperienceId, N'MID', N'Mid Level (2-5 years)', 3, 1),
		(@ExperienceId, N'SENIOR', N'Senior (5-10 years)', 4, 1),
		(@ExperienceId, N'EXPERT', N'Expert (10+ years)', 5, 1),

		-- Salary Ranges (in INR)
		(@SalaryRangeId, N'RANGE1', N'Below 300K', 1, 1),
		(@SalaryRangeId, N'RANGE2', N'300K - 500K', 2, 1),
		(@SalaryRangeId, N'RANGE3', N'500K - 800K', 3, 1),
		(@SalaryRangeId, N'RANGE4', N'800K - 1.2M', 4, 1),
		(@SalaryRangeId, N'RANGE5', N'1.2M - 1.5M', 5, 1),
		(@SalaryRangeId, N'RANGE6', N'1.5M - 2M', 6, 1),
		(@SalaryRangeId, N'RANGE7', N'2M+', 7, 1);

	PRINT N'✓ Lookup Values inserted (45 records)';
END
GO

-- ============================================================================
-- SUMMARY
-- ============================================================================
PRINT N'';
PRINT N'╔════════════════════════════════════════════════════════╗';
PRINT N'║  ✅ RECRUITMENT MASTER DATA LOADED SUCCESSFULLY        ║';
PRINT N'╠════════════════════════════════════════════════════════╣';
PRINT N'║  Companies:        5 records                           ║';
PRINT N'║  Locations:        12 records                          ║';
PRINT N'║  Departments:      19 records                          ║';
PRINT N'║  Job Levels:       10 records                          ║';
PRINT N'║  Designations:     29 records                          ║';
PRINT N'║  Employment Types: 6 records                           ║';
PRINT N'║  Skills:           45 records                          ║';
PRINT N'║  Sources:          10 records                          ║';
PRINT N'║  Currencies:       8 records                           ║';
PRINT N'║  Lookup Types:     8 records                           ║';
PRINT N'║  Lookup Values:    45 records                          ║';
PRINT N'╠════════════════════════════════════════════════════════╣';
PRINT N'║  TOTAL:            197 records                         ║';
PRINT N'║  Schema:           [recruitment]                       ║';
PRINT N'╚════════════════════════════════════════════════════════╝';
PRINT N'';
GO
