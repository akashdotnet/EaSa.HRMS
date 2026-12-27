-- SQL Server functions and stored procedures for common HRMS workflows.
-- Run after 001_HRMS_Schema.sql in the same database.
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

CREATE OR ALTER FUNCTION dbo.fn_EmployeeFullName (@EmployeeId INT)
RETURNS NVARCHAR(302)
AS
BEGIN
	DECLARE @FullName NVARCHAR(302);
	SELECT @FullName = CONCAT_WS(N' ', NULLIF(LTRIM(RTRIM(FirstName)), N''), NULLIF(LTRIM(RTRIM(MiddleName)), N''), NULLIF(LTRIM(RTRIM(LastName)), N''))
	FROM dbo.Employees
	WHERE EmployeeId = @EmployeeId;
	RETURN @FullName;
END;
GO

CREATE OR ALTER FUNCTION dbo.fn_EmployeeLeaveBalance
(
	@EmployeeId INT,
	@LeaveTypeId INT,
	@AsOfDate DATE
)
RETURNS DECIMAL(10,2)
AS
BEGIN
	DECLARE @Balance DECIMAL(10,2);
	SELECT @Balance = CONVERT(DECIMAL(10,2), COALESCE(SUM(DaysChange), 0))
	FROM dbo.LeaveBalanceTransactions
	WHERE EmployeeId = @EmployeeId
	  AND LeaveTypeId = @LeaveTypeId
	  AND EffectiveDate <= @AsOfDate;
	RETURN @Balance;
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_Employee_Create
	@CompanyId INT,
	@EmployeeNumber NVARCHAR(30),
	@FirstName NVARCHAR(100),
	@LastName NVARCHAR(100),
	@HireDate DATE,
	@EmployeeStatusId INT,
	@EmploymentTypeId INT,
	@MiddleName NVARCHAR(100) = NULL,
	@PreferredName NVARCHAR(100) = NULL,
	@DateOfBirth DATE = NULL,
	@GenderId INT = NULL,
	@MaritalStatusId INT = NULL,
	@BloodGroupId INT = NULL,
	@NationalityCountryId INT = NULL,
	@PersonalEmail NVARCHAR(254) = NULL,
	@CompanyEmail NVARCHAR(254) = NULL,
	@MobilePhone NVARCHAR(30) = NULL,
	@DepartmentId INT = NULL,
	@DesignationId INT = NULL,
	@JobGradeId INT = NULL,
	@BranchId INT = NULL,
	@WorkLocationId INT = NULL,
	@WorkModeId INT = NULL,
	@BusinessUnitId INT = NULL,
	@ManagerEmployeeId INT = NULL,
	@CostCenterId INT = NULL,
	@EmployeeId INT OUTPUT
