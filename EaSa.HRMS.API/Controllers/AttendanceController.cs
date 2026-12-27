using System.ComponentModel.DataAnnotations;
using EaSa.HRMS.DataLayer.Interface;
using Microsoft.AspNetCore.Mvc;

namespace EaSa.HRMS.API.Controllers;

[ApiController]
[Route("api/v1/attendance")]
public sealed class AttendanceController(IRecruitmentRepository repository) : HrmsEmployeeControllerBase(repository)
{
    [HttpGet("access")]
    public async Task<IActionResult> GetAccess(CancellationToken cancellationToken)
    {
        var context = await ResolveEmployeeContextAsync(cancellationToken);
        return context is null ? EmployeeAccessRequired() : Ok(new { context.EmployeeId, context.CanManage });
    }

    [HttpGet("employees")]
    public async Task<IActionResult> GetEmployees(CancellationToken cancellationToken)
    {
        var context = await ResolveEmployeeContextAsync(cancellationToken);
        if (context is null) return EmployeeAccessRequired();
        return Ok(await Repository.QueryAsync(
            "SELECT e.EmployeeId,CONCAT(e.EmployeeNumber,N' - ',e.FirstName,N' ',e.LastName) AS EmployeeName FROM dbo.Employees e JOIN dbo.EmployeeStatuses es ON es.EmployeeStatusId=e.EmployeeStatusId WHERE e.CompanyId=@CompanyId AND e.IsDeleted=0 AND e.TerminationDate IS NULL AND es.StatusCode=N'ACTIVE' AND (@CanManage=1 OR e.EmployeeId=@EmployeeId) ORDER BY e.FirstName,e.LastName",
            cancellationToken, ("@CompanyId", context.CompanyId), ("@EmployeeId", context.EmployeeId), ("@CanManage", context.CanManage)));
    }

    [HttpGet("statuses")]
    public async Task<IActionResult> GetStatuses(CancellationToken cancellationToken)
    {
        var context = await ResolveEmployeeContextAsync(cancellationToken);
        if (context is null) return EmployeeAccessRequired();
        return Ok(await Repository.QueryAsync(
            "SELECT AttendanceStatusId,StatusCode,StatusName FROM dbo.AttendanceStatuses WHERE IsActive=1 ORDER BY StatusName",
            cancellationToken));
    }

    [HttpGet("shifts")]
    public async Task<IActionResult> GetShifts([FromQuery] bool activeOnly, CancellationToken cancellationToken)
    {
        var context = await ResolveEmployeeContextAsync(cancellationToken);
        if (context is null) return EmployeeAccessRequired();
        return Ok(await Repository.QueryAsync(
            "SELECT ShiftId,ShiftCode,ShiftName,StartTime,EndTime,IsActive FROM dbo.Shifts WHERE CompanyId=@CompanyId AND (IsActive=1 OR (@CanManage=1 AND @ActiveOnly=0)) ORDER BY ShiftName",
            cancellationToken, ("@CompanyId", context.CompanyId), ("@CanManage", context.CanManage), ("@ActiveOnly", activeOnly)));
    }

    [HttpPost("shifts")]
    public async Task<IActionResult> CreateShift(CreateShiftRequest request, CancellationToken cancellationToken)
    {
        var context = await ResolveEmployeeContextAsync(cancellationToken);
        if (context is null) return EmployeeAccessRequired();
        if (!context.CanManage) return ManagerAccessRequired();
        if (request.EndTime == request.StartTime) return BadRequest(new ProblemDetails { Title = "Shift start and end times must be different." });
        var row = await Repository.QuerySingleOrDefaultAsync(
            "INSERT dbo.Shifts (CompanyId,ShiftCode,ShiftName,StartTime,EndTime,IsActive) OUTPUT INSERTED.ShiftId,INSERTED.ShiftCode,INSERTED.ShiftName,INSERTED.StartTime,INSERTED.EndTime,INSERTED.IsActive VALUES (@CompanyId,@ShiftCode,@ShiftName,@StartTime,@EndTime,1)",
            cancellationToken, ("@CompanyId", context.CompanyId), ("@ShiftCode", request.ShiftCode),
            ("@ShiftName", request.ShiftName), ("@StartTime", request.StartTime), ("@EndTime", request.EndTime));
        return row is null ? Conflict() : Created($"/api/v1/attendance/shifts/{row["ShiftId"]}", row);
    }

