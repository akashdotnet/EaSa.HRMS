-- Extended Master Mock Data - Part 2
-- Additional Departments, Designations & Job Levels
-- Run this AFTER 010_Extended_Master_Data_Part1.sql

SET XACT_ABORT ON;
GO

-- ============================================================================
-- 1. Insert Additional Departments for GLOBETECH
-- ============================================================================
IF NOT EXISTS (SELECT 1 FROM dbo.Departments WHERE CompanyId = (SELECT CompanyId FROM dbo.Companies WHERE CompanyCode = 'GLOBETECH') AND DepartmentCode = 'AI')
BEGIN
	DECLARE @CompanyId INT = (SELECT CompanyId FROM dbo.Companies WHERE CompanyCode = 'GLOBETECH');

	INSERT INTO dbo.Departments (CompanyId, ParentDepartmentId, DepartmentCode, DepartmentName, IsActive)
	VALUES 
		(@CompanyId, NULL, N'AI', N'AI & Machine Learning', 1),
		(@CompanyId, NULL, N'BLOCKCHAIN', N'Blockchain Engineering', 1),
		(@CompanyId, NULL, N'DEVOPS', N'DevOps & Cloud', 1),
		(@CompanyId, NULL, N'SECURITY', N'Security & Infrastructure', 1),
		(@CompanyId, NULL, N'QA', N'Quality Assurance', 1),
		(@CompanyId, NULL, N'PRODUCT', N'Product Management', 1),
		(@CompanyId, NULL, N'DESIGN', N'UX/UI Design', 1),
		(@CompanyId, NULL, N'SALES', N'Sales & Business Development', 1),
		(@CompanyId, NULL, N'MARKETING', N'Marketing & Communications', 1),
		(@CompanyId, NULL, N'HR', N'Human Resources', 1);
END
GO

-- ============================================================================
-- 2. Insert Additional Departments for INNOVATE
-- ============================================================================
IF NOT EXISTS (SELECT 1 FROM dbo.Departments WHERE CompanyId = (SELECT CompanyId FROM dbo.Companies WHERE CompanyCode = 'INNOVATE') AND DepartmentCode = 'STRATEGY')
BEGIN
	DECLARE @CompanyId INT = (SELECT CompanyId FROM dbo.Companies WHERE CompanyCode = 'INNOVATE');

	INSERT INTO dbo.Departments (CompanyId, ParentDepartmentId, DepartmentCode, DepartmentName, IsActive)
	VALUES 
		(@CompanyId, NULL, N'STRATEGY', N'Strategic Planning', 1),
		(@CompanyId, NULL, N'CONSULTING', N'Consulting Services', 1),
		(@CompanyId, NULL, N'OPERATIONS', N'Operations & Delivery', 1),
		(@CompanyId, NULL, N'FINANCE', N'Finance & Accounting', 1),
		(@CompanyId, NULL, N'ADMIN', N'Administration', 1);
END
GO

-- ============================================================================
-- 3. Insert Job Grades
-- ============================================================================
IF NOT EXISTS (SELECT 1 FROM dbo.Grades WHERE GradeCode = 'INTERN')
BEGIN
	DECLARE @EasaTechId INT = (SELECT CompanyId FROM dbo.Companies WHERE CompanyCode = 'EASATECH');
	DECLARE @GlobalTechId INT = (SELECT CompanyId FROM dbo.Companies WHERE CompanyCode = 'GLOBETECH');
	DECLARE @InnovateId INT = (SELECT CompanyId FROM dbo.Companies WHERE CompanyCode = 'INNOVATE');

	INSERT INTO dbo.Grades (CompanyId, GradeCode, GradeName, SalaryMin, SalaryMax, BenefitsLevel, IsActive)
	VALUES 
		(@EasaTechId, N'INTERN', N'Intern', 150000, 250000, N'Basic', 1),
		(@EasaTechId, N'JUNIOR', N'Junior', 400000, 600000, N'Standard', 1),
		(@EasaTechId, N'SENIOR', N'Senior', 800000, 1200000, N'Premium', 1),
		(@EasaTechId, N'LEAD', N'Team Lead', 1200000, 1600000, N'Premium', 1),
		(@EasaTechId, N'MANAGER', N'Manager', 1600000, 2200000, N'Executive', 1),
		(@EasaTechId, N'SENIORMANAGER', N'Senior Manager', 2200000, 3000000, N'Executive', 1),

		(@GlobalTechId, N'INTERN', N'Intern', 150000, 250000, N'Basic', 1),
		(@GlobalTechId, N'JUNIOR', N'Junior Developer', 450000, 650000, N'Standard', 1),
		(@GlobalTechId, N'SENIOR', N'Senior Developer', 900000, 1300000, N'Premium', 1),
		(@GlobalTechId, N'PRINCIPAL', N'Principal Engineer', 1500000, 2500000, N'Executive', 1),

		(@InnovateId, N'CONSULTANT', N'Consultant', 600000, 900000, N'Standard', 1),
		(@InnovateId, N'SENIORCONS', N'Senior Consultant', 1000000, 1500000, N'Premium', 1),
		(@InnovateId, N'PARTNER', N'Partner', 2000000, 5000000, N'Executive', 1);