AS
BEGIN
	SET NOCOUNT ON;
	SET XACT_ABORT ON;

	IF NULLIF(LTRIM(RTRIM(@EmployeeNumber)), N'') IS NULL
		THROW 51000, 'Employee number is required.', 1;
	IF NULLIF(LTRIM(RTRIM(@FirstName)), N'') IS NULL
		THROW 51001, 'First name is required.', 1;
	IF NULLIF(LTRIM(RTRIM(@LastName)), N'') IS NULL
		THROW 51002, 'Last name is required.', 1;
	IF @HireDate IS NULL
		THROW 51003, 'Hire date is required.', 1;

	BEGIN TRY
		BEGIN TRANSACTION;

		IF NOT EXISTS (SELECT 1 FROM dbo.Companies WHERE CompanyId = @CompanyId AND IsActive = 1)
			THROW 51004, 'Company does not exist or is inactive.', 1;

		IF NOT EXISTS (SELECT 1 FROM dbo.EmployeeStatuses WHERE EmployeeStatusId = @EmployeeStatusId AND IsActive = 1)
			THROW 51013, 'Employee status does not exist or is inactive.', 1;

		IF NOT EXISTS (SELECT 1 FROM dbo.EmploymentTypes WHERE EmploymentTypeId = @EmploymentTypeId AND IsActive = 1)
			THROW 51014, 'Employment type does not exist or is inactive.', 1;

		IF @BusinessUnitId IS NOT NULL AND NOT EXISTS (
			SELECT 1 FROM dbo.BusinessUnits WHERE BusinessUnitId = @BusinessUnitId AND CompanyId = @CompanyId AND IsActive = 1
		)
			THROW 51015, 'Business unit is not active in the selected company.', 1;

		IF @JobGradeId IS NOT NULL AND NOT EXISTS (
			SELECT 1 FROM dbo.JobGrades WHERE JobGradeId = @JobGradeId AND CompanyId = @CompanyId AND IsActive = 1
		)
			THROW 51016, 'Job grade is not active in the selected company.', 1;

		IF @WorkModeId IS NOT NULL AND NOT EXISTS (
			SELECT 1 FROM dbo.WorkModes WHERE WorkModeId = @WorkModeId AND IsActive = 1
		)
			THROW 51017, 'Work mode does not exist or is inactive.', 1;

		IF @CostCenterId IS NOT NULL AND NOT EXISTS (
			SELECT 1 FROM dbo.CostCenters WHERE CostCenterId = @CostCenterId AND CompanyId = @CompanyId AND IsActive = 1
		)
			THROW 51018, 'Cost center is not active in the selected company.', 1;

		IF @DepartmentId IS NOT NULL AND NOT EXISTS (
			SELECT 1 FROM dbo.Departments WHERE DepartmentId = @DepartmentId AND CompanyId = @CompanyId AND IsActive = 1
		)
			THROW 51005, 'Department is not active in the selected company.', 1;

		IF @DesignationId IS NOT NULL AND NOT EXISTS (
			SELECT 1 FROM dbo.Designations WHERE DesignationId = @DesignationId AND CompanyId = @CompanyId AND IsActive = 1
		)
			THROW 51006, 'Designation is not active in the selected company.', 1;

		IF @BranchId IS NOT NULL AND NOT EXISTS (
			SELECT 1 FROM dbo.Branches WHERE BranchId = @BranchId AND CompanyId = @CompanyId AND IsActive = 1
		)
			THROW 51007, 'Branch is not active in the selected company.', 1;

		IF @WorkLocationId IS NOT NULL AND NOT EXISTS (
			SELECT 1 FROM dbo.WorkLocations WHERE WorkLocationId = @WorkLocationId AND CompanyId = @CompanyId AND IsActive = 1
		)
			THROW 51008, 'Work location is not active in the selected company.', 1;

		IF @ManagerEmployeeId IS NOT NULL AND NOT EXISTS (
			SELECT 1 FROM dbo.Employees WHERE EmployeeId = @ManagerEmployeeId AND CompanyId = @CompanyId AND TerminationDate IS NULL
		)
			THROW 51009, 'Manager must be a current employee of the selected company.', 1;

		INSERT dbo.Employees (
			CompanyId, EmployeeNumber, FirstName, MiddleName, LastName, PreferredName,
			DateOfBirth, GenderId, MaritalStatusId, BloodGroupId, NationalityCountryId,
			PersonalEmail, CompanyEmail, MobilePhone, HireDate, EmployeeStatusId
		)
		VALUES (
			@CompanyId, LTRIM(RTRIM(@EmployeeNumber)), LTRIM(RTRIM(@FirstName)), @MiddleName,
			LTRIM(RTRIM(@LastName)), @PreferredName, @DateOfBirth, @GenderId, @MaritalStatusId,
			@BloodGroupId, @NationalityCountryId, @PersonalEmail, @CompanyEmail, @MobilePhone,
			@HireDate, @EmployeeStatusId
		);

		SET @EmployeeId = CONVERT(INT, SCOPE_IDENTITY());

		INSERT dbo.EmployeeEmploymentHistory (
			EmployeeId, CompanyId, BusinessUnitId, DepartmentId, DesignationId, JobGradeId,
			BranchId, WorkLocationId, WorkModeId, EmploymentTypeId, ManagerEmployeeId,
			CostCenterId, EffectiveFrom
		)
		VALUES (
			@EmployeeId, @CompanyId, @BusinessUnitId, @DepartmentId, @DesignationId, @JobGradeId,
			@BranchId, @WorkLocationId, @WorkModeId, @EmploymentTypeId, @ManagerEmployeeId,
			@CostCenterId, @HireDate
		);

		COMMIT TRANSACTION;
	END TRY
	BEGIN CATCH
		IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
		THROW;
	END CATCH;
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_Employee_List
	@CompanyId INT = NULL,
	@Search NVARCHAR(200) = NULL,
	@Offset INT = 0,
	@PageSize INT = 25