    [HttpPut("shifts/{id:int}")]
    public async Task<IActionResult> UpdateShift(int id, UpdateShiftRequest request, CancellationToken cancellationToken)
    {
        var context = await ResolveEmployeeContextAsync(cancellationToken);
        if (context is null) return EmployeeAccessRequired();
        if (!context.CanManage) return ManagerAccessRequired();
        if (request.EndTime == request.StartTime) return BadRequest(new ProblemDetails { Title = "Shift start and end times must be different." });
        var row = await Repository.QuerySingleOrDefaultAsync(
            "UPDATE dbo.Shifts SET ShiftCode=@ShiftCode,ShiftName=@ShiftName,StartTime=@StartTime,EndTime=@EndTime,IsActive=@IsActive OUTPUT INSERTED.ShiftId,INSERTED.ShiftCode,INSERTED.ShiftName,INSERTED.StartTime,INSERTED.EndTime,INSERTED.IsActive WHERE ShiftId=@Id AND CompanyId=@CompanyId",
            cancellationToken, ("@Id", id), ("@CompanyId", context.CompanyId), ("@ShiftCode", request.ShiftCode),
            ("@ShiftName", request.ShiftName), ("@StartTime", request.StartTime),
            ("@EndTime", request.EndTime), ("@IsActive", request.IsActive));
        return row is null ? NotFound() : Ok(row);
    }

    [HttpGet("assignments")]
    public async Task<IActionResult> GetAssignments(CancellationToken cancellationToken)
    {
        var context = await ResolveEmployeeContextAsync(cancellationToken);
        if (context is null) return EmployeeAccessRequired();
        return Ok(await Repository.QueryAsync(
            "SELECT a.EmployeeShiftAssignmentId,a.EmployeeId,CONCAT(e.FirstName,N' ',e.LastName) AS EmployeeName,a.ShiftId,s.ShiftName,a.EffectiveFrom,a.EffectiveTo FROM dbo.EmployeeShiftAssignments a JOIN dbo.Employees e ON e.EmployeeId=a.EmployeeId JOIN dbo.Shifts s ON s.ShiftId=a.ShiftId WHERE e.CompanyId=@CompanyId AND s.CompanyId=@CompanyId AND (@CanManage=1 OR e.EmployeeId=@EmployeeId) ORDER BY a.EffectiveFrom DESC,e.FirstName,e.LastName",
            cancellationToken, ("@CompanyId", context.CompanyId), ("@EmployeeId", context.EmployeeId), ("@CanManage", context.CanManage)));
    }

    [HttpPost("assignments")]
    public async Task<IActionResult> CreateAssignment(CreateShiftAssignmentRequest request, CancellationToken cancellationToken)
    {
        var context = await ResolveEmployeeContextAsync(cancellationToken);
        if (context is null) return EmployeeAccessRequired();
        if (!context.CanManage) return ManagerAccessRequired();
        if (request.EffectiveTo is not null && request.EffectiveTo.Value.Date < request.EffectiveFrom.Date)
            return BadRequest(new ProblemDetails { Title = "Assignment end date cannot be before its start date." });
        if (!await IsValidAssignmentAsync(request.EmployeeId, request.ShiftId, request.EffectiveFrom, request.EffectiveTo, context.CompanyId, null, cancellationToken))
            return Conflict(new ProblemDetails { Title = "Employee or active shift is invalid, or the effective dates overlap another shift assignment." });
        var row = await Repository.QuerySingleOrDefaultAsync(
            "INSERT dbo.EmployeeShiftAssignments (EmployeeId,ShiftId,EffectiveFrom,EffectiveTo) OUTPUT INSERTED.EmployeeShiftAssignmentId,INSERTED.EmployeeId,INSERTED.ShiftId,INSERTED.EffectiveFrom,INSERTED.EffectiveTo VALUES (@EmployeeId,@ShiftId,@EffectiveFrom,@EffectiveTo)",
            cancellationToken, ("@EmployeeId", request.EmployeeId), ("@ShiftId", request.ShiftId),
            ("@EffectiveFrom", request.EffectiveFrom.Date), ("@EffectiveTo", request.EffectiveTo?.Date));
        return row is null ? Conflict() : Created($"/api/v1/attendance/assignments/{row["EmployeeShiftAssignmentId"]}", row);
    }

