-- Rerunnable sample Leave and Attendance data for the HRMS demo company.
-- Run after 001_HRMS_Schema.sql, 002_HRMS_Routines.sql, 003_Seed_Reference_Data.sql,
-- 004_Mock_Data.sql, and 007_Recruitment_Dashboard_Mock_Data.sql. Maps demo users
-- into the DEMO HR company when available; otherwise uses EASATECH employees EMP001-EMP008.

SET XACT_ABORT ON;

BEGIN TRY
	BEGIN TRANSACTION;

	DECLARE @DemoRecruitmentCompanyId BIGINT = (SELECT CompanyId FROM recruitment.Companies WHERE Code = N'DEMO');
	DECLARE @CompanyId INT;
	DECLARE @CompanyCode NVARCHAR(20);
	DECLARE @ActiveEmployeeStatusId INT = (SELECT EmployeeStatusId FROM dbo.EmployeeStatuses WHERE StatusCode = N'ACTIVE' AND IsActive = 1);
	DECLARE @Today DATE = CONVERT(DATE, SYSUTCDATETIME());
	DECLARE @YearStart DATE = DATEFROMPARTS(YEAR(@Today), 1, 1);
	DECLARE @MonthStart DATE = DATEFROMPARTS(YEAR(@Today), MONTH(@Today), 1);
	DECLARE @ApprovedLeaveStart DATE = DATEFROMPARTS(YEAR(@Today), 1, 12);
	DECLARE @PendingLeaveStart DATE = DATEFROMPARTS(YEAR(@Today) + 1, 1, 12);

	IF @DemoRecruitmentCompanyId IS NOT NULL
	BEGIN
		IF NOT EXISTS (SELECT 1 FROM dbo.Companies WHERE CompanyCode = N'DEMO')
			INSERT dbo.Companies (CompanyCode, CompanyName)
			SELECT N'DEMO', CompanyName FROM recruitment.Companies WHERE CompanyId = @DemoRecruitmentCompanyId;

		SELECT @CompanyId = CompanyId FROM dbo.Companies WHERE CompanyCode = N'DEMO';
		IF @ActiveEmployeeStatusId IS NULL
			THROW 51100, 'Active employee status is missing. Run 003_Seed_Reference_Data.sql first.', 1;

		INSERT dbo.Employees (CompanyId, EmployeeNumber, FirstName, LastName, CompanyEmail, HireDate, EmployeeStatusId)
		SELECT @CompanyId,
			   CASE u.Email WHEN N'manager.demo@example.com' THEN N'DEMO001' ELSE N'DEMO002' END,
			   N'Demo',
			   CASE u.Email WHEN N'manager.demo@example.com' THEN N'Manager' ELSE N'Recruiter' END,
			   u.Email, CONVERT(DATE, '20200101'), @ActiveEmployeeStatusId
		FROM recruitment.Users u
		WHERE u.CompanyId = @DemoRecruitmentCompanyId
		  AND u.Email IN (N'manager.demo@example.com', N'recruiter.demo@example.com')
		  AND NOT EXISTS (SELECT 1 FROM dbo.Employees e WHERE e.CompanyId = @CompanyId AND e.CompanyEmail = u.Email);
	END;

	IF EXISTS (SELECT 1 FROM dbo.Employees WHERE CompanyId = @CompanyId AND CompanyEmail IN (N'manager.demo@example.com', N'recruiter.demo@example.com'))
		SET @CompanyCode = N'DEMO';
	ELSE
	BEGIN
		SET @CompanyCode = N'EASATECH';
		SELECT @CompanyId = CompanyId FROM dbo.Companies WHERE CompanyCode = @CompanyCode;
	END;

	IF @CompanyId IS NULL
		THROW 51101, 'No demo HR company is available. Run 004_Mock_Data.sql and 007_Recruitment_Dashboard_Mock_Data.sql first.', 1;

	DECLARE @Employees TABLE (EmployeeId INT PRIMARY KEY, EmployeeNumber NVARCHAR(30) NOT NULL);
	INSERT @Employees (EmployeeId, EmployeeNumber)
	SELECT e.EmployeeId, e.EmployeeNumber
	FROM dbo.Employees e
	JOIN dbo.EmployeeStatuses es ON es.EmployeeStatusId = e.EmployeeStatusId AND es.StatusCode = N'ACTIVE'
	WHERE e.CompanyId = @CompanyId
	  AND ((@CompanyCode = N'EASATECH' AND e.EmployeeNumber LIKE N'EMP00[1-8]')
		   OR (@CompanyCode = N'DEMO' AND e.EmployeeNumber LIKE N'DEMO00[1-2]'))
	  AND e.IsDeleted = 0
	  AND e.TerminationDate IS NULL;

	IF (SELECT COUNT(*) FROM @Employees) = 0
		THROW 51102, 'No active demo employees were found. Run the HR and recruitment mock-data scripts first.', 1;

	INSERT dbo.LeaveTypes (CompanyId, LeaveCode, LeaveName, IsPaid, RequiresApproval, IsActive)
	SELECT @CompanyId, v.LeaveCode, v.LeaveName, 1, 1, 1
	FROM (VALUES
		(N'ANNUAL', N'Annual Leave'),
		(N'SICK', N'Sick Leave'),
		(N'CASUAL', N'Casual Leave')
	) v(LeaveCode, LeaveName)
	WHERE NOT EXISTS (
		SELECT 1 FROM dbo.LeaveTypes lt
		WHERE lt.CompanyId = @CompanyId AND lt.LeaveCode = v.LeaveCode
	);

	INSERT dbo.Shifts (CompanyId, ShiftCode, ShiftName, StartTime, EndTime, IsActive)
	SELECT @CompanyId, v.ShiftCode, v.ShiftName, v.StartTime, v.EndTime, 1
	FROM (VALUES
		(N'DAY', N'Day Shift', CONVERT(TIME(0), '09:00'), CONVERT(TIME(0), '18:00')),
		(N'FLEX', N'Flexible Shift', CONVERT(TIME(0), '10:00'), CONVERT(TIME(0), '19:00'))
	) v(ShiftCode, ShiftName, StartTime, EndTime)
	WHERE NOT EXISTS (
		SELECT 1 FROM dbo.Shifts s
		WHERE s.CompanyId = @CompanyId AND s.ShiftCode = v.ShiftCode
	);

	DECLARE @AnnualLeaveTypeId INT = (SELECT LeaveTypeId FROM dbo.LeaveTypes WHERE CompanyId = @CompanyId AND LeaveCode = N'ANNUAL');
	DECLARE @SickLeaveTypeId INT = (SELECT LeaveTypeId FROM dbo.LeaveTypes WHERE CompanyId = @CompanyId AND LeaveCode = N'SICK');
	DECLARE @CasualLeaveTypeId INT = (SELECT LeaveTypeId FROM dbo.LeaveTypes WHERE CompanyId = @CompanyId AND LeaveCode = N'CASUAL');
	DECLARE @DayShiftId INT = (SELECT ShiftId FROM dbo.Shifts WHERE CompanyId = @CompanyId AND ShiftCode = N'DAY' AND IsActive = 1);
	DECLARE @PresentStatusId INT = (SELECT AttendanceStatusId FROM dbo.AttendanceStatuses WHERE StatusCode = N'PRESENT' AND IsActive = 1);
	DECLARE @LateStatusId INT = (SELECT AttendanceStatusId FROM dbo.AttendanceStatuses WHERE StatusCode = N'LATE' AND IsActive = 1);
	DECLARE @HalfDayStatusId INT = (SELECT AttendanceStatusId FROM dbo.AttendanceStatuses WHERE StatusCode = N'HALF_DAY' AND IsActive = 1);
	DECLARE @AbsentStatusId INT = (SELECT AttendanceStatusId FROM dbo.AttendanceStatuses WHERE StatusCode = N'ABSENT' AND IsActive = 1);
	DECLARE @ApproverEmployeeId INT = (SELECT EmployeeId FROM @Employees WHERE EmployeeNumber = CASE @CompanyCode WHEN N'DEMO' THEN N'DEMO001' ELSE N'EMP001' END);

	IF @AnnualLeaveTypeId IS NULL OR @SickLeaveTypeId IS NULL OR @CasualLeaveTypeId IS NULL OR @DayShiftId IS NULL
	   OR @PresentStatusId IS NULL OR @LateStatusId IS NULL OR @HalfDayStatusId IS NULL OR @AbsentStatusId IS NULL
		THROW 51103, 'Required leave types, day shift, or attendance statuses are unavailable.', 1;

	INSERT dbo.EmployeeShiftAssignments (EmployeeId, ShiftId, EffectiveFrom, EffectiveTo)
	SELECT e.EmployeeId, @DayShiftId, @YearStart, NULL
	FROM @Employees e
	WHERE NOT EXISTS (
		SELECT 1 FROM dbo.EmployeeShiftAssignments a
		WHERE a.EmployeeId = e.EmployeeId
		  AND a.EffectiveFrom <= DATEFROMPARTS(YEAR(@Today), 12, 31)
		  AND (a.EffectiveTo IS NULL OR a.EffectiveTo >= @YearStart)
	);

	INSERT dbo.LeaveBalanceTransactions (EmployeeId, LeaveTypeId, EffectiveDate, DaysChange, TransactionType, Notes)
	SELECT e.EmployeeId, lt.LeaveTypeId, @YearStart, seed.GrantDays, N'GRANT', seed.NotePrefix + CONVERT(NVARCHAR(4), YEAR(@Today))
	FROM @Employees e
	CROSS JOIN (VALUES
		(@AnnualLeaveTypeId, CONVERT(DECIMAL(8,2), 18), N'DEMO_SEED: Annual leave grant '),
		(@SickLeaveTypeId, CONVERT(DECIMAL(8,2), 10), N'DEMO_SEED: Sick leave grant '),
		(@CasualLeaveTypeId, CONVERT(DECIMAL(8,2), 7), N'DEMO_SEED: Casual leave grant ')
	) seed(LeaveTypeId, GrantDays, NotePrefix)
	JOIN dbo.LeaveTypes lt ON lt.LeaveTypeId = seed.LeaveTypeId AND lt.CompanyId = @CompanyId
	WHERE NOT EXISTS (
		SELECT 1 FROM dbo.LeaveBalanceTransactions t
		WHERE t.EmployeeId = e.EmployeeId
		  AND t.LeaveTypeId = seed.LeaveTypeId
		  AND t.TransactionType = N'GRANT'
		  AND t.Notes = seed.NotePrefix + CONVERT(NVARCHAR(4), YEAR(@Today))
	);

	DECLARE @ApprovedEmployeeId INT = (SELECT EmployeeId FROM @Employees WHERE EmployeeNumber = CASE @CompanyCode WHEN N'DEMO' THEN N'DEMO002' ELSE N'EMP002' END);
	DECLARE @PendingEmployeeId INT = (SELECT EmployeeId FROM @Employees WHERE EmployeeNumber = CASE @CompanyCode WHEN N'DEMO' THEN N'DEMO002' ELSE N'EMP004' END);
	DECLARE @ApprovedRequestId BIGINT;
	DECLARE @PendingRequestId BIGINT;

	IF @ApprovedEmployeeId IS NOT NULL AND @ApproverEmployeeId IS NOT NULL
	   AND NOT EXISTS (
			SELECT 1 FROM dbo.LeaveRequests
			WHERE EmployeeId = @ApprovedEmployeeId AND LeaveTypeId = @AnnualLeaveTypeId
			  AND StartDate = @ApprovedLeaveStart AND Reason = N'DEMO_SEED: Approved annual leave sample'
	   )
	BEGIN
		INSERT dbo.LeaveRequests (EmployeeId, LeaveTypeId, StartDate, EndDate, RequestedDays, Reason, RequestStatus, ApprovedByEmployeeId, DecisionAt, DecisionNote)
		VALUES (@ApprovedEmployeeId, @AnnualLeaveTypeId, @ApprovedLeaveStart, DATEADD(DAY, 1, @ApprovedLeaveStart), 2,
				N'DEMO_SEED: Approved annual leave sample', N'APPROVED', @ApproverEmployeeId, SYSUTCDATETIME(), N'Demo approved leave request.');
	END;

	SELECT @ApprovedRequestId = LeaveRequestId
	FROM dbo.LeaveRequests
	WHERE EmployeeId = @ApprovedEmployeeId AND LeaveTypeId = @AnnualLeaveTypeId
	  AND StartDate = @ApprovedLeaveStart AND Reason = N'DEMO_SEED: Approved annual leave sample';

	IF @ApprovedRequestId IS NOT NULL
	   AND NOT EXISTS (SELECT 1 FROM dbo.LeaveBalanceTransactions WHERE LeaveRequestId = @ApprovedRequestId AND TransactionType = N'USAGE')
	BEGIN
		INSERT dbo.LeaveBalanceTransactions (EmployeeId, LeaveTypeId, EffectiveDate, DaysChange, TransactionType, LeaveRequestId, Notes)
		VALUES (@ApprovedEmployeeId, @AnnualLeaveTypeId, @ApprovedLeaveStart, -2, N'USAGE', @ApprovedRequestId, N'DEMO_SEED: Approved annual leave usage');
	END;

	IF @ApprovedRequestId IS NOT NULL
	BEGIN
		INSERT dbo.LeaveApprovalHistory (LeaveRequestId, ActionByEmployeeId, Action, Comments)
		SELECT @ApprovedRequestId, @ApprovedEmployeeId, N'SUBMITTED', N'DEMO_SEED: Sample request submitted'
		WHERE NOT EXISTS (SELECT 1 FROM dbo.LeaveApprovalHistory WHERE LeaveRequestId = @ApprovedRequestId AND Action = N'SUBMITTED');

		INSERT dbo.LeaveApprovalHistory (LeaveRequestId, ActionByEmployeeId, Action, Comments)
		SELECT @ApprovedRequestId, @ApproverEmployeeId, N'APPROVED', N'DEMO_SEED: Sample request approved'
		WHERE NOT EXISTS (SELECT 1 FROM dbo.LeaveApprovalHistory WHERE LeaveRequestId = @ApprovedRequestId AND Action = N'APPROVED');
	END;

	IF @PendingEmployeeId IS NOT NULL
	   AND NOT EXISTS (
			SELECT 1 FROM dbo.LeaveRequests
			WHERE EmployeeId = @PendingEmployeeId AND LeaveTypeId = @CasualLeaveTypeId
			  AND StartDate = @PendingLeaveStart AND Reason = N'DEMO_SEED: Pending casual leave sample'
	   )
	BEGIN
		INSERT dbo.LeaveRequests (EmployeeId, LeaveTypeId, StartDate, EndDate, RequestedDays, Reason, RequestStatus)
		VALUES (@PendingEmployeeId, @CasualLeaveTypeId, @PendingLeaveStart, @PendingLeaveStart, 1,
				N'DEMO_SEED: Pending casual leave sample', N'PENDING');
	END;

	SELECT @PendingRequestId = LeaveRequestId
	FROM dbo.LeaveRequests
	WHERE EmployeeId = @PendingEmployeeId AND LeaveTypeId = @CasualLeaveTypeId
	  AND StartDate = @PendingLeaveStart AND Reason = N'DEMO_SEED: Pending casual leave sample';

	IF @PendingRequestId IS NOT NULL
		INSERT dbo.LeaveApprovalHistory (LeaveRequestId, ActionByEmployeeId, Action, Comments)
		SELECT @PendingRequestId, @PendingEmployeeId, N'SUBMITTED', N'DEMO_SEED: Sample request submitted'
		WHERE NOT EXISTS (SELECT 1 FROM dbo.LeaveApprovalHistory WHERE LeaveRequestId = @PendingRequestId AND Action = N'SUBMITTED');

	;WITH Calendar AS
	(
		SELECT @MonthStart AS AttendanceDate
		UNION ALL
		SELECT DATEADD(DAY, 1, AttendanceDate)
		FROM Calendar
		WHERE AttendanceDate < @Today
	), Workdays AS
	(
		SELECT AttendanceDate,
			   ROW_NUMBER() OVER (ORDER BY AttendanceDate) AS DayNumber
		FROM Calendar
		WHERE DATEDIFF(DAY, CONVERT(DATE, '19000101'), AttendanceDate) % 7 NOT IN (5, 6)
	), EmployeeDays AS
	(
		SELECT e.EmployeeId, w.AttendanceDate,
			   ROW_NUMBER() OVER (PARTITION BY e.EmployeeId ORDER BY w.AttendanceDate) AS EmployeeDayNumber
		FROM @Employees e
		CROSS JOIN Workdays w
	)
	INSERT dbo.AttendanceRecords (EmployeeId, AttendanceDate, ShiftId, AttendanceStatusId, CheckInAt, CheckOutAt, WorkedMinutes, OvertimeMinutes, Notes)
	SELECT d.EmployeeId, d.AttendanceDate, @DayShiftId,
		   CASE d.EmployeeDayNumber % 10 WHEN 0 THEN @AbsentStatusId WHEN 5 THEN @LateStatusId WHEN 8 THEN @HalfDayStatusId ELSE @PresentStatusId END,
		   CASE d.EmployeeDayNumber % 10 WHEN 0 THEN NULL WHEN 8 THEN DATEADD(HOUR, 9, CONVERT(DATETIME2(0), d.AttendanceDate)) ELSE DATEADD(MINUTE, CASE WHEN d.EmployeeDayNumber % 10 = 5 THEN 25 ELSE 0 END, DATEADD(HOUR, 9, CONVERT(DATETIME2(0), d.AttendanceDate))) END,
		   CASE d.EmployeeDayNumber % 10 WHEN 0 THEN NULL WHEN 8 THEN DATEADD(HOUR, 13, CONVERT(DATETIME2(0), d.AttendanceDate)) ELSE DATEADD(HOUR, 18, CONVERT(DATETIME2(0), d.AttendanceDate)) END,
		   CASE d.EmployeeDayNumber % 10 WHEN 0 THEN NULL WHEN 8 THEN 240 WHEN 5 THEN 515 ELSE 540 END,
		   0,
		   N'DEMO_SEED: Monthly sample attendance'
	FROM EmployeeDays d
	WHERE NOT EXISTS (
		SELECT 1 FROM dbo.AttendanceRecords ar
		WHERE ar.EmployeeId = d.EmployeeId AND ar.AttendanceDate = d.AttendanceDate
	)
	OPTION (MAXRECURSION 400);

	INSERT dbo.AttendancePunches (EmployeeId, PunchedAt, PunchType, Source, ExternalReference)
	SELECT ar.EmployeeId, ar.CheckInAt, N'IN', N'Demo seed', CONCAT(N'DEMO_SEED:', ar.EmployeeId, N':', CONVERT(CHAR(8), ar.AttendanceDate, 112), N':IN')
	FROM dbo.AttendanceRecords ar
	JOIN @Employees e ON e.EmployeeId = ar.EmployeeId
	WHERE ar.AttendanceDate >= @MonthStart AND ar.AttendanceDate <= @Today
	  AND ar.CheckInAt IS NOT NULL
	  AND ar.Notes = N'DEMO_SEED: Monthly sample attendance'
	  AND NOT EXISTS (SELECT 1 FROM dbo.AttendancePunches p WHERE p.ExternalReference = CONCAT(N'DEMO_SEED:', ar.EmployeeId, N':', CONVERT(CHAR(8), ar.AttendanceDate, 112), N':IN'));

	INSERT dbo.AttendancePunches (EmployeeId, PunchedAt, PunchType, Source, ExternalReference)
	SELECT ar.EmployeeId, ar.CheckOutAt, N'OUT', N'Demo seed', CONCAT(N'DEMO_SEED:', ar.EmployeeId, N':', CONVERT(CHAR(8), ar.AttendanceDate, 112), N':OUT')
	FROM dbo.AttendanceRecords ar
	JOIN @Employees e ON e.EmployeeId = ar.EmployeeId
	WHERE ar.AttendanceDate >= @MonthStart AND ar.AttendanceDate <= @Today
	  AND ar.CheckOutAt IS NOT NULL
	  AND ar.Notes = N'DEMO_SEED: Monthly sample attendance'
	  AND NOT EXISTS (SELECT 1 FROM dbo.AttendancePunches p WHERE p.ExternalReference = CONCAT(N'DEMO_SEED:', ar.EmployeeId, N':', CONVERT(CHAR(8), ar.AttendanceDate, 112), N':OUT'));

	COMMIT TRANSACTION;
END TRY
BEGIN CATCH
	IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
	THROW;
END CATCH;