AS
BEGIN
	SET NOCOUNT ON;

	IF @Offset < 0 OR @PageSize < 1 OR @PageSize > 100
		THROW 51070, 'Offset or page size is invalid.', 1;

	SELECT e.EmployeeId, e.CompanyId, c.CompanyName, e.EmployeeNumber,
		   e.FirstName, e.MiddleName, e.LastName, e.PreferredName,
		   dbo.fn_EmployeeFullName(e.EmployeeId) AS FullName,
		   e.DateOfBirth, e.GenderId, e.MaritalStatusId, e.BloodGroupId,
		   e.NationalityCountryId, e.PersonalEmail, e.CompanyEmail, e.MobilePhone,
		   e.HireDate, e.TerminationDate, e.EmployeeStatusId,
		   h.DepartmentId, d.DepartmentName, h.DesignationId, g.DesignationName,
		   h.BranchId, b.BranchName, h.WorkLocationId, wl.LocationName,
		   h.EmploymentTypeId, et.TypeName AS EmploymentTypeName,
		   h.ManagerEmployeeId, dbo.fn_EmployeeFullName(h.ManagerEmployeeId) AS ManagerName,
		   e.CreatedAt, e.UpdatedAt
	FROM dbo.Employees AS e
	INNER JOIN dbo.Companies AS c ON c.CompanyId = e.CompanyId
	LEFT JOIN dbo.EmployeeEmploymentHistory AS h
		ON h.EmployeeId = e.EmployeeId AND h.EffectiveTo IS NULL
	LEFT JOIN dbo.Departments AS d ON d.DepartmentId = h.DepartmentId
	LEFT JOIN dbo.Designations AS g ON g.DesignationId = h.DesignationId
	LEFT JOIN dbo.Branches AS b ON b.BranchId = h.BranchId
	LEFT JOIN dbo.WorkLocations AS wl ON wl.WorkLocationId = h.WorkLocationId
	LEFT JOIN dbo.EmploymentTypes AS et ON et.EmploymentTypeId = h.EmploymentTypeId
	WHERE e.IsDeleted = 0
	  AND (@CompanyId IS NULL OR e.CompanyId = @CompanyId)
	  AND (@Search IS NULL OR e.EmployeeNumber LIKE N'%' + @Search + N'%'
		OR e.FirstName LIKE N'%' + @Search + N'%'
		OR e.MiddleName LIKE N'%' + @Search + N'%'
		OR e.LastName LIKE N'%' + @Search + N'%'
		OR e.CompanyEmail LIKE N'%' + @Search + N'%')
	ORDER BY e.EmployeeId DESC
	OFFSET @Offset ROWS FETCH NEXT @PageSize ROWS ONLY;
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_Employee_GetById
	@EmployeeId INT