    [HttpPut("assignments/{id:long}")]
    public async Task<IActionResult> UpdateAssignment(long id, CreateShiftAssignmentRequest request, CancellationToken cancellationToken)
    {
        var context = await ResolveEmployeeContextAsync(cancellationToken);
        if (context is null) return EmployeeAccessRequired();
        if (!context.CanManage) return ManagerAccessRequired();
        if (request.EffectiveTo is not null && request.EffectiveTo.Value.Date < request.EffectiveFrom.Date)
            return BadRequest(new ProblemDetails { Title = "Assignment end date cannot be before its start date." });
        if (!await IsValidAssignmentAsync(request.EmployeeId, request.ShiftId, request.EffectiveFrom, request.EffectiveTo, context.CompanyId, id, cancellationToken))
            return Conflict(new ProblemDetails { Title = "Employee or active shift is invalid, or the effective dates overlap another shift assignment." });
        var row = await Repository.QuerySingleOrDefaultAsync(
            "UPDATE a SET EmployeeId=@EmployeeId,ShiftId=@ShiftId,EffectiveFrom=@EffectiveFrom,EffectiveTo=@EffectiveTo OUTPUT INSERTED.EmployeeShiftAssignmentId,INSERTED.EmployeeId,INSERTED.ShiftId,INSERTED.EffectiveFrom,INSERTED.EffectiveTo FROM dbo.EmployeeShiftAssignments a JOIN dbo.Employees e ON e.EmployeeId=a.EmployeeId WHERE a.EmployeeShiftAssignmentId=@Id AND e.CompanyId=@CompanyId",
            cancellationToken, ("@Id", id), ("@CompanyId", context.CompanyId), ("@EmployeeId", request.EmployeeId),
            ("@ShiftId", request.ShiftId), ("@EffectiveFrom", request.EffectiveFrom.Date), ("@EffectiveTo", request.EffectiveTo?.Date));
        return row is null ? NotFound() : Ok(row);
    }

    [HttpGet("records")]
    public async Task<IActionResult> GetRecords(
        [FromQuery] DateTime? from,
        [FromQuery] DateTime? to,
        [FromQuery] int? employeeId,
        CancellationToken cancellationToken)
    {
        var context = await ResolveEmployeeContextAsync(cancellationToken);
        if (context is null) return EmployeeAccessRequired();
        if (!context.CanManage && employeeId is not null && employeeId != context.EmployeeId) return Forbid();
        var startDate = (from ?? new DateTime(DateTime.UtcNow.Year, DateTime.UtcNow.Month, 1)).Date;
        var endDate = (to ?? DateTime.UtcNow).Date;
        if (endDate < startDate || (endDate - startDate).TotalDays > 366)
            return BadRequest(new ProblemDetails { Title = "Attendance date range must be valid and no longer than 367 days." });
        return Ok(await Repository.QueryAsync(
            "SELECT ar.AttendanceRecordId,ar.EmployeeId,CONCAT(e.FirstName,N' ',e.LastName) AS EmployeeName,ar.AttendanceDate,ar.ShiftId,s.ShiftName,ar.AttendanceStatusId,st.StatusName AS AttendanceStatus,ar.CheckInAt,ar.CheckOutAt,ar.WorkedMinutes,ar.OvertimeMinutes,ar.Notes FROM dbo.AttendanceRecords ar JOIN dbo.Employees e ON e.EmployeeId=ar.EmployeeId JOIN dbo.AttendanceStatuses st ON st.AttendanceStatusId=ar.AttendanceStatusId LEFT JOIN dbo.Shifts s ON s.ShiftId=ar.ShiftId WHERE e.CompanyId=@CompanyId AND e.IsDeleted=0 AND ar.AttendanceDate>=@From AND ar.AttendanceDate<=@To AND (@CanManage=1 OR ar.EmployeeId=@EmployeeId) AND (@RequestedEmployeeId IS NULL OR ar.EmployeeId=@RequestedEmployeeId) ORDER BY ar.AttendanceDate DESC,e.FirstName,e.LastName",
            cancellationToken, ("@CompanyId", context.CompanyId), ("@From", startDate), ("@To", endDate),
            ("@EmployeeId", context.EmployeeId), ("@CanManage", context.CanManage), ("@RequestedEmployeeId", employeeId)));
    }

