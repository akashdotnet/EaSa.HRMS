-- Mock/Test Data for HRMS Database
-- This script populates the database with sample data for testing
-- Run this AFTER 001_HRMS_Schema.sql and 003_Seed_Reference_Data.sql

SET XACT_ABORT ON;
GO

-- ============================================================================
-- 1. Insert Mock Countries
-- ============================================================================
IF NOT EXISTS (SELECT 1 FROM dbo.Countries WHERE CountryCode = 'IN')
BEGIN
    INSERT INTO dbo.Countries (CountryCode, CountryName, IsActive)
    VALUES 
        (N'IN', N'India', 1),
        (N'US', N'United States', 1),
        (N'UK', N'United Kingdom', 1),
        (N'AU', N'Australia', 1);
END
GO

-- ============================================================================
-- 2. Insert Mock States
-- ============================================================================
IF NOT EXISTS (SELECT 1 FROM dbo.States WHERE StateName = 'Maharashtra')
BEGIN
    DECLARE @IndiaId INT = (SELECT CountryId FROM dbo.Countries WHERE CountryCode = 'IN');
    DECLARE @UsaId INT = (SELECT CountryId FROM dbo.Countries WHERE CountryCode = 'US');
    
    INSERT INTO dbo.States (CountryId, StateCode, StateName, IsActive)
    VALUES 
        (@IndiaId, N'MH', N'Maharashtra', 1),
        (@IndiaId, N'TG', N'Telangana', 1),
        (@IndiaId, N'KA', N'Karnataka', 1),
        (@UsaId, N'CA', N'California', 1),
        (@UsaId, N'NY', N'New York', 1);
END
GO

-- ============================================================================
-- 3. Insert Mock Cities
-- ============================================================================
IF NOT EXISTS (SELECT 1 FROM dbo.Cities WHERE CityName = 'Pune')
BEGIN
    DECLARE @MaharashtraId INT = (SELECT StateId FROM dbo.States WHERE StateName = 'Maharashtra');
    DECLARE @TelanganaId INT = (SELECT StateId FROM dbo.States WHERE StateName = 'Telangana');
    DECLARE @KarnatakaId INT = (SELECT StateId FROM dbo.States WHERE StateName = 'Karnataka');
    
    INSERT INTO dbo.Cities (StateId, CityName, IsActive)
    VALUES 
        (@MaharashtraId, N'Pune', 1),
        (@MaharashtraId, N'Mumbai', 1),
        (@TelanganaId, N'Hyderabad', 1),
        (@KarnatakaId, N'Bangalore', 1);
END
GO

-- ============================================================================
-- 4. Insert Mock Currencies
-- ============================================================================
IF NOT EXISTS (SELECT 1 FROM dbo.Currencies WHERE CurrencyCode = 'INR')
BEGIN
    INSERT INTO dbo.Currencies (CurrencyCode, CurrencyName, Symbol, IsActive)
    VALUES 
        (N'INR', N'Indian Rupee', N'₹', 1),
        (N'USD', N'US Dollar', N'$', 1),
        (N'GBP', N'British Pound', N'£', 1),
        (N'AUD', N'Australian Dollar', N'A$', 1);
END
GO

-- ============================================================================
-- 5. Insert Mock Companies
-- ============================================================================
IF NOT EXISTS (SELECT 1 FROM dbo.Companies WHERE CompanyCode = 'EASATECH')
BEGIN
    DECLARE @IndiaId INT = (SELECT CountryId FROM dbo.Countries WHERE CountryCode = 'IN');
    DECLARE @InrId INT = (SELECT CurrencyId FROM dbo.Currencies WHERE CurrencyCode = 'INR');
    
    INSERT INTO dbo.Companies (CompanyCode, CompanyName, LegalName, RegistrationNumber, CountryId, CurrencyId, IsActive)
    VALUES 
        (N'EASATECH', N'EaSa Technologies Pvt Ltd', N'EaSa Technologies Private Limited', N'REG001', @IndiaId, @InrId, 1),
        (N'EASACONS', N'EaSa Consulting', N'EaSa Consulting Services Ltd', N'REG002', @IndiaId, @InrId, 1);
END
GO

