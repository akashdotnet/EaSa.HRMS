using EaSa.HRMS.DataLayer.Interface;
using Microsoft.AspNetCore.Mvc;

namespace EaSa.HRMS.API.Controllers;

[ApiController]
[Route("api/v1/employee-dashboard")]
public sealed class EmployeeDashboardController(IRecruitmentRepository repository) : HrmsEmployeeControllerBase(repository)
{
    [HttpGet("profile")]
    public async Task<IActionResult> GetProfile(CancellationToken cancellationToken)
    {
        var context = await ResolveEmployeeContextAsync(cancellationToken);
        if (context is null) return EmployeeAccessRequired();

        var employee = await Repository.QuerySingleOrDefaultAsync(
            "SELECT e.EmployeeId,e.EmployeeNumber,COALESCE(NULLIF(LTRIM(RTRIM(e.PreferredName)),N''),e.FirstName) AS FirstName,e.LastName,e.HireDate FROM dbo.Employees e WHERE e.EmployeeId=@EmployeeId AND e.CompanyId=@CompanyId AND e.IsDeleted=0 AND e.TerminationDate IS NULL",
            cancellationToken, ("@EmployeeId", context.EmployeeId), ("@CompanyId", context.CompanyId));

        return employee is null ? NotFound() : Ok(employee);
    }
}