    [HttpPost("records")]
    public async Task<IActionResult> CreateRecord(SaveAttendanceRecordRequest request, CancellationToken cancellationToken)
    {
        var context = await ResolveEmployeeContextAsync(cancellationToken);
        if (context is null) return EmployeeAccessRequired();
        var employeeId = context.CanManage ? request.EmployeeId : context.EmployeeId;
        return await SaveRecordAsync(employeeId, request, context, cancellationToken);
    }

    [HttpPut("records/{id:long}")]
    public async Task<IActionResult> UpdateRecord(long id, SaveAttendanceRecordRequest request, CancellationToken cancellationToken)
    {
        var context = await ResolveEmployeeContextAsync(cancellationToken);
        if (context is null) return EmployeeAccessRequired();
        var employeeId = context.CanManage ? request.EmployeeId : context.EmployeeId;
        var existing = await Repository.QuerySingleOrDefaultAsync(
            "SELECT ar.AttendanceRecordId FROM dbo.AttendanceRecords ar JOIN dbo.Employees e ON e.EmployeeId=ar.EmployeeId WHERE ar.AttendanceRecordId=@Id AND e.CompanyId=@CompanyId AND ((@CanManage=1 AND ar.EmployeeId=@RequestedEmployeeId) OR (@CanManage=0 AND ar.EmployeeId=@EmployeeId))",
            cancellationToken, ("@Id", id), ("@CompanyId", context.CompanyId), ("@CanManage", context.CanManage),
            ("@RequestedEmployeeId", employeeId), ("@EmployeeId", context.EmployeeId));
        if (existing is null) return NotFound();
        return await SaveRecordAsync(employeeId, request, context, cancellationToken);
    }

    [HttpGet("summary")]
    public async Task<IActionResult> GetSummary([FromQuery] DateTime? from, [FromQuery] DateTime? to, CancellationToken cancellationToken)
    {
        var context = await ResolveEmployeeContextAsync(cancellationToken);
        if (context is null) return EmployeeAccessRequired();
        var startDate = (from ?? new DateTime(DateTime.UtcNow.Year, DateTime.UtcNow.Month, 1)).Date;
        var endDate = (to ?? DateTime.UtcNow).Date;
        if (endDate < startDate || (endDate - startDate).TotalDays > 366)
            return BadRequest(new ProblemDetails { Title = "Attendance date range must be valid and no longer than 367 days." });
        return Ok(await Repository.QuerySingleOrDefaultAsync(
            "SELECT COUNT_BIG(*) AS RecordedDays,COUNT_BIG(CASE WHEN st.StatusCode=N'PRESENT' THEN 1 END) AS PresentDays,COUNT_BIG(CASE WHEN st.StatusCode=N'ABSENT' THEN 1 END) AS AbsentDays,COALESCE(SUM(ar.WorkedMinutes),0) AS WorkedMinutes,COALESCE(SUM(ar.OvertimeMinutes),0) AS OvertimeMinutes FROM dbo.AttendanceRecords ar JOIN dbo.Employees e ON e.EmployeeId=ar.EmployeeId JOIN dbo.AttendanceStatuses st ON st.AttendanceStatusId=ar.AttendanceStatusId WHERE e.CompanyId=@CompanyId AND ar.AttendanceDate>=@From AND ar.AttendanceDate<=@To AND (@CanManage=1 OR ar.EmployeeId=@EmployeeId)",
            cancellationToken, ("@CompanyId", context.CompanyId), ("@From", startDate), ("@To", endDate),
            ("@EmployeeId", context.EmployeeId), ("@CanManage", context.CanManage)));
    }