AS
BEGIN
	SET NOCOUNT ON;

	SELECT e.EmployeeId, e.CompanyId, c.CompanyName, e.EmployeeNumber,
		   e.FirstName, e.MiddleName, e.LastName, e.PreferredName,
		   dbo.fn_EmployeeFullName(e.EmployeeId) AS FullName,
		   e.DateOfBirth, e.GenderId, e.MaritalStatusId, e.BloodGroupId,
		   e.NationalityCountryId, e.PersonalEmail, e.CompanyEmail, e.MobilePhone,
		   e.HireDate, e.TerminationDate, e.EmployeeStatusId,
		   h.DepartmentId, d.DepartmentName, h.DesignationId, g.DesignationName,
		   h.BranchId, b.BranchName, h.WorkLocationId, wl.LocationName,
		   h.EmploymentTypeId, et.TypeName AS EmploymentTypeName,
		   h.ManagerEmployeeId, dbo.fn_EmployeeFullName(h.ManagerEmployeeId) AS ManagerName,
		   e.CreatedAt, e.UpdatedAt
	FROM dbo.Employees AS e
	INNER JOIN dbo.Companies AS c ON c.CompanyId = e.CompanyId
	LEFT JOIN dbo.EmployeeEmploymentHistory AS h
		ON h.EmployeeId = e.EmployeeId AND h.EffectiveTo IS NULL
	LEFT JOIN dbo.Departments AS d ON d.DepartmentId = h.DepartmentId
	LEFT JOIN dbo.Designations AS g ON g.DesignationId = h.DesignationId
	LEFT JOIN dbo.Branches AS b ON b.BranchId = h.BranchId
	LEFT JOIN dbo.WorkLocations AS wl ON wl.WorkLocationId = h.WorkLocationId
	LEFT JOIN dbo.EmploymentTypes AS et ON et.EmploymentTypeId = h.EmploymentTypeId
	WHERE e.EmployeeId = @EmployeeId AND e.IsDeleted = 0;
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_Employee_Update
	@EmployeeId INT,
	@FirstName NVARCHAR(100),
	@MiddleName NVARCHAR(100) = NULL,
	@LastName NVARCHAR(100),
	@PreferredName NVARCHAR(100) = NULL,
	@DateOfBirth DATE = NULL,
	@GenderId INT = NULL,
	@MaritalStatusId INT = NULL,
	@BloodGroupId INT = NULL,
	@NationalityCountryId INT = NULL,
	@PersonalEmail NVARCHAR(254) = NULL,
	@CompanyEmail NVARCHAR(254) = NULL,
	@MobilePhone NVARCHAR(30) = NULL,
	@Updated BIT OUTPUT
AS
BEGIN
	SET NOCOUNT ON;
	SET XACT_ABORT ON;
	SET @Updated = 0;

	UPDATE dbo.Employees
	SET FirstName = LTRIM(RTRIM(@FirstName)),
		MiddleName = @MiddleName,
		LastName = LTRIM(RTRIM(@LastName)),
		PreferredName = @PreferredName,
		DateOfBirth = @DateOfBirth,
		GenderId = @GenderId,
		MaritalStatusId = @MaritalStatusId,
		BloodGroupId = @BloodGroupId,
		NationalityCountryId = @NationalityCountryId,
		PersonalEmail = @PersonalEmail,
		CompanyEmail = @CompanyEmail,
		MobilePhone = @MobilePhone,
		UpdatedAt = SYSUTCDATETIME()
	WHERE EmployeeId = @EmployeeId AND IsDeleted = 0;

	IF @@ROWCOUNT = 1 SET @Updated = 1;
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_Employee_Delete
	@EmployeeId INT,
	@Deleted BIT OUTPUT
AS
BEGIN
	SET NOCOUNT ON;
	SET XACT_ABORT ON;
	SET @Deleted = 0;

	BEGIN TRY
		BEGIN TRANSACTION;

		DECLARE @CompanyId INT;
		SELECT @CompanyId = CompanyId
		FROM dbo.Employees WITH (UPDLOCK, HOLDLOCK)
		WHERE EmployeeId = @EmployeeId AND IsDeleted = 0;

		IF @CompanyId IS NOT NULL
		BEGIN
			UPDATE dbo.Employees
			SET IsDeleted = 1,
				DeletedAt = SYSUTCDATETIME(),
				UpdatedAt = SYSUTCDATETIME()
			WHERE EmployeeId = @EmployeeId AND IsDeleted = 0;

			IF @@ROWCOUNT = 1
			BEGIN
				SET @Deleted = 1;
				INSERT dbo.AuditLogs (CompanyId, EntityName, EntityId, Action)
				VALUES (@CompanyId, N'Employees', CONVERT(NVARCHAR(100), @EmployeeId), N'DELETE');
			END;
		END;

		COMMIT TRANSACTION;
	END TRY
	BEGIN CATCH
		IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
		THROW;
	END CATCH;
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_Employee_Terminate
	@EmployeeId INT,
	@TerminationDate DATE,
	@TerminatedStatusId INT,
	@ChangeReason NVARCHAR(300) = NULL
