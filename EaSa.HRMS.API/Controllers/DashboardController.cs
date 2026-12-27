using System.Security.Claims;
using EaSa.HRMS.DataLayer.Interface;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace EaSa.HRMS.API.Controllers;

[ApiController]
[Authorize]
[Route("api/v1/dashboard")]
public sealed class DashboardController(IRecruitmentDashboardRepository dashboardRepository) : ControllerBase
{
    [HttpGet("summary")]
    public async Task<IActionResult> GetSummary(CancellationToken cancellationToken)
    {
        if (!TryGetCompanyId(out var companyId)) return Forbid();
        return Ok(await dashboardRepository.GetSummaryAsync(companyId, cancellationToken));
    }

    [HttpGet("recruitment-trends")]
    public async Task<IActionResult> GetRecruitmentTrends(CancellationToken cancellationToken)
    {
        if (!TryGetCompanyId(out var companyId)) return Forbid();
        return Ok(await dashboardRepository.GetTrendsAsync(companyId, cancellationToken));
    }

    [HttpGet("job-status")]
    public async Task<IActionResult> GetJobStatus(CancellationToken cancellationToken)
    {
        if (!TryGetCompanyId(out var companyId)) return Forbid();
        return Ok(await dashboardRepository.GetJobStatusAsync(companyId, cancellationToken));
    }

    [HttpGet("application-funnel")]
    public async Task<IActionResult> GetApplicationFunnel(CancellationToken cancellationToken)
    {
        if (!TryGetCompanyId(out var companyId)) return Forbid();
        return Ok(await dashboardRepository.GetApplicationFunnelAsync(companyId, cancellationToken));
    }

    [HttpGet("recruiter-performance")]
    public async Task<IActionResult> GetRecruiterPerformance(CancellationToken cancellationToken)
    {
        if (!TryGetCompanyId(out var companyId)) return Forbid();
        return Ok(await dashboardRepository.GetRecruiterPerformanceAsync(companyId, cancellationToken));
    }

    [HttpGet("recent-applications")]
    public async Task<IActionResult> GetRecentApplications(CancellationToken cancellationToken)
    {
        if (!TryGetCompanyId(out var companyId)) return Forbid();
        return Ok(await dashboardRepository.GetRecentApplicationsAsync(companyId, cancellationToken));
    }

    [HttpGet("upcoming-interviews")]
    public async Task<IActionResult> GetUpcomingInterviews(CancellationToken cancellationToken)
    {
        if (!TryGetCompanyId(out var companyId)) return Forbid();
        return Ok(await dashboardRepository.GetUpcomingInterviewsAsync(companyId, cancellationToken));
    }

    private bool TryGetCompanyId(out long companyId) =>
        long.TryParse(User.FindFirstValue("company_id"), out companyId) && companyId > 0;
}