-- ============================================================================
-- 6. Insert Mock Branches
-- ============================================================================
IF NOT EXISTS (SELECT 1 FROM dbo.Branches WHERE BranchCode = 'HQ')
BEGIN
    DECLARE @CompanyId INT = (SELECT CompanyId FROM dbo.Companies WHERE CompanyCode = 'EASATECH');
    DECLARE @IndiaId INT = (SELECT CountryId FROM dbo.Countries WHERE CountryCode = 'IN');
    DECLARE @MaharashtraId INT = (SELECT StateId FROM dbo.States WHERE StateName = 'Maharashtra');
    DECLARE @PuneId INT = (SELECT CityId FROM dbo.Cities WHERE CityName = 'Pune');
    DECLARE @KarnatakaId INT = (SELECT StateId FROM dbo.States WHERE StateName = 'Karnataka');
    DECLARE @BangaloreId INT = (SELECT CityId FROM dbo.Cities WHERE CityName = 'Bangalore');
    DECLARE @TelanganaId INT = (SELECT StateId FROM dbo.States WHERE StateName = 'Telangana');
    DECLARE @HyderabadId INT = (SELECT CityId FROM dbo.Cities WHERE CityName = 'Hyderabad');
    
    INSERT INTO dbo.Branches (CompanyId, BranchCode, BranchName, AddressLine1, AddressLine2, CountryId, StateId, CityId, PostalCode, IsActive)
    VALUES 
        (@CompanyId, N'HQ', N'Head Office', N'123 Tech Park, MG Road', N'Pune', @IndiaId, @MaharashtraId, @PuneId, N'411001', 1),
        (@CompanyId, N'BNG', N'Bangalore Office', N'456 Innovation Hub', N'Bangalore', @IndiaId, @KarnatakaId, @BangaloreId, N'560001', 1),
        (@CompanyId, N'HYD', N'Hyderabad Office', N'789 Tech Center', N'Hyderabad', @IndiaId, @TelanganaId, @HyderabadId, N'500081', 1);
END
GO

-- ============================================================================
-- 7. Insert Mock Divisions
-- ============================================================================
IF NOT EXISTS (SELECT 1 FROM dbo.Divisions WHERE DivisionCode = 'PROD')
BEGIN
    DECLARE @CompanyId INT = (SELECT CompanyId FROM dbo.Companies WHERE CompanyCode = 'EASATECH');
    
    INSERT INTO dbo.Divisions (CompanyId, DivisionCode, DivisionName, IsActive)
    VALUES 
        (@CompanyId, N'PROD', N'Products', 1),
        (@CompanyId, N'SERV', N'Services', 1),
        (@CompanyId, N'CONS', N'Consulting', 1);
END
GO

-- ============================================================================
-- 8. Insert Mock Business Units
-- ============================================================================
IF NOT EXISTS (SELECT 1 FROM dbo.BusinessUnits WHERE BusinessUnitCode = 'SAAS')
BEGIN
    DECLARE @CompanyId INT = (SELECT CompanyId FROM dbo.Companies WHERE CompanyCode = 'EASATECH');
    DECLARE @DivisionId INT = (SELECT DivisionId FROM dbo.Divisions WHERE DivisionCode = 'PROD');
    DECLARE @DivisionServ INT = (SELECT DivisionId FROM dbo.Divisions WHERE DivisionCode = 'SERV');
    
    INSERT INTO dbo.BusinessUnits (CompanyId, DivisionId, BusinessUnitCode, BusinessUnitName, IsActive)
    VALUES 
        (@CompanyId, @DivisionId, N'SAAS', N'SaaS Products', 1),
        (@CompanyId, @DivisionId, N'ENTPR', N'Enterprise Solutions', 1),
        (@CompanyId, @DivisionServ, N'MNGDSVCS', N'Managed Services', 1);
END
GO

-- ============================================================================
-- 9. Insert Mock Departments
-- ============================================================================
IF NOT EXISTS (SELECT 1 FROM dbo.Departments WHERE DepartmentCode = 'ENG')
BEGIN
    DECLARE @CompanyId INT = (SELECT CompanyId FROM dbo.Companies WHERE CompanyCode = 'EASATECH');
    DECLARE @EngDeptId INT;
    
    INSERT INTO dbo.Departments (CompanyId, ParentDepartmentId, DepartmentCode, DepartmentName, IsActive)
    VALUES 
        (@CompanyId, NULL, N'ENG', N'Engineering', 1);
    
    SET @EngDeptId = (SELECT DepartmentId FROM dbo.Departments WHERE CompanyId = @CompanyId AND DepartmentCode = 'ENG');
    
    INSERT INTO dbo.Departments (CompanyId, ParentDepartmentId, DepartmentCode, DepartmentName, IsActive)
    VALUES 
        (@CompanyId, @EngDeptId, N'BACKEND', N'Backend Development', 1),
        (@CompanyId, @EngDeptId, N'FRONTEND', N'Frontend Development', 1),
        (@CompanyId, NULL, N'HR', N'Human Resources', 1),
        (@CompanyId, NULL, N'SALES', N'Sales', 1),
        (@CompanyId, NULL, N'OPS', N'Operations', 1);