    [HttpGet("punches")]
    public async Task<IActionResult> GetPunches([FromQuery] int? employeeId, CancellationToken cancellationToken)
    {
        var context = await ResolveEmployeeContextAsync(cancellationToken);
        if (context is null) return EmployeeAccessRequired();
        if (!context.CanManage && employeeId is not null && employeeId != context.EmployeeId) return Forbid();
        return Ok(await Repository.QueryAsync(
            "SELECT p.AttendancePunchId,p.EmployeeId,CONCAT(e.FirstName,N' ',e.LastName) AS EmployeeName,p.PunchedAt,p.PunchType,p.Source,p.ExternalReference FROM dbo.AttendancePunches p JOIN dbo.Employees e ON e.EmployeeId=p.EmployeeId WHERE e.CompanyId=@CompanyId AND (@CanManage=1 OR p.EmployeeId=@EmployeeId) AND (@RequestedEmployeeId IS NULL OR p.EmployeeId=@RequestedEmployeeId) ORDER BY p.PunchedAt DESC OFFSET 0 ROWS FETCH NEXT 500 ROWS ONLY",
            cancellationToken, ("@CompanyId", context.CompanyId), ("@EmployeeId", context.EmployeeId),
            ("@CanManage", context.CanManage), ("@RequestedEmployeeId", employeeId)));
    }

    [HttpPost("punches")]
    public async Task<IActionResult> Punch(AttendancePunchRequest request, CancellationToken cancellationToken)
    {
        var context = await ResolveEmployeeContextAsync(cancellationToken);
        if (context is null) return EmployeeAccessRequired();
        var punchType = request.PunchType.Trim().ToUpperInvariant();
        if (punchType is not ("IN" or "OUT")) return BadRequest(new ProblemDetails { Title = "Punch type must be IN or OUT." });
        var row = await Repository.QuerySingleOrDefaultAsync(
            "DECLARE @PunchAt datetime2(0)=COALESCE(@PunchedAt,SYSUTCDATETIME()); DECLARE @WorkDate date=CONVERT(date,@PunchAt); DECLARE @OpenIn datetime2(0); DECLARE @ShiftId int; DECLARE @StatusId int=(SELECT AttendanceStatusId FROM dbo.AttendanceStatuses WHERE StatusCode=N'PRESENT' AND IsActive=1); IF @StatusId IS NULL THROW 51054,'Active PRESENT attendance status is not configured.',1; BEGIN TRY BEGIN TRANSACTION; IF @PunchType=N'IN' BEGIN IF EXISTS (SELECT 1 FROM dbo.AttendancePunches p0 WITH (UPDLOCK,HOLDLOCK) WHERE p0.EmployeeId=@EmployeeId AND p0.PunchType=N'IN' AND NOT EXISTS (SELECT 1 FROM dbo.AttendancePunches p2 WHERE p2.EmployeeId=p0.EmployeeId AND p2.PunchType=N'OUT' AND p2.PunchedAt>p0.PunchedAt)) THROW 51052,'An open check-in already exists. Check out before checking in again.',1; SET @ShiftId=(SELECT TOP (1) a.ShiftId FROM dbo.EmployeeShiftAssignments a JOIN dbo.Shifts s ON s.ShiftId=a.ShiftId AND s.IsActive=1 WHERE a.EmployeeId=@EmployeeId AND a.EffectiveFrom<=@WorkDate AND (a.EffectiveTo IS NULL OR a.EffectiveTo>=@WorkDate) ORDER BY a.EffectiveFrom DESC); INSERT dbo.AttendancePunches (EmployeeId,PunchedAt,PunchType,Source) VALUES (@EmployeeId,@PunchAt,N'IN',N'HRMS Web'); UPDATE dbo.AttendanceRecords SET ShiftId=COALESCE(@ShiftId,ShiftId),AttendanceStatusId=@StatusId,CheckInAt=@PunchAt,CheckOutAt=NULL,WorkedMinutes=NULL WHERE EmployeeId=@EmployeeId AND AttendanceDate=@WorkDate; IF @@ROWCOUNT=0 INSERT dbo.AttendanceRecords (EmployeeId,AttendanceDate,ShiftId,AttendanceStatusId,CheckInAt) VALUES (@EmployeeId,@WorkDate,@ShiftId,@StatusId,@PunchAt); END ELSE BEGIN SELECT TOP (1) @OpenIn=p.PunchedAt FROM dbo.AttendancePunches p WITH (UPDLOCK,HOLDLOCK) WHERE p.EmployeeId=@EmployeeId AND p.PunchType=N'IN' AND p.PunchedAt<=@PunchAt AND NOT EXISTS (SELECT 1 FROM dbo.AttendancePunches o WHERE o.EmployeeId=p.EmployeeId AND o.PunchType=N'OUT' AND o.PunchedAt>p.PunchedAt) ORDER BY p.PunchedAt DESC; IF @OpenIn IS NULL THROW 51053,'Check in before checking out.',1; IF @PunchAt<=@OpenIn THROW 51055,'Check-out time must be after check-in time.',1; INSERT dbo.AttendancePunches (EmployeeId,PunchedAt,PunchType,Source) VALUES (@EmployeeId,@PunchAt,N'OUT',N'HRMS Web'); UPDATE dbo.AttendanceRecords SET CheckOutAt=@PunchAt,WorkedMinutes=DATEDIFF(minute,CheckInAt,@PunchAt) WHERE EmployeeId=@EmployeeId AND AttendanceDate=CONVERT(date,@OpenIn); END; COMMIT TRANSACTION; SELECT TOP (1) AttendancePunchId,EmployeeId,PunchedAt,PunchType,Source FROM dbo.AttendancePunches WHERE EmployeeId=@EmployeeId AND PunchedAt=@PunchAt AND PunchType=@PunchType ORDER BY AttendancePunchId DESC; END TRY BEGIN CATCH IF XACT_STATE()<>0 ROLLBACK TRANSACTION; THROW; END CATCH",
            cancellationToken, ("@EmployeeId", context.EmployeeId), ("@PunchType", punchType), ("@PunchedAt", request.PunchedAt));
        return row is null ? Problem("Attendance punch could not be recorded.") : Ok(row);
    }

