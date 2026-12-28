using System.ComponentModel.DataAnnotations;
using EaSa.HRMS.DataLayer.Interface;
using Microsoft.Data.SqlClient;
using Microsoft.AspNetCore.Mvc;

namespace EaSa.HRMS.API.Controllers;

[ApiController]
[Route("api/v1/leave")]
public sealed class LeaveController(IRecruitmentRepository repository) : HrmsEmployeeControllerBase(repository)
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
        var rows = await Repository.QueryAsync(
            "SELECT e.EmployeeId, CONCAT(e.EmployeeNumber, N' - ', e.FirstName, N' ', e.LastName) AS EmployeeName FROM dbo.Employees e JOIN dbo.EmployeeStatuses es ON es.EmployeeStatusId=e.EmployeeStatusId WHERE e.CompanyId=@CompanyId AND e.IsDeleted=0 AND e.TerminationDate IS NULL AND es.StatusCode=N'ACTIVE' AND (@CanManage=1 OR e.EmployeeId=@EmployeeId) ORDER BY e.FirstName,e.LastName",
            cancellationToken, ("@CompanyId", context.CompanyId), ("@EmployeeId", context.EmployeeId), ("@CanManage", context.CanManage));
        return Ok(rows);
    }

    [HttpGet("types")]
    public async Task<IActionResult> GetLeaveTypes([FromQuery] bool activeOnly, CancellationToken cancellationToken)
    {
        var context = await ResolveEmployeeContextAsync(cancellationToken);
        if (context is null) return EmployeeAccessRequired();
        return Ok(await Repository.QueryAsync(
            "SELECT LeaveTypeId, LeaveCode, LeaveName, IsPaid, RequiresApproval, IsActive FROM dbo.LeaveTypes WHERE CompanyId=@CompanyId AND (IsActive=1 OR (@CanManage=1 AND @ActiveOnly=0)) ORDER BY LeaveName",
            cancellationToken, ("@CompanyId", context.CompanyId), ("@CanManage", context.CanManage), ("@ActiveOnly", activeOnly)));
    }

    [HttpPost("types")]
    public async Task<IActionResult> CreateLeaveType(CreateLeaveTypeRequest request, CancellationToken cancellationToken)
    {
        var context = await ResolveEmployeeContextAsync(cancellationToken);
        if (context is null) return EmployeeAccessRequired();
        if (!context.CanManage) return ManagerAccessRequired();
        if (await Repository.QuerySingleOrDefaultAsync("SELECT LeaveTypeId FROM dbo.LeaveTypes WHERE CompanyId=@CompanyId AND LeaveCode=@LeaveCode", cancellationToken, ("@CompanyId", context.CompanyId), ("@LeaveCode", request.LeaveCode)) is not null)
            return Conflict(new ProblemDetails { Title = "A leave type with this code already exists for the company." });
        var row = await Repository.QuerySingleOrDefaultAsync(
            "INSERT dbo.LeaveTypes (CompanyId,LeaveCode,LeaveName,IsPaid,RequiresApproval,IsActive) OUTPUT INSERTED.LeaveTypeId,INSERTED.LeaveCode,INSERTED.LeaveName,INSERTED.IsPaid,INSERTED.RequiresApproval,INSERTED.IsActive VALUES (@CompanyId,@LeaveCode,@LeaveName,@IsPaid,@RequiresApproval,@IsActive)",
            cancellationToken, ("@CompanyId", context.CompanyId), ("@LeaveCode", request.LeaveCode),
            ("@LeaveName", request.LeaveName), ("@IsPaid", request.IsPaid), ("@RequiresApproval", request.RequiresApproval), ("@IsActive", request.IsActive));
        return row is null ? Conflict() : Created($"/api/v1/leave/types/{row["LeaveTypeId"]}", row);
    }

    [HttpPut("types/{id:int}")]
    public async Task<IActionResult> UpdateLeaveType(int id, UpdateLeaveTypeRequest request, CancellationToken cancellationToken)
    {
        var context = await ResolveEmployeeContextAsync(cancellationToken);
        if (context is null) return EmployeeAccessRequired();
        if (!context.CanManage) return ManagerAccessRequired();
        if (await Repository.QuerySingleOrDefaultAsync("SELECT LeaveTypeId FROM dbo.LeaveTypes WHERE CompanyId=@CompanyId AND LeaveCode=@LeaveCode AND LeaveTypeId<>@Id", cancellationToken, ("@CompanyId", context.CompanyId), ("@LeaveCode", request.LeaveCode), ("@Id", id)) is not null)
            return Conflict(new ProblemDetails { Title = "A leave type with this code already exists for the company." });
        var row = await Repository.QuerySingleOrDefaultAsync(
            "UPDATE dbo.LeaveTypes SET LeaveCode=@LeaveCode,LeaveName=@LeaveName,IsPaid=@IsPaid,RequiresApproval=@RequiresApproval,IsActive=@IsActive OUTPUT INSERTED.LeaveTypeId,INSERTED.LeaveCode,INSERTED.LeaveName,INSERTED.IsPaid,INSERTED.RequiresApproval,INSERTED.IsActive WHERE LeaveTypeId=@Id AND CompanyId=@CompanyId",
            cancellationToken, ("@Id", id), ("@CompanyId", context.CompanyId), ("@LeaveCode", request.LeaveCode),
            ("@LeaveName", request.LeaveName), ("@IsPaid", request.IsPaid),
            ("@RequiresApproval", request.RequiresApproval), ("@IsActive", request.IsActive));
        return row is null ? NotFound() : Ok(row);
    }

    [HttpGet("balances")]
    public async Task<IActionResult> GetBalances([FromQuery] int? employeeId, CancellationToken cancellationToken)
    {
        var context = await ResolveEmployeeContextAsync(cancellationToken);
        if (context is null) return EmployeeAccessRequired();
        if (!context.CanManage && employeeId is not null && employeeId != context.EmployeeId) return Forbid();
        var rows = await Repository.QueryAsync(
            "SELECT e.EmployeeId,CONCAT(e.FirstName,N' ',e.LastName) AS EmployeeName,lt.LeaveTypeId,lt.LeaveName AS LeaveTypeName,CONVERT(decimal(10,2),COALESCE(balance.AvailableDays,0)) AS AvailableDays,CONVERT(decimal(10,2),COALESCE(pending.PendingDays,0)) AS PendingDays FROM dbo.Employees e JOIN dbo.EmployeeStatuses es ON es.EmployeeStatusId=e.EmployeeStatusId AND es.StatusCode=N'ACTIVE' CROSS JOIN dbo.LeaveTypes lt OUTER APPLY (SELECT SUM(t.DaysChange) AS AvailableDays FROM dbo.LeaveBalanceTransactions t WHERE t.EmployeeId=e.EmployeeId AND t.LeaveTypeId=lt.LeaveTypeId AND t.EffectiveDate<=CONVERT(date,SYSUTCDATETIME())) balance OUTER APPLY (SELECT SUM(r.RequestedDays) AS PendingDays FROM dbo.LeaveRequests r WHERE r.EmployeeId=e.EmployeeId AND r.LeaveTypeId=lt.LeaveTypeId AND r.RequestStatus=N'PENDING') pending WHERE e.CompanyId=@CompanyId AND e.IsDeleted=0 AND lt.CompanyId=e.CompanyId AND lt.IsActive=1 AND (@RequestedEmployeeId IS NULL OR e.EmployeeId=@RequestedEmployeeId) AND (@CanManage=1 OR e.EmployeeId=@EmployeeId) ORDER BY e.FirstName,e.LastName,lt.LeaveName",
            cancellationToken, ("@CompanyId", context.CompanyId), ("@EmployeeId", context.EmployeeId), ("@CanManage", context.CanManage), ("@RequestedEmployeeId", employeeId));
        return Ok(rows);
    }

    [HttpGet("balances/transactions")]
    public async Task<IActionResult> GetBalanceTransactions(CancellationToken cancellationToken)
    {
        var context = await ResolveEmployeeContextAsync(cancellationToken);
        if (context is null) return EmployeeAccessRequired();
        return Ok(await Repository.QueryAsync(
            "SELECT t.LeaveBalanceTransactionId,t.EmployeeId,CONCAT(e.FirstName,N' ',e.LastName) AS EmployeeName,t.LeaveTypeId,lt.LeaveName AS LeaveTypeName,t.EffectiveDate,t.DaysChange,t.TransactionType,t.LeaveRequestId,t.Notes,t.CreatedAt FROM dbo.LeaveBalanceTransactions t JOIN dbo.Employees e ON e.EmployeeId=t.EmployeeId JOIN dbo.LeaveTypes lt ON lt.LeaveTypeId=t.LeaveTypeId WHERE e.CompanyId=@CompanyId AND (@CanManage=1 OR e.EmployeeId=@EmployeeId) ORDER BY t.EffectiveDate DESC,t.LeaveBalanceTransactionId DESC",
            cancellationToken, ("@CompanyId", context.CompanyId), ("@EmployeeId", context.EmployeeId), ("@CanManage", context.CanManage)));
    }

    [HttpPost("balances/transactions")]
    public async Task<IActionResult> PostBalanceTransaction(PostLeaveBalanceRequest request, CancellationToken cancellationToken)
    {
        var context = await ResolveEmployeeContextAsync(cancellationToken);
        if (context is null) return EmployeeAccessRequired();
        if (!context.CanManage) return ManagerAccessRequired();
        if (request.DaysChange == 0) return BadRequest(new ProblemDetails { Title = "Balance adjustment must change the leave balance." });
        var employeeId = request.EmployeeId;
        var row = await Repository.QuerySingleOrDefaultAsync(
            "DECLARE @TransactionId bigint; EXEC dbo.usp_Leave_PostBalanceTransaction @EmployeeId=@EmployeeId,@LeaveTypeId=@LeaveTypeId,@EffectiveDate=@EffectiveDate,@DaysChange=@DaysChange,@TransactionType=@TransactionType,@Notes=@Notes,@LeaveBalanceTransactionId=@TransactionId OUTPUT; SELECT t.LeaveBalanceTransactionId,t.EmployeeId,t.LeaveTypeId,t.EffectiveDate,t.DaysChange,t.TransactionType,t.Notes,t.CreatedAt FROM dbo.LeaveBalanceTransactions t WHERE t.LeaveBalanceTransactionId=@TransactionId AND t.EmployeeId IN (SELECT EmployeeId FROM dbo.Employees WHERE CompanyId=@CompanyId)",
            cancellationToken, ("@EmployeeId", employeeId), ("@CompanyId", context.CompanyId),
            ("@LeaveTypeId", request.LeaveTypeId), ("@EffectiveDate", request.EffectiveDate.Date),
            ("@DaysChange", request.DaysChange), ("@TransactionType", request.TransactionType), ("@Notes", request.Notes));
        return row is null ? BadRequest(new ProblemDetails { Title = "Employee or active leave type was not found for this company." }) : Ok(row);
    }

    [HttpGet("requests")]
    public async Task<IActionResult> GetRequests([FromQuery] int? employeeId, CancellationToken cancellationToken)
    {
        var context = await ResolveEmployeeContextAsync(cancellationToken);
        if (context is null) return EmployeeAccessRequired();
        if (!context.CanManage && employeeId is not null && employeeId != context.EmployeeId) return Forbid();
        return Ok(await Repository.QueryAsync(
            "SELECT r.LeaveRequestId,r.EmployeeId,CONCAT(e.FirstName,N' ',e.LastName) AS EmployeeName,r.LeaveTypeId,lt.LeaveName AS LeaveTypeName,r.StartDate,r.EndDate,r.RequestedDays,r.Reason,r.RequestStatus,r.ApprovedByEmployeeId,CONCAT(a.FirstName,N' ',a.LastName) AS ApproverName,r.DecisionAt,r.DecisionNote,r.RequestedAt FROM dbo.LeaveRequests r JOIN dbo.Employees e ON e.EmployeeId=r.EmployeeId JOIN dbo.LeaveTypes lt ON lt.LeaveTypeId=r.LeaveTypeId LEFT JOIN dbo.Employees a ON a.EmployeeId=r.ApprovedByEmployeeId WHERE e.CompanyId=@CompanyId AND (@RequestedEmployeeId IS NULL OR r.EmployeeId=@RequestedEmployeeId) AND (@CanManage=1 OR r.EmployeeId=@EmployeeId) ORDER BY r.RequestedAt DESC",
            cancellationToken, ("@CompanyId", context.CompanyId), ("@EmployeeId", context.EmployeeId), ("@CanManage", context.CanManage), ("@RequestedEmployeeId", employeeId)));
    }

    [HttpPost("requests")]
    public async Task<IActionResult> SubmitRequest(SubmitLeaveRequest request, CancellationToken cancellationToken)
    {
        var context = await ResolveEmployeeContextAsync(cancellationToken);
        if (context is null) return EmployeeAccessRequired();
        var employeeId = context.CanManage ? request.EmployeeId : context.EmployeeId;
        if (request.EndDate.Date < request.StartDate.Date) return BadRequest(new ProblemDetails { Title = "Leave end date cannot be before its start date." });
        var validRequest = await Repository.QuerySingleOrDefaultAsync(
            "SELECT e.EmployeeId FROM dbo.Employees e JOIN dbo.EmployeeStatuses es ON es.EmployeeStatusId=e.EmployeeStatusId JOIN dbo.LeaveTypes lt ON lt.CompanyId=e.CompanyId AND lt.LeaveTypeId=@LeaveTypeId AND lt.IsActive=1 WHERE e.EmployeeId=@EmployeeId AND e.CompanyId=@CompanyId AND e.IsDeleted=0 AND e.TerminationDate IS NULL AND es.StatusCode=N'ACTIVE'",
            cancellationToken, ("@EmployeeId", employeeId), ("@CompanyId", context.CompanyId), ("@LeaveTypeId", request.LeaveTypeId));
        if (validRequest is null) return BadRequest(new ProblemDetails { Title = "Employee or active leave type is invalid for this company." });
        Dictionary<string, object?>? row;
        try
        {
            row = await Repository.QuerySingleOrDefaultAsync(
                "DECLARE @RequestId bigint; EXEC dbo.usp_Leave_SubmitRequest @EmployeeId=@EmployeeId,@LeaveTypeId=@LeaveTypeId,@StartDate=@StartDate,@EndDate=@EndDate,@RequestedDays=@RequestedDays,@Reason=@Reason,@LeaveRequestId=@RequestId OUTPUT; SELECT r.LeaveRequestId,r.EmployeeId,CONCAT(e.FirstName,N' ',e.LastName) AS EmployeeName,r.LeaveTypeId,lt.LeaveName AS LeaveTypeName,r.StartDate,r.EndDate,r.RequestedDays,r.Reason,r.RequestStatus,r.RequestedAt FROM dbo.LeaveRequests r JOIN dbo.Employees e ON e.EmployeeId=r.EmployeeId JOIN dbo.LeaveTypes lt ON lt.LeaveTypeId=r.LeaveTypeId WHERE r.LeaveRequestId=@RequestId AND e.CompanyId=@CompanyId",
                cancellationToken, ("@EmployeeId", employeeId), ("@CompanyId", context.CompanyId),
                ("@LeaveTypeId", request.LeaveTypeId), ("@StartDate", request.StartDate.Date),
                ("@EndDate", request.EndDate.Date), ("@RequestedDays", request.RequestedDays), ("@Reason", request.Reason));
        }
        catch (SqlException exception) when (exception.Number == 51032)
        {
            return Conflict(new ProblemDetails { Title = "Leave dates overlap another pending or approved request." });
        }
        catch (SqlException exception) when (exception.Number == 51033)
        {
            return Conflict(new ProblemDetails { Title = "Insufficient leave balance for this request." });
        }
        return row is null ? BadRequest(new ProblemDetails { Title = "The leave request could not be submitted for this employee and leave type." }) : Created($"/api/v1/leave/requests/{row["LeaveRequestId"]}", row);
    }

    [HttpPost("requests/{id:long}/approve")]
    public Task<IActionResult> ApproveRequest(long id, LeaveDecisionRequest? request, CancellationToken cancellationToken) => DecideRequest(id, "APPROVED", request?.DecisionNote, cancellationToken);

    [HttpPost("requests/{id:long}/reject")]
    public Task<IActionResult> RejectRequest(long id, LeaveDecisionRequest? request, CancellationToken cancellationToken) => DecideRequest(id, "REJECTED", request?.DecisionNote, cancellationToken);

    [HttpPost("requests/{id:long}/cancel")]
    public async Task<IActionResult> CancelRequest(long id, CancellationToken cancellationToken)
    {
        var context = await ResolveEmployeeContextAsync(cancellationToken);
        if (context is null) return EmployeeAccessRequired();
        var row = await Repository.QuerySingleOrDefaultAsync(
            "DECLARE @Changed TABLE (LeaveRequestId bigint,EmployeeId int); BEGIN TRANSACTION; UPDATE r SET RequestStatus=N'CANCELLED',DecisionAt=SYSUTCDATETIME(),DecisionNote=N'Cancelled by employee' OUTPUT INSERTED.LeaveRequestId,INSERTED.EmployeeId INTO @Changed FROM dbo.LeaveRequests r JOIN dbo.Employees e ON e.EmployeeId=r.EmployeeId WHERE r.LeaveRequestId=@Id AND r.EmployeeId=@EmployeeId AND e.CompanyId=@CompanyId AND r.RequestStatus=N'PENDING'; IF EXISTS (SELECT 1 FROM @Changed) INSERT dbo.LeaveApprovalHistory (LeaveRequestId,ActionByEmployeeId,Action,Comments) SELECT LeaveRequestId,@EmployeeId,N'CANCELLED',N'Cancelled by employee' FROM @Changed; COMMIT TRANSACTION; SELECT r.LeaveRequestId,r.RequestStatus,r.DecisionAt,r.DecisionNote FROM dbo.LeaveRequests r JOIN @Changed c ON c.LeaveRequestId=r.LeaveRequestId",
            cancellationToken, ("@Id", id), ("@EmployeeId", context.EmployeeId), ("@CompanyId", context.CompanyId));
        return row is null ? Conflict(new ProblemDetails { Title = "Only your pending leave requests can be cancelled." }) : Ok(row);
    }

    [HttpGet("requests/{id:long}/history")]
    public async Task<IActionResult> GetRequestHistory(long id, CancellationToken cancellationToken)
    {
        var context = await ResolveEmployeeContextAsync(cancellationToken);
        if (context is null) return EmployeeAccessRequired();
        var rows = await Repository.QueryAsync(
            "SELECT h.LeaveApprovalHistoryId,h.LeaveRequestId,h.ActionByEmployeeId,CONCAT(e.FirstName,N' ',e.LastName) AS ActionByName,h.Action,h.ActionAt,h.Comments FROM dbo.LeaveApprovalHistory h JOIN dbo.Employees e ON e.EmployeeId=h.ActionByEmployeeId JOIN dbo.LeaveRequests r ON r.LeaveRequestId=h.LeaveRequestId JOIN dbo.Employees owner ON owner.EmployeeId=r.EmployeeId WHERE h.LeaveRequestId=@Id AND owner.CompanyId=@CompanyId AND (@CanManage=1 OR owner.EmployeeId=@EmployeeId) ORDER BY h.ActionAt",
            cancellationToken, ("@Id", id), ("@CompanyId", context.CompanyId), ("@EmployeeId", context.EmployeeId), ("@CanManage", context.CanManage));
        return rows.Count == 0 ? NotFound() : Ok(rows);
    }

    private async Task<IActionResult> DecideRequest(long id, string decision, string? decisionNote, CancellationToken cancellationToken)
    {
        var context = await ResolveEmployeeContextAsync(cancellationToken);
        if (context is null) return EmployeeAccessRequired();
        if (!context.CanManage) return ManagerAccessRequired();
        var belongsToCompany = await Repository.QuerySingleOrDefaultAsync(
            "SELECT r.LeaveRequestId FROM dbo.LeaveRequests r JOIN dbo.Employees e ON e.EmployeeId=r.EmployeeId WHERE r.LeaveRequestId=@Id AND e.CompanyId=@CompanyId",
            cancellationToken, ("@Id", id), ("@CompanyId", context.CompanyId));
        if (belongsToCompany is null) return NotFound();
        Dictionary<string, object?>? row;
        try
        {
            row = await Repository.QuerySingleOrDefaultAsync(
                "EXEC dbo.usp_Leave_DecideRequest @LeaveRequestId=@Id,@ApproverEmployeeId=@ApproverEmployeeId,@Decision=@Decision,@DecisionNote=@DecisionNote; SELECT r.LeaveRequestId,r.EmployeeId,r.RequestStatus,r.ApprovedByEmployeeId,r.DecisionAt,r.DecisionNote FROM dbo.LeaveRequests r JOIN dbo.Employees e ON e.EmployeeId=r.EmployeeId WHERE r.LeaveRequestId=@Id AND e.CompanyId=@CompanyId",
                cancellationToken, ("@Id", id), ("@ApproverEmployeeId", context.EmployeeId),
                ("@Decision", decision), ("@DecisionNote", decisionNote), ("@CompanyId", context.CompanyId));
        }
        catch (SqlException exception) when (exception.Number == 51041)
        {
            return Conflict(new ProblemDetails { Title = "This leave request is no longer pending." });
        }
        catch (SqlException exception) when (exception.Number == 51043)
        {
            return Conflict(new ProblemDetails { Title = "Insufficient leave balance to approve this request." });
        }
        return row is null ? NotFound() : Ok(row);
    }
}

