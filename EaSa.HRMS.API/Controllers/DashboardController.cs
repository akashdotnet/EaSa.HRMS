using Microsoft.AspNetCore.Mvc;

namespace EaSa.HRMS.API.Controllers;

[ApiController]
[Route("api/v1/dashboard")]
public sealed class DashboardController : RouteScaffoldController
{
    [HttpGet("summary")]
    public IActionResult GetSummary() => NotImplementedRoute();

    [HttpGet("recruitment-trends")]
    public IActionResult GetRecruitmentTrends() => NotImplementedRoute();

    [HttpGet("job-status")]
    public IActionResult GetJobStatus() => NotImplementedRoute();

    [HttpGet("application-funnel")]
    public IActionResult GetApplicationFunnel() => NotImplementedRoute();

    [HttpGet("recruiter-performance")]
    public IActionResult GetRecruiterPerformance() => NotImplementedRoute();

    [HttpGet("upcoming-interviews")]
    public IActionResult GetUpcomingInterviews() => NotImplementedRoute();
}
