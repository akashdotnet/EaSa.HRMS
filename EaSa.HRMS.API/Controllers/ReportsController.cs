using System.Text;
using EaSa.HRMS.DataLayer.Interface;
using Microsoft.AspNetCore.Mvc;

namespace EaSa.HRMS.API.Controllers;

[ApiController]
[Route("api/v1/reports")]
public sealed class ReportsController(IRecruitmentRepository repository) : ControllerBase
{
    [HttpGet("recruitment-summary")]
    public async Task<IActionResult> GetRecruitmentSummary(CancellationToken ct)
    {
        var row = await repository.QuerySingleOrDefaultAsync("SELECT (SELECT COUNT(*) FROM recruitment.JobRequisitions) AS Requisitions, (SELECT COUNT(*) FROM recruitment.Jobs) AS Jobs, (SELECT COUNT(*) FROM recruitment.Candidates) AS Candidates, (SELECT COUNT(*) FROM recruitment.Applications) AS Applications, (SELECT COUNT(*) FROM recruitment.Offers) AS Offers", ct);
        return Ok(row);
    }

    [HttpGet("source-analysis")]
    public Task<IReadOnlyList<Dictionary<string, object?>>> GetSourceAnalysis(CancellationToken ct) => repository.QueryAsync("SELECT Source, COUNT(*) AS CandidateCount FROM recruitment.Candidates GROUP BY Source ORDER BY CandidateCount DESC", ct);

    [HttpGet("recruiter-performance")]
    public Task<IReadOnlyList<Dictionary<string, object?>>> GetRecruiterPerformance(CancellationToken ct) => repository.QueryAsync("SELECT u.UserId, u.Name AS RecruiterName, COUNT(a.ApplicationId) AS Applications, SUM(CASE WHEN a.Status='Hired' THEN 1 ELSE 0 END) AS Hires FROM recruitment.ApplicationAssignments aa JOIN recruitment.Users u ON u.UserId=aa.RecruiterId JOIN recruitment.Applications a ON a.ApplicationId=aa.ApplicationId GROUP BY u.UserId, u.Name ORDER BY Applications DESC", ct);

    [HttpGet("time-to-hire")]
    public Task<IReadOnlyList<Dictionary<string, object?>>> GetTimeToHire(CancellationToken ct) => repository.QueryAsync("SELECT j.JobId, j.JobTitle, AVG(CAST(DATEDIFF(day, a.AppliedAtUtc, o.CreatedAtUtc) AS DECIMAL(10,2))) AS AverageDaysToOffer FROM recruitment.Applications a JOIN recruitment.Jobs j ON j.JobId=a.JobId JOIN recruitment.Offers o ON o.ApplicationId=a.ApplicationId GROUP BY j.JobId, j.JobTitle", ct);

    [HttpGet("offer-conversion")]
    public async Task<IActionResult> GetOfferConversion(CancellationToken ct)
    {
        var row = await repository.QuerySingleOrDefaultAsync("SELECT COUNT(*) AS TotalOffers, SUM(CASE WHEN Status='Accepted' THEN 1 ELSE 0 END) AS AcceptedOffers, SUM(CASE WHEN Status='Declined' THEN 1 ELSE 0 END) AS DeclinedOffers FROM recruitment.Offers", ct);
        return Ok(row);
    }

    [HttpGet("interview-analysis")]
    public Task<IReadOnlyList<Dictionary<string, object?>>> GetInterviewAnalysis(CancellationToken ct) => repository.QueryAsync("SELECT i.Status, i.RoundName, COUNT(*) AS InterviewCount FROM recruitment.Interviews i GROUP BY i.Status, i.RoundName ORDER BY InterviewCount DESC", ct);

    [HttpGet("export/excel")]
    public async Task<IActionResult> ExportExcel(CancellationToken ct)
    {
        var rows = await repository.QueryAsync("SELECT c.FirstName, c.LastName, c.Email, c.Source, j.JobTitle, a.Status, a.AppliedAtUtc FROM recruitment.Applications a JOIN recruitment.Candidates c ON c.CandidateId=a.CandidateId JOIN recruitment.Jobs j ON j.JobId=a.JobId ORDER BY a.AppliedAtUtc DESC", ct);
        var csv = new StringBuilder("FirstName,LastName,Email,Source,JobTitle,Status,AppliedAtUtc\n");
        foreach (var row in rows)
            csv.AppendJoin(',', row.Values).AppendLine();
        return File(Encoding.UTF8.GetBytes(csv.ToString()), "text/csv", "recruitment-export.csv");
    }
}