public sealed record CreateLeaveTypeRequest(
    [property: Required, StringLength(20)] string LeaveCode,
    [property: Required, StringLength(100)] string LeaveName,
    bool IsPaid = true,
    bool RequiresApproval = true,
    bool IsActive = true);

public sealed record UpdateLeaveTypeRequest(
    [property: Required, StringLength(20)] string LeaveCode,
    [property: Required, StringLength(100)] string LeaveName,
    bool IsPaid,
    bool RequiresApproval,
    bool IsActive);

public sealed record SubmitLeaveRequest(
    [property: Range(1, int.MaxValue)] int EmployeeId,
    [property: Range(1, int.MaxValue)] int LeaveTypeId,
    DateTime StartDate,
    DateTime EndDate,
    [property: Range(typeof(decimal), "0.01", "366")] decimal RequestedDays,
    [property: StringLength(1000)] string? Reason);

public sealed record LeaveDecisionRequest([property: StringLength(1000)] string? DecisionNote);

public sealed record PostLeaveBalanceRequest(
    [property: Range(1, int.MaxValue)] int EmployeeId,
    [property: Range(1, int.MaxValue)] int LeaveTypeId,
    DateTime EffectiveDate,
    decimal DaysChange,
    [property: RegularExpression("^(GRANT|ADJUSTMENT)$")] string TransactionType,
    [property: StringLength(500)] string? Notes);