AS
BEGIN
	SET NOCOUNT ON;
	SET XACT_ABORT ON;

	BEGIN TRY
		BEGIN TRANSACTION;

		DECLARE @HireDate DATE;
		SELECT @HireDate = HireDate
		FROM dbo.Employees WITH (UPDLOCK, HOLDLOCK)
		WHERE EmployeeId = @EmployeeId AND TerminationDate IS NULL AND IsDeleted = 0;

		IF @HireDate IS NULL
			THROW 51010, 'Employee does not exist or has already been terminated.', 1;
		IF @TerminationDate < @HireDate
			THROW 51011, 'Termination date cannot be earlier than hire date.', 1;
		IF NOT EXISTS (SELECT 1 FROM dbo.EmployeeStatuses WHERE EmployeeStatusId = @TerminatedStatusId AND IsActive = 1)
			THROW 51012, 'Termination status does not exist or is inactive.', 1;

		UPDATE dbo.Employees
		SET TerminationDate = @TerminationDate,
			EmployeeStatusId = @TerminatedStatusId,
			UpdatedAt = SYSUTCDATETIME()
		WHERE EmployeeId = @EmployeeId;

		UPDATE dbo.EmployeeEmploymentHistory
		SET EffectiveTo = @TerminationDate,
			ChangeReason = COALESCE(@ChangeReason, ChangeReason)
		WHERE EmployeeId = @EmployeeId AND EffectiveTo IS NULL;

		COMMIT TRANSACTION;
	END TRY
	BEGIN CATCH
		IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
		THROW;
	END CATCH;
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_Leave_PostBalanceTransaction
	@EmployeeId INT,
	@LeaveTypeId INT,
	@EffectiveDate DATE,
	@DaysChange DECIMAL(8,2),
	@TransactionType NVARCHAR(20),
	@Notes NVARCHAR(500) = NULL,
	@LeaveBalanceTransactionId BIGINT OUTPUT
AS
BEGIN
	SET NOCOUNT ON;
	SET XACT_ABORT ON;

	IF @TransactionType NOT IN ('GRANT', 'ADJUSTMENT')
		THROW 51020, 'Only GRANT or ADJUSTMENT transactions can be posted by this procedure.', 1;
	IF @DaysChange = 0
		THROW 51021, 'Balance transaction must change the balance.', 1;

	INSERT dbo.LeaveBalanceTransactions (EmployeeId, LeaveTypeId, EffectiveDate, DaysChange, TransactionType, Notes)
	SELECT e.EmployeeId, lt.LeaveTypeId, @EffectiveDate, @DaysChange, @TransactionType, @Notes
	FROM dbo.Employees AS e
	INNER JOIN dbo.LeaveTypes AS lt ON lt.CompanyId = e.CompanyId AND lt.LeaveTypeId = @LeaveTypeId
	WHERE e.EmployeeId = @EmployeeId AND lt.IsActive = 1;

	IF @@ROWCOUNT = 0
		THROW 51022, 'Employee or active leave type was not found for the same company.', 1;

	SET @LeaveBalanceTransactionId = CONVERT(BIGINT, SCOPE_IDENTITY());
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_Leave_SubmitRequest
	@EmployeeId INT,
	@LeaveTypeId INT,
	@StartDate DATE,
	@EndDate DATE,
	@RequestedDays DECIMAL(6,2),
	@Reason NVARCHAR(1000) = NULL,
	@LeaveRequestId BIGINT OUTPUT