END
GO

-- ============================================================================
-- 4. Insert Job Levels
-- ============================================================================
IF NOT EXISTS (SELECT 1 FROM dbo.JobLevels WHERE JobLevelCode = 'L0')
BEGIN
	DECLARE @EasaTechId INT = (SELECT CompanyId FROM dbo.Companies WHERE CompanyCode = 'EASATECH');

	INSERT INTO dbo.JobLevels (CompanyId, JobLevelCode, JobLevelName, HierarchyLevel, IsActive)
	VALUES 
		(@EasaTechId, N'L0', N'Intern/Trainee', 0, 1),
		(@EasaTechId, N'L1', N'Entry Level', 1, 1),
		(@EasaTechId, N'L2', N'Professional', 2, 1),
		(@EasaTechId, N'L3', N'Senior Professional', 3, 1),
		(@EasaTechId, N'L4', N'Expert/Specialist', 4, 1),
		(@EasaTechId, N'L5', N'Team Lead', 5, 1),
		(@EasaTechId, N'L6', N'Manager', 6, 1),
		(@EasaTechId, N'L7', N'Senior Manager', 7, 1),
		(@EasaTechId, N'L8', N'Director', 8, 1),
		(@EasaTechId, N'L9', N'VP/Executive', 9, 1),
		(@EasaTechId, N'L10', N'C-Suite', 10, 1);
END
GO

-- ============================================================================
-- 5. Insert Designations (Job Titles)
-- ============================================================================
IF NOT EXISTS (SELECT 1 FROM dbo.Designations WHERE CompanyId = (SELECT CompanyId FROM dbo.Companies WHERE CompanyCode = 'EASATECH') AND DesignationCode = 'SE')
BEGIN
	DECLARE @EasaTechId INT = (SELECT CompanyId FROM dbo.Companies WHERE CompanyCode = 'EASATECH');

	-- Technical Roles
	INSERT INTO dbo.Designations (CompanyId, DesignationCode, DesignationName, IsActive)
	VALUES 
		(@EasaTechId, N'SE', N'Software Engineer', 1),
		(@EasaTechId, N'SSE', N'Senior Software Engineer', 1),
		(@EasaTechId, N'DEVOPS', N'DevOps Engineer', 1),
		(@EasaTechId, N'QA', N'QA Engineer', 1),
		(@EasaTechId, N'DEVLEAD', N'Development Lead', 1),
		(@EasaTechId, N'TECHNICAL_ARCHITECT', N'Technical Architect', 1),
		(@EasaTechId, N'DB_ADMIN', N'Database Administrator', 1),
		(@EasaTechId, N'SECURITY_ENG', N'Security Engineer', 1),

		-- Product & Design
		(@EasaTechId, N'PM', N'Product Manager', 1),
		(@EasaTechId, N'UX_DESIGNER', N'UX/UI Designer', 1),
		(@EasaTechId, N'PRODUCT_DESIGNER', N'Product Designer', 1),

		-- Management
		(@EasaTechId, N'ENG_MANAGER', N'Engineering Manager', 1),
		(@EasaTechId, N'TECH_MANAGER', N'Technical Manager', 1),
		(@EasaTechId, N'PROGRAM_MANAGER', N'Program Manager', 1),

		-- Business
		(@EasaTechId, N'SALES_EXEC', N'Sales Executive', 1),
		(@EasaTechId, N'ACCOUNT_MANAGER', N'Account Manager', 1),
		(@EasaTechId, N'BIZ_ANALYST', N'Business Analyst', 1),
		(@EasaTechId, N'SALES_MANAGER', N'Sales Manager', 1),

		-- Support & Admin
		(@EasaTechId, N'HR_SPECIALIST', N'HR Specialist', 1),
		(@EasaTechId, N'HR_MANAGER', N'HR Manager', 1),
		(@EasaTechId, N'FINANCE_ANALYST', N'Finance Analyst', 1),
		(@EasaTechId, N'OPERATIONS_EXEC', N'Operations Executive', 1);
END
GO