    private async Task<bool> IsValidAssignmentAsync(int employeeId, int shiftId, DateTime effectiveFrom, DateTime? effectiveTo, int companyId, long? excludedAssignmentId, CancellationToken cancellationToken)
    {
        var row = await Repository.QuerySingleOrDefaultAsync(
            "SELECT e.EmployeeId FROM dbo.Employees e JOIN dbo.EmployeeStatuses es ON es.EmployeeStatusId=e.EmployeeStatusId JOIN dbo.Shifts s ON s.ShiftId=@ShiftId AND s.CompanyId=e.CompanyId AND s.IsActive=1 WHERE e.EmployeeId=@EmployeeId AND e.CompanyId=@CompanyId AND e.IsDeleted=0 AND e.TerminationDate IS NULL AND es.StatusCode=N'ACTIVE' AND NOT EXISTS (SELECT 1 FROM dbo.EmployeeShiftAssignments a WHERE a.EmployeeId=e.EmployeeId AND (@ExcludedAssignmentId IS NULL OR a.EmployeeShiftAssignmentId<>@ExcludedAssignmentId) AND (@EffectiveTo IS NULL OR a.EffectiveFrom<=@EffectiveTo) AND (a.EffectiveTo IS NULL OR a.EffectiveTo>=@EffectiveFrom))",
            cancellationToken, ("@EmployeeId", employeeId), ("@ShiftId", shiftId), ("@CompanyId", companyId),
            ("@EffectiveFrom", effectiveFrom.Date), ("@EffectiveTo", effectiveTo?.Date), ("@ExcludedAssignmentId", excludedAssignmentId));
        return row is not null;
    }