AS
BEGIN
	SET NOCOUNT ON;
	SET XACT_ABORT ON;

	IF @EndDate < @StartDate OR @RequestedDays <= 0
		THROW 51030, 'Leave dates or requested day count are invalid.', 1;

	DECLARE @RequiresApproval BIT;
	DECLARE @CurrentBalance DECIMAL(10,2);

	BEGIN TRY
		BEGIN TRANSACTION;

		SELECT @RequiresApproval = lt.RequiresApproval
		FROM dbo.Employees AS e
		INNER JOIN dbo.LeaveTypes AS lt ON lt.CompanyId = e.CompanyId
		WHERE e.EmployeeId = @EmployeeId
		  AND e.TerminationDate IS NULL
		  AND lt.LeaveTypeId = @LeaveTypeId
		  AND lt.IsActive = 1;

		IF @RequiresApproval IS NULL
			THROW 51031, 'Employee is inactive or leave type is not available for the employee company.', 1;

		IF EXISTS (
			SELECT 1 FROM dbo.LeaveRequests WITH (UPDLOCK, HOLDLOCK)
			WHERE EmployeeId = @EmployeeId
			  AND RequestStatus IN ('PENDING', 'APPROVED')
			  AND @StartDate <= EndDate AND @EndDate >= StartDate
		)
			THROW 51032, 'The requested leave dates overlap an existing pending or approved request.', 1;

		IF @RequiresApproval = 0
		BEGIN
			SELECT @CurrentBalance = CONVERT(DECIMAL(10,2), COALESCE(SUM(DaysChange), 0))
			FROM dbo.LeaveBalanceTransactions WITH (UPDLOCK, HOLDLOCK)
			WHERE EmployeeId = @EmployeeId
			  AND LeaveTypeId = @LeaveTypeId
			  AND EffectiveDate <= @StartDate;

			IF @CurrentBalance < @RequestedDays
				THROW 51033, 'Insufficient leave balance for this request.', 1;
		END;

		INSERT dbo.LeaveRequests (
			EmployeeId, LeaveTypeId, StartDate, EndDate, RequestedDays, Reason,
			RequestStatus, ApprovedByEmployeeId, DecisionAt, DecisionNote
		)
		VALUES (
			@EmployeeId, @LeaveTypeId, @StartDate, @EndDate, @RequestedDays, @Reason,
			CASE WHEN @RequiresApproval = 1 THEN 'PENDING' ELSE 'APPROVED' END,
			CASE WHEN @RequiresApproval = 1 THEN NULL ELSE @EmployeeId END,
			CASE WHEN @RequiresApproval = 1 THEN NULL ELSE SYSUTCDATETIME() END,
			CASE WHEN @RequiresApproval = 1 THEN NULL ELSE N'Automatically approved by leave type policy.' END
		);

		SET @LeaveRequestId = CONVERT(BIGINT, SCOPE_IDENTITY());

		INSERT dbo.LeaveApprovalHistory (LeaveRequestId, ActionByEmployeeId, Action, Comments)
		VALUES (@LeaveRequestId, @EmployeeId, 'SUBMITTED', @Reason);

		IF @RequiresApproval = 0
		BEGIN
			INSERT dbo.LeaveBalanceTransactions (
				EmployeeId, LeaveTypeId, EffectiveDate, DaysChange,
				TransactionType, LeaveRequestId, Notes
			)
			VALUES (
				@EmployeeId, @LeaveTypeId, @StartDate, -@RequestedDays,
				'USAGE', @LeaveRequestId, N'Automatically approved by leave type policy.'
			);

			INSERT dbo.LeaveApprovalHistory (LeaveRequestId, ActionByEmployeeId, Action, Comments)
			VALUES (@LeaveRequestId, @EmployeeId, 'APPROVED', N'Automatically approved by leave type policy.');
		END;

		COMMIT TRANSACTION;
	END TRY
	BEGIN CATCH
		IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
		THROW;
	END CATCH;
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_Leave_DecideRequest
	@LeaveRequestId BIGINT,
	@ApproverEmployeeId INT,
	@Decision NVARCHAR(20),
	@DecisionNote NVARCHAR(1000) = NULL