END
GO

-- ============================================================================
-- 10. Insert Mock Job Grades
-- ============================================================================
IF NOT EXISTS (SELECT 1 FROM dbo.JobGrades WHERE GradeCode = 'GRAD1')
BEGIN
    DECLARE @CompanyId INT = (SELECT CompanyId FROM dbo.Companies WHERE CompanyCode = 'EASATECH');
    
    INSERT INTO dbo.JobGrades (CompanyId, GradeCode, GradeName, Description, IsActive)
    VALUES 
        (@CompanyId, N'GRAD1', N'Entry Level', N'Entry level position', 1),
        (@CompanyId, N'GRAD2', N'Junior', N'Junior professional', 1),
        (@CompanyId, N'GRAD3', N'Senior', N'Senior professional', 1),
        (@CompanyId, N'GRAD4', N'Lead', N'Team lead position', 1),
        (@CompanyId, N'GRAD5', N'Manager', N'Manager position', 1),
        (@CompanyId, N'GRAD6', N'Director', N'Director position', 1);
END
GO

-- ============================================================================
-- 11. Insert Mock Designations
-- ============================================================================
IF NOT EXISTS (SELECT 1 FROM dbo.Designations WHERE DesignationCode = 'SOFTDEV')
BEGIN
    DECLARE @CompanyId INT = (SELECT CompanyId FROM dbo.Companies WHERE CompanyCode = 'EASATECH');
    DECLARE @Grade1Id INT = (SELECT JobGradeId FROM dbo.JobGrades WHERE CompanyId = @CompanyId AND GradeCode = 'GRAD1');
    DECLARE @Grade2Id INT = (SELECT JobGradeId FROM dbo.JobGrades WHERE CompanyId = @CompanyId AND GradeCode = 'GRAD2');
    DECLARE @Grade3Id INT = (SELECT JobGradeId FROM dbo.JobGrades WHERE CompanyId = @CompanyId AND GradeCode = 'GRAD3');
    DECLARE @Grade4Id INT = (SELECT JobGradeId FROM dbo.JobGrades WHERE CompanyId = @CompanyId AND GradeCode = 'GRAD4');
    DECLARE @Grade5Id INT = (SELECT JobGradeId FROM dbo.JobGrades WHERE CompanyId = @CompanyId AND GradeCode = 'GRAD5');
    
    INSERT INTO dbo.Designations (CompanyId, JobGradeId, DesignationCode, DesignationName, IsActive)
    VALUES 
        (@CompanyId, @Grade1Id, N'TRAINEE', N'Software Development Trainee', 1),
        (@CompanyId, @Grade1Id, N'SOFTDEV1', N'Software Developer I', 1),
        (@CompanyId, @Grade2Id, N'SOFTDEV2', N'Software Developer II', 1),
        (@CompanyId, @Grade3Id, N'SOFTDEV3', N'Software Developer III', 1),
        (@CompanyId, @Grade4Id, N'TLEAD', N'Technical Lead', 1),
        (@CompanyId, @Grade5Id, N'MGRDEPT', N'Department Manager', 1),
        (@CompanyId, NULL, N'HREXEC', N'HR Executive', 1),
        (@CompanyId, NULL, N'SALESEXEC', N'Sales Executive', 1);
END
GO

-- ============================================================================
-- 12. Insert Mock Cost Centers
-- ============================================================================
IF NOT EXISTS (SELECT 1 FROM dbo.CostCenters WHERE CostCenterCode = 'CC001')
BEGIN
    DECLARE @CompanyId INT = (SELECT CompanyId FROM dbo.Companies WHERE CompanyCode = 'EASATECH');
    
    INSERT INTO dbo.CostCenters (CompanyId, CostCenterCode, CostCenterName, IsActive)
    VALUES 
        (@CompanyId, N'CC001', N'Engineering - Pune', 1),
        (@CompanyId, N'CC002', N'Engineering - Bangalore', 1),
        (@CompanyId, N'CC003', N'Sales', 1),
        (@CompanyId, N'CC004', N'HR Department', 1);