    private async Task<IActionResult> SaveRecordAsync(int employeeId, SaveAttendanceRecordRequest request, HrmsEmployeeContext context, CancellationToken cancellationToken)
    {
        if (request.CheckInAt is not null && request.CheckOutAt is not null && request.CheckOutAt < request.CheckInAt)
            return BadRequest(new ProblemDetails { Title = "Check-out time cannot be earlier than check-in time." });
        var valid = await Repository.QuerySingleOrDefaultAsync(
            "SELECT e.EmployeeId FROM dbo.Employees e JOIN dbo.EmployeeStatuses es ON es.EmployeeStatusId=e.EmployeeStatusId JOIN dbo.AttendanceStatuses st ON st.AttendanceStatusId=@AttendanceStatusId AND st.IsActive=1 WHERE e.EmployeeId=@EmployeeId AND e.CompanyId=@CompanyId AND e.IsDeleted=0 AND e.TerminationDate IS NULL AND es.StatusCode=N'ACTIVE' AND (@ShiftId IS NULL OR EXISTS (SELECT 1 FROM dbo.Shifts s WHERE s.ShiftId=@ShiftId AND s.CompanyId=@CompanyId AND s.IsActive=1))",
            cancellationToken, ("@EmployeeId", employeeId), ("@CompanyId", context.CompanyId),
            ("@AttendanceStatusId", request.AttendanceStatusId), ("@ShiftId", request.ShiftId));
        if (valid is null) return BadRequest(new ProblemDetails { Title = "Employee, attendance status, or shift is invalid for this company." });
        var row = await Repository.QuerySingleOrDefaultAsync(
            "EXEC dbo.usp_Attendance_SaveDailyRecord @EmployeeId=@EmployeeId,@AttendanceDate=@AttendanceDate,@AttendanceStatusId=@AttendanceStatusId,@ShiftId=@ShiftId,@CheckInAt=@CheckInAt,@CheckOutAt=@CheckOutAt,@WorkedMinutes=@WorkedMinutes,@OvertimeMinutes=@OvertimeMinutes,@Notes=@Notes; SELECT ar.AttendanceRecordId,ar.EmployeeId,CONCAT(e.FirstName,N' ',e.LastName) AS EmployeeName,ar.AttendanceDate,ar.ShiftId,s.ShiftName,ar.AttendanceStatusId,st.StatusName AS AttendanceStatus,ar.CheckInAt,ar.CheckOutAt,ar.WorkedMinutes,ar.OvertimeMinutes,ar.Notes FROM dbo.AttendanceRecords ar JOIN dbo.Employees e ON e.EmployeeId=ar.EmployeeId JOIN dbo.AttendanceStatuses st ON st.AttendanceStatusId=ar.AttendanceStatusId LEFT JOIN dbo.Shifts s ON s.ShiftId=ar.ShiftId WHERE ar.EmployeeId=@EmployeeId AND ar.AttendanceDate=@AttendanceDate AND e.CompanyId=@CompanyId",
            cancellationToken, ("@EmployeeId", employeeId), ("@CompanyId", context.CompanyId),
            ("@AttendanceDate", request.AttendanceDate.Date), ("@AttendanceStatusId", request.AttendanceStatusId),
            ("@ShiftId", request.ShiftId), ("@CheckInAt", request.CheckInAt), ("@CheckOutAt", request.CheckOutAt),
            ("@WorkedMinutes", request.WorkedMinutes), ("@OvertimeMinutes", request.OvertimeMinutes), ("@Notes", request.Notes));
        return row is null ? Problem("Attendance record was saved but could not be retrieved.") : Ok(row);
    }
}

public sealed record CreateShiftRequest(
    [property: Required, StringLength(20)] string ShiftCode,
    [property: Required, StringLength(100)] string ShiftName,
    TimeSpan StartTime,
    TimeSpan EndTime);

public sealed record CreateShiftAssignmentRequest(
    [property: Range(1, int.MaxValue)] int EmployeeId,
    [property: Range(1, int.MaxValue)] int ShiftId,
    DateTime EffectiveFrom,
    DateTime? EffectiveTo);

public sealed record UpdateShiftRequest(
    [property: Required, StringLength(20)] string ShiftCode,
    [property: Required, StringLength(100)] string ShiftName,
    TimeSpan StartTime,
    TimeSpan EndTime,
    bool IsActive);

public sealed record SaveAttendanceRecordRequest(
    [property: Range(1, int.MaxValue)] int EmployeeId,
    DateTime AttendanceDate,
    [property: Range(1, int.MaxValue)] int AttendanceStatusId,
    int? ShiftId,
    DateTime? CheckInAt,
    DateTime? CheckOutAt,
    [property: Range(0, 1440)] int? WorkedMinutes,
    [property: Range(0, 1440)] int OvertimeMinutes,
    [property: StringLength(500)] string? Notes);

public sealed record AttendancePunchRequest(
    [property: Required, RegularExpression("^(IN|OUT)$", MatchTimeoutInMilliseconds = 250)] string PunchType,
    DateTime? PunchedAt);