AS
BEGIN
	SET NOCOUNT ON;
	SET XACT_ABORT ON;

	IF @Decision NOT IN ('APPROVED', 'REJECTED')
		THROW 51040, 'Decision must be APPROVED or REJECTED.', 1;

	DECLARE @EmployeeId INT;
	DECLARE @LeaveTypeId INT;
	DECLARE @RequestedDays DECIMAL(6,2);
	DECLARE @StartDate DATE;
	DECLARE @CurrentBalance DECIMAL(10,2);
	DECLARE @CompanyId INT;

	BEGIN TRY
		BEGIN TRANSACTION;

		SELECT @EmployeeId = lr.EmployeeId,
			   @LeaveTypeId = lr.LeaveTypeId,
			   @RequestedDays = lr.RequestedDays,
			   @StartDate = lr.StartDate,
			   @CompanyId = e.CompanyId
		FROM dbo.LeaveRequests AS lr WITH (UPDLOCK, HOLDLOCK)
		INNER JOIN dbo.Employees AS e ON e.EmployeeId = lr.EmployeeId
		WHERE lr.LeaveRequestId = @LeaveRequestId
		  AND lr.RequestStatus = 'PENDING';

		IF @EmployeeId IS NULL
			THROW 51041, 'Pending leave request was not found.', 1;

		IF NOT EXISTS (
			SELECT 1 FROM dbo.Employees
			WHERE EmployeeId = @ApproverEmployeeId AND CompanyId = @CompanyId AND TerminationDate IS NULL
		)
			THROW 51042, 'Approver must be a current employee of the same company.', 1;

		IF @Decision = 'APPROVED'
		BEGIN
			SELECT @CurrentBalance = CONVERT(DECIMAL(10,2), COALESCE(SUM(DaysChange), 0))
			FROM dbo.LeaveBalanceTransactions WITH (UPDLOCK, HOLDLOCK)
			WHERE EmployeeId = @EmployeeId
			  AND LeaveTypeId = @LeaveTypeId
			  AND EffectiveDate <= @StartDate;

			IF @CurrentBalance < @RequestedDays
				THROW 51043, 'Insufficient leave balance for this request.', 1;

			INSERT dbo.LeaveBalanceTransactions (
				EmployeeId, LeaveTypeId, EffectiveDate, DaysChange,
				TransactionType, LeaveRequestId, Notes
			)
			VALUES (
				@EmployeeId, @LeaveTypeId, @StartDate, -@RequestedDays,
				'USAGE', @LeaveRequestId, @DecisionNote
			);
		END;

		UPDATE dbo.LeaveRequests
		SET RequestStatus = @Decision,
			ApprovedByEmployeeId = @ApproverEmployeeId,
			DecisionAt = SYSUTCDATETIME(),
			DecisionNote = @DecisionNote
		WHERE LeaveRequestId = @LeaveRequestId AND RequestStatus = 'PENDING';

		INSERT dbo.LeaveApprovalHistory (LeaveRequestId, ActionByEmployeeId, Action, Comments)
		VALUES (@LeaveRequestId, @ApproverEmployeeId, @Decision, @DecisionNote);

		COMMIT TRANSACTION;
	END TRY
	BEGIN CATCH
		IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
		THROW;
	END CATCH;
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_Attendance_SaveDailyRecord
	@EmployeeId INT,
	@AttendanceDate DATE,
	@AttendanceStatusId INT,
	@ShiftId INT = NULL,
	@CheckInAt DATETIME2(0) = NULL,
	@CheckOutAt DATETIME2(0) = NULL,
	@WorkedMinutes INT = NULL,
	@OvertimeMinutes INT = 0,
	@Notes NVARCHAR(500) = NULL