END
GO

-- ============================================================================
-- 13. Insert Mock Work Locations
-- ============================================================================
IF NOT EXISTS (SELECT 1 FROM dbo.WorkLocations WHERE LocationCode = 'PUNE-HQ')
BEGIN
    DECLARE @CompanyId INT = (SELECT CompanyId FROM dbo.Companies WHERE CompanyCode = 'EASATECH');
    DECLARE @BranchHQ INT = (SELECT BranchId FROM dbo.Branches WHERE BranchCode = 'HQ');
    DECLARE @BranchBNG INT = (SELECT BranchId FROM dbo.Branches WHERE BranchCode = 'BNG');
    DECLARE @BranchHYD INT = (SELECT BranchId FROM dbo.Branches WHERE BranchCode = 'HYD');
    
    INSERT INTO dbo.WorkLocations (CompanyId, BranchId, LocationCode, LocationName, IsRemote, IsActive)
    VALUES 
        (@CompanyId, @BranchHQ, N'PUNE-HQ', N'Pune - Head Office', 0, 1),
        (@CompanyId, @BranchBNG, N'BNG-OFFICE', N'Bangalore Office', 0, 1),
        (@CompanyId, @BranchHYD, N'HYD-OFFICE', N'Hyderabad Office', 0, 1),
        (@CompanyId, NULL, N'REMOTE', N'Remote Work', 1, 1);
END
GO

