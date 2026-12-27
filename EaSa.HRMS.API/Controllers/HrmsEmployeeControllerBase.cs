using System.Security.Claims;
using EaSa.HRMS.DataLayer.Interface;
using Microsoft.AspNetCore.Mvc;

namespace EaSa.HRMS.API.Controllers;

public abstract class HrmsEmployeeControllerBase(IRecruitmentRepository repository) : ControllerBase
{
    protected IRecruitmentRepository Repository { get; } = repository;

    protected async Task<HrmsEmployeeContext?> ResolveEmployeeContextAsync(CancellationToken cancellationToken)
    {
        if (!long.TryParse(User.FindFirstValue(ClaimTypes.NameIdentifier), out var userId)
            || !long.TryParse(User.FindFirstValue("company_id"), out var recruitmentCompanyId)
            || string.IsNullOrWhiteSpace(User.FindFirstValue(ClaimTypes.Email)))
        {
            return null;
        }

        var row = await Repository.QuerySingleOrDefaultAsync(
            "SELECT TOP (1) e.EmployeeId, e.CompanyId, CASE WHEN EXISTS (SELECT 1 FROM recruitment.UserRoles ur JOIN recruitment.Roles r ON r.RoleId = ur.RoleId WHERE ur.UserId = u.UserId AND r.IsActive = 1 AND r.RoleName IN (N'HR Admin', N'HR Manager', N'Administrator', N'Admin', N'Hiring Manager')) THEN CONVERT(bit, 1) ELSE CONVERT(bit, 0) END AS CanManage FROM recruitment.Users u JOIN recruitment.Companies rc ON rc.CompanyId = u.CompanyId JOIN dbo.Companies hc ON UPPER(LTRIM(RTRIM(hc.CompanyCode))) = UPPER(LTRIM(RTRIM(rc.Code))) AND hc.IsActive = 1 JOIN dbo.Employees e ON e.CompanyId = hc.CompanyId JOIN dbo.EmployeeStatuses es ON es.EmployeeStatusId = e.EmployeeStatusId AND es.StatusCode = N'ACTIVE' WHERE u.UserId = @UserId AND u.CompanyId = @RecruitmentCompanyId AND (e.CompanyEmail = @Email OR e.PersonalEmail = @Email) AND e.IsDeleted = 0 AND e.TerminationDate IS NULL ORDER BY CASE WHEN e.CompanyEmail = @Email THEN 0 ELSE 1 END, e.EmployeeId",
            cancellationToken,
            ("@UserId", userId),
            ("@RecruitmentCompanyId", recruitmentCompanyId),
            ("@Email", User.FindFirstValue(ClaimTypes.Email)!));

        if (row is null) return null;
        return new HrmsEmployeeContext(
            Convert.ToInt32(row["EmployeeId"]),
            Convert.ToInt32(row["CompanyId"]),
            Convert.ToBoolean(row["CanManage"]));
    }

    protected ObjectResult EmployeeAccessRequired() => StatusCode(
        StatusCodes.Status403Forbidden,
        new ProblemDetails
        {
            Status = StatusCodes.Status403Forbidden,
            Title = "HR employee access is not configured for this account.",
            Detail = "Link the signed-in recruitment user to an active HR employee with the same company email, and ensure the recruitment and HR company codes match."
        });

    protected ObjectResult ManagerAccessRequired() => StatusCode(
        StatusCodes.Status403Forbidden,
        new ProblemDetails
        {
            Status = StatusCodes.Status403Forbidden,
            Title = "HR manager access is required.",
            Detail = "This action is available to HR Admin, HR Manager, Administrator, or Hiring Manager roles."
        });

    protected static int ToInt(Dictionary<string, object?> row, string key) => Convert.ToInt32(row[key]);
}

public sealed record HrmsEmployeeContext(int EmployeeId, int CompanyId, bool CanManage);
