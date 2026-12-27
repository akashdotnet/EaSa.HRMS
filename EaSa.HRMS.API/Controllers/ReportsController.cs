using Microsoft.AspNetCore.Mvc;

namespace EaSa.HRMS.API.Controllers;

[ApiController]
[Route("api/v1/reports")]
public sealed class ReportsController : RouteScaffoldController
{
    [HttpGet("recruitment-summary")]
    public IActionResult GetRecruitmentSummary() => NotImplementedRoute();

    [HttpGet("source-analysis")]
    public IActionResult GetSourceAnalysis() => NotImplementedRoute();

    [HttpGet("recruiter-performance")]
    public IActionResult GetRecruiterPerformance() => NotImplementedRoute();

    [HttpGet("time-to-hire")]
    public IActionResult GetTimeToHire() => NotImplementedRoute();

    [HttpGet("offer-conversion")]
    public IActionResult GetOfferConversion() => NotImplementedRoute();

    [HttpGet("interview-analysis")]
    public IActionResult GetInterviewAnalysis() => NotImplementedRoute();

    [HttpGet("export/excel")]
    public IActionResult ExportExcel() => NotImplementedRoute();
}