-- ============================================================================
-- 14. Insert Mock Employees
-- ============================================================================
IF NOT EXISTS (SELECT 1 FROM dbo.Employees WHERE EmployeeNumber = 'EMP001')
BEGIN
    DECLARE @CompanyId INT = (SELECT CompanyId FROM dbo.Companies WHERE CompanyCode = 'EASATECH');
    DECLARE @ActiveStatusId INT = (SELECT EmployeeStatusId FROM dbo.EmployeeStatuses WHERE StatusCode = 'ACTIVE');
    DECLARE @MaleGenderId INT = (SELECT GenderId FROM dbo.Genders WHERE GenderCode = 'MALE');
    DECLARE @FemaleGenderId INT = (SELECT GenderId FROM dbo.Genders WHERE GenderCode = 'FEMALE');
    DECLARE @IndiaCountryId INT = (SELECT CountryId FROM dbo.Countries WHERE CountryCode = 'IN');
    DECLARE @MarriedStatusId INT = (SELECT MaritalStatusId FROM dbo.MaritalStatuses WHERE StatusCode = 'MARRIED');
    DECLARE @SingleStatusId INT = (SELECT MaritalStatusId FROM dbo.MaritalStatuses WHERE StatusCode = 'SINGLE');
    DECLARE @BloodAId INT = (SELECT BloodGroupId FROM dbo.BloodGroups WHERE BloodGroupName = 'A+');
    DECLARE @BloodBId INT = (SELECT BloodGroupId FROM dbo.BloodGroups WHERE BloodGroupName = 'B+');
    DECLARE @BloodOId INT = (SELECT BloodGroupId FROM dbo.BloodGroups WHERE BloodGroupName = 'O+');
    
    INSERT INTO dbo.Employees 
    (CompanyId, EmployeeNumber, FirstName, MiddleName, LastName, PreferredName, DateOfBirth, GenderId, 
     MaritalStatusId, BloodGroupId, NationalityCountryId, PersonalEmail, CompanyEmail, MobilePhone, 
     HireDate, TerminationDate, EmployeeStatusId, IsDeleted)
    VALUES 
        (
            @CompanyId, N'EMP001', N'Rajesh', N'Kumar', N'Sharma', NULL, 
            CAST('1990-05-15' AS DATE), @MaleGenderId, @MarriedStatusId, @BloodAId, @IndiaCountryId,
            N'rajesh.sharma@personal.com', N'rajesh.sharma@easatech.com', N'+91-9876543210',
            CAST('2020-01-10' AS DATE), NULL, @ActiveStatusId, 0
        ),
        (
            @CompanyId, N'EMP002', N'Priya', NULL, N'Patel', N'Pri', 
            CAST('1992-08-22' AS DATE), @FemaleGenderId, @MarriedStatusId, @BloodBId, @IndiaCountryId,
            N'priya.patel@personal.com', N'priya.patel@easatech.com', N'+91-9876543211',
            CAST('2019-06-15' AS DATE), NULL, @ActiveStatusId, 0
        ),
        (
            @CompanyId, N'EMP003', N'Amit', NULL, N'Singh', NULL, 
            CAST('1988-03-10' AS DATE), @MaleGenderId, @MarriedStatusId, @BloodOId, @IndiaCountryId,
            N'amit.singh@personal.com', N'amit.singh@easatech.com', N'+91-9876543212',
            CAST('2018-02-20' AS DATE), NULL, @ActiveStatusId, 0
        ),
        (
            @CompanyId, N'EMP004', N'Neha', NULL, N'Gupta', N'Nehu', 
            CAST('1995-11-30' AS DATE), @FemaleGenderId, @SingleStatusId, @BloodAId, @IndiaCountryId,
            N'neha.gupta@personal.com', N'neha.gupta@easatech.com', N'+91-9876543213',
            CAST('2021-03-01' AS DATE), NULL, @ActiveStatusId, 0
        ),
        (
            @CompanyId, N'EMP005', N'Vikram', N'Raj', N'Verma', N'Vik', 
            CAST('1986-07-12' AS DATE), @MaleGenderId, @MarriedStatusId, @BloodAId, @IndiaCountryId,
            N'vikram.verma@personal.com', N'vikram.verma@easatech.com', N'+91-9876543214',
            CAST('2017-05-10' AS DATE), NULL, @ActiveStatusId, 0
        ),
        (
            @CompanyId, N'EMP006', N'Anjali', NULL, N'Nair', NULL, 
            CAST('1991-09-25' AS DATE), @FemaleGenderId, @MarriedStatusId, @BloodBId, @IndiaCountryId,
            N'anjali.nair@personal.com', N'anjali.nair@easatech.com', N'+91-9876543215',
            CAST('2019-11-15' AS DATE), NULL, @ActiveStatusId, 0
        ),
        (
            @CompanyId, N'EMP007', N'Rohit', NULL, N'Desai', N'Ro', 
            CAST('1993-12-05' AS DATE), @MaleGenderId, @SingleStatusId, @BloodOId, @IndiaCountryId,
            N'rohit.desai@personal.com', N'rohit.desai@easatech.com', N'+91-9876543216',
            CAST('2020-07-20' AS DATE), NULL, @ActiveStatusId, 0
        ),
        (
            @CompanyId, N'EMP008', N'Meera', NULL, N'Iyer', N'Mee', 
            CAST('1989-04-18' AS DATE), @FemaleGenderId, @MarriedStatusId, @BloodAId, @IndiaCountryId,
            N'meera.iyer@personal.com', N'meera.iyer@easatech.com', N'+91-9876543217',
            CAST('2018-09-01' AS DATE), NULL, @ActiveStatusId, 0
        );
END
GO