AS
BEGIN
	SET NOCOUNT ON;
	SET XACT_ABORT ON;

	IF @CheckInAt IS NOT NULL AND @CheckOutAt IS NOT NULL AND @CheckOutAt < @CheckInAt
		THROW 51050, 'Check-out time cannot be earlier than check-in time.', 1;
	IF (@WorkedMinutes IS NOT NULL AND @WorkedMinutes < 0) OR @OvertimeMinutes < 0
		THROW 51051, 'Worked and overtime minutes cannot be negative.', 1;

	BEGIN TRY
		BEGIN TRANSACTION;

		UPDATE dbo.AttendanceRecords WITH (UPDLOCK, SERIALIZABLE)
		SET ShiftId = @ShiftId,
			AttendanceStatusId = @AttendanceStatusId,
			CheckInAt = @CheckInAt,
			CheckOutAt = @CheckOutAt,
			WorkedMinutes = COALESCE(@WorkedMinutes, CASE WHEN @CheckInAt IS NOT NULL AND @CheckOutAt IS NOT NULL THEN DATEDIFF(minute, @CheckInAt, @CheckOutAt) END),
			OvertimeMinutes = @OvertimeMinutes,
			Notes = @Notes
		WHERE EmployeeId = @EmployeeId AND AttendanceDate = @AttendanceDate;

		IF @@ROWCOUNT = 0
		BEGIN
			INSERT dbo.AttendanceRecords (
				EmployeeId, AttendanceDate, ShiftId, AttendanceStatusId,
				CheckInAt, CheckOutAt, WorkedMinutes, OvertimeMinutes, Notes
			)
			VALUES (
				@EmployeeId, @AttendanceDate, @ShiftId, @AttendanceStatusId,
				@CheckInAt, @CheckOutAt,
				COALESCE(@WorkedMinutes, CASE WHEN @CheckInAt IS NOT NULL AND @CheckOutAt IS NOT NULL THEN DATEDIFF(minute, @CheckInAt, @CheckOutAt) END),
				@OvertimeMinutes, @Notes
			);
		END;

		COMMIT TRANSACTION;
	END TRY
	BEGIN CATCH
		IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
		THROW;
	END CATCH;
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_Payroll_CreateRun
	@CompanyId INT,
	@PayFrequencyId INT,
	@PeriodStart DATE,
	@PeriodEnd DATE,
	@PaymentDate DATE = NULL,
	@PayrollRunId BIGINT OUTPUT
AS
BEGIN
	SET NOCOUNT ON;
	SET XACT_ABORT ON;

	IF @PeriodEnd < @PeriodStart
		THROW 51060, 'Payroll period end cannot precede its start.', 1;
	IF NOT EXISTS (SELECT 1 FROM dbo.Companies WHERE CompanyId = @CompanyId AND IsActive = 1)
		THROW 51065, 'Company does not exist or is inactive.', 1;
	IF NOT EXISTS (SELECT 1 FROM dbo.PayFrequencies WHERE PayFrequencyId = @PayFrequencyId AND IsActive = 1)
		THROW 51066, 'Pay frequency does not exist or is inactive.', 1;

	INSERT dbo.PayrollRuns (CompanyId, PayFrequencyId, PeriodStart, PeriodEnd, PaymentDate)
	VALUES (@CompanyId, @PayFrequencyId, @PeriodStart, @PeriodEnd, @PaymentDate);

	SET @PayrollRunId = CONVERT(BIGINT, SCOPE_IDENTITY());
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_Payroll_SetRunStatus
	@PayrollRunId BIGINT,
	@NewStatus NVARCHAR(20)
AS
BEGIN
	SET NOCOUNT ON;
	SET XACT_ABORT ON;

	IF @NewStatus NOT IN ('PROCESSING', 'APPROVED', 'PAID', 'CANCELLED')
		THROW 51061, 'Requested payroll status is invalid.', 1;

	BEGIN TRY
		BEGIN TRANSACTION;

		DECLARE @CurrentStatus NVARCHAR(20);
		SELECT @CurrentStatus = RunStatus
		FROM dbo.PayrollRuns WITH (UPDLOCK, HOLDLOCK)
		WHERE PayrollRunId = @PayrollRunId;

		IF @CurrentStatus IS NULL
			THROW 51062, 'Payroll run was not found.', 1;

		IF NOT (
			(@CurrentStatus = 'DRAFT' AND @NewStatus IN ('PROCESSING', 'CANCELLED')) OR
			(@CurrentStatus = 'PROCESSING' AND @NewStatus IN ('APPROVED', 'CANCELLED')) OR
			(@CurrentStatus = 'APPROVED' AND @NewStatus IN ('PAID', 'CANCELLED'))
		)
			THROW 51063, 'Payroll status transition is not allowed.', 1;

		IF @NewStatus IN ('APPROVED', 'PAID') AND NOT EXISTS (
			SELECT 1 FROM dbo.PayrollEntries WHERE PayrollRunId = @PayrollRunId
		)
			THROW 51064, 'Cannot approve or pay a payroll run without payroll entries.', 1;

		UPDATE dbo.PayrollRuns SET RunStatus = @NewStatus WHERE PayrollRunId = @PayrollRunId;
		COMMIT TRANSACTION;
	END TRY
	BEGIN CATCH
		IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
		THROW;
	END CATCH;
END;
GO