-- ============================================================================
-- 15. Insert Mock Employee Employment History
-- ============================================================================
IF NOT EXISTS (SELECT 1 FROM dbo.EmployeeEmploymentHistory WHERE EmployeeId IN (SELECT EmployeeId FROM dbo.Employees WHERE EmployeeNumber = 'EMP001'))
BEGIN
    DECLARE @CompanyId INT = (SELECT CompanyId FROM dbo.Companies WHERE CompanyCode = 'EASATECH');
    DECLARE @FullTimeId INT = (SELECT EmploymentTypeId FROM dbo.EmploymentTypes WHERE TypeCode = 'FULL_TIME');
    DECLARE @DeptBackId INT = (SELECT DepartmentId FROM dbo.Departments WHERE DepartmentCode = 'BACKEND');
    DECLARE @DeptFrontId INT = (SELECT DepartmentId FROM dbo.Departments WHERE DepartmentCode = 'FRONTEND');
    DECLARE @DeptHRId INT = (SELECT DepartmentId FROM dbo.Departments WHERE DepartmentCode = 'HR');
    DECLARE @DesigDev1 INT = (SELECT DesignationId FROM dbo.Designations WHERE DesignationCode = 'SOFTDEV1');
    DECLARE @DesigDev2 INT = (SELECT DesignationId FROM dbo.Designations WHERE DesignationCode = 'SOFTDEV2');
    DECLARE @DesigDev3 INT = (SELECT DesignationId FROM dbo.Designations WHERE DesignationCode = 'SOFTDEV3');
    DECLARE @DesigTLead INT = (SELECT DesignationId FROM dbo.Designations WHERE DesignationCode = 'TLEAD');
    DECLARE @DesigHR INT = (SELECT DesignationId FROM dbo.Designations WHERE DesignationCode = 'HREXEC');
    DECLARE @BranchHQ INT = (SELECT BranchId FROM dbo.Branches WHERE BranchCode = 'HQ');
    DECLARE @LocationPune INT = (SELECT WorkLocationId FROM dbo.WorkLocations WHERE LocationCode = 'PUNE-HQ');
    DECLARE @CostCenter1 INT = (SELECT CostCenterId FROM dbo.CostCenters WHERE CostCenterCode = 'CC001');
    DECLARE @CostCenter4 INT = (SELECT CostCenterId FROM dbo.CostCenters WHERE CostCenterCode = 'CC004');
    DECLARE @WorkHybrid INT = (SELECT WorkModeId FROM dbo.WorkModes WHERE WorkModeCode = 'HYBRID');
    DECLARE @Grade1 INT = (SELECT JobGradeId FROM dbo.JobGrades WHERE GradeCode = 'GRAD1');
    DECLARE @Grade2 INT = (SELECT JobGradeId FROM dbo.JobGrades WHERE GradeCode = 'GRAD2');
    DECLARE @Grade3 INT = (SELECT JobGradeId FROM dbo.JobGrades WHERE GradeCode = 'GRAD3');
    DECLARE @Grade4 INT = (SELECT JobGradeId FROM dbo.JobGrades WHERE GradeCode = 'GRAD4');
    DECLARE @Emp001 INT = (SELECT EmployeeId FROM dbo.Employees WHERE EmployeeNumber = 'EMP001');
    DECLARE @Emp002 INT = (SELECT EmployeeId FROM dbo.Employees WHERE EmployeeNumber = 'EMP002');
    DECLARE @Emp003 INT = (SELECT EmployeeId FROM dbo.Employees WHERE EmployeeNumber = 'EMP003');
    DECLARE @Emp004 INT = (SELECT EmployeeId FROM dbo.Employees WHERE EmployeeNumber = 'EMP004');
    
    INSERT INTO dbo.EmployeeEmploymentHistory 
    (EmployeeId, CompanyId, BusinessUnitId, DepartmentId, DesignationId, JobGradeId, BranchId, 
     WorkLocationId, WorkModeId, EmploymentTypeId, ManagerEmployeeId, CostCenterId, EffectiveFrom, EffectiveTo, ChangeReason)
    VALUES 
        (@Emp001, @CompanyId, NULL, @DeptBackId, @DesigDev1, @Grade1, @BranchHQ, @LocationPune, @WorkHybrid, @FullTimeId, NULL, @CostCenter1, CAST('2020-01-10' AS DATE), CAST('2021-06-30' AS DATE), N'Promotion'),
        (@Emp001, @CompanyId, NULL, @DeptBackId, @DesigDev3, @Grade3, @BranchHQ, @LocationPune, @WorkHybrid, @FullTimeId, NULL, @CostCenter1, CAST('2021-07-01' AS DATE), NULL, N'Promotion from SOFTDEV1'),
        (@Emp002, @CompanyId, NULL, @DeptFrontId, @DesigDev2, @Grade2, @BranchHQ, @LocationPune, @WorkHybrid, @FullTimeId, @Emp001, @CostCenter1, CAST('2019-06-15' AS DATE), NULL, NULL),
        (@Emp003, @CompanyId, NULL, @DeptBackId, @DesigTLead, @Grade4, @BranchHQ, @LocationPune, @WorkHybrid, @FullTimeId, NULL, @CostCenter1, CAST('2018-02-20' AS DATE), NULL, NULL),
        (@Emp004, @CompanyId, NULL, @DeptHRId, @DesigHR, @Grade2, @BranchHQ, @LocationPune, @WorkHybrid, @FullTimeId, NULL, @CostCenter4, CAST('2021-03-01' AS DATE), NULL, NULL);
END
GO

PRINT '================================================================================';
PRINT 'Mock Data Insertion Complete!';
PRINT '================================================================================';
GO
