using EaSa.HRMS.DataLayer.Interface;
using Microsoft.AspNetCore.Mvc;

namespace EaSa.HRMS.API.Controllers;

[ApiController]
[Route("api/v1")]
public sealed class AssessmentsController(IRecruitmentRepository repository) : ControllerBase
{
    [HttpGet("assessments")]
    public Task<IReadOnlyList<Dictionary<string, object?>>> GetAssessments(CancellationToken ct) => repository.QueryAsync("SELECT * FROM recruitment.Assessments ORDER BY CreatedAtUtc DESC", ct);

    [HttpPost("assessments")]
    public async Task<IActionResult> CreateAssessment(CreateAssessmentRequest request, CancellationToken ct)
    {
        var row = await repository.QuerySingleOrDefaultAsync("INSERT INTO recruitment.Assessments (AssessmentName, AssessmentType) OUTPUT INSERTED.* VALUES (@Name, @Type)", ct, ("@Name", request.AssessmentName), ("@Type", request.AssessmentType));
        return row is null ? BadRequest() : Created($"/api/v1/assessments/{row["AssessmentId"]}", row);
    }

    [HttpPut("assessments/{id:long}")]
    public async Task<IActionResult> UpdateAssessment(long id, CreateAssessmentRequest request, CancellationToken ct)
    {
        var row = await repository.QuerySingleOrDefaultAsync("UPDATE recruitment.Assessments SET AssessmentName=@Name, AssessmentType=@Type OUTPUT INSERTED.* WHERE AssessmentId=@Id", ct, ("@Id", id), ("@Name", request.AssessmentName), ("@Type", request.AssessmentType));
        return row is null ? NotFound() : Ok(row);
    }

    [HttpPost("assessments/{id:long}/questions")]
    public async Task<IActionResult> AddQuestions(long id, AssessmentQuestionRequest request, CancellationToken ct)
    {
        if (!await repository.ExistsAsync("SELECT 1 FROM recruitment.Assessments WHERE AssessmentId=@Id", id, ct)) return NotFound();
        var row = await repository.QuerySingleOrDefaultAsync("INSERT INTO recruitment.AssessmentQuestions (AssessmentId, QuestionText) OUTPUT INSERTED.* VALUES (@Id, @Question)", ct, ("@Id", id), ("@Question", request.QuestionText));
        return row is null ? BadRequest() : Created($"/api/v1/assessments/{id}/questions", row);
    }

    [HttpPost("applications/{id:long}/assessments")]
    public async Task<IActionResult> AssignAssessment(long id, AssignAssessmentRequest request, CancellationToken ct)
    {
        var row = await repository.QuerySingleOrDefaultAsync("INSERT INTO recruitment.CandidateAssessments (ApplicationId, AssessmentId, Status) OUTPUT INSERTED.* VALUES (@ApplicationId, @AssessmentId, 'Assigned')", ct, ("@ApplicationId", id), ("@AssessmentId", request.AssessmentId));
        return row is null ? Conflict() : Created($"/api/v1/candidate-assessments/{row["CandidateAssessmentId"]}", row);
    }

    [HttpGet("applications/{id:long}/assessments")]
    public Task<IReadOnlyList<Dictionary<string, object?>>> GetApplicationAssessments(long id, CancellationToken ct) => repository.QueryAsync("SELECT ca.*, a.AssessmentName, a.AssessmentType FROM recruitment.CandidateAssessments ca JOIN recruitment.Assessments a ON a.AssessmentId=ca.AssessmentId WHERE ca.ApplicationId=@Id", ct, ("@Id", id));

    [HttpPost("candidate-assessments/{id:long}/submit")]
    public async Task<IActionResult> SubmitCandidateAssessment(long id, SubmitAssessmentRequest request, CancellationToken ct)
    {
        await repository.ExecuteAsync("UPDATE recruitment.CandidateAssessments SET Status='Submitted' WHERE CandidateAssessmentId=@Id", ct, ("@Id", id));
        var row = await repository.QuerySingleOrDefaultAsync("MERGE recruitment.AssessmentResults r USING (SELECT @Id AS CandidateAssessmentId) s ON r.CandidateAssessmentId=s.CandidateAssessmentId WHEN MATCHED THEN UPDATE SET Score=@Score, Result=@Result, CompletedAtUtc=SYSUTCDATETIME() WHEN NOT MATCHED THEN INSERT (CandidateAssessmentId, Score, Result, CompletedAtUtc) VALUES (@Id, @Score, @Result, SYSUTCDATETIME()); SELECT * FROM recruitment.AssessmentResults WHERE CandidateAssessmentId=@Id", ct, ("@Id", id), ("@Score", request.Score), ("@Result", request.Result));
        return row is null ? NotFound() : Ok(row);
    }

    [HttpGet("candidate-assessments/{id:long}/result")]
    public async Task<IActionResult> GetCandidateAssessmentResult(long id, CancellationToken ct)
    {
        var row = await repository.QuerySingleOrDefaultAsync("SELECT * FROM recruitment.AssessmentResults WHERE CandidateAssessmentId=@Id", ct, ("@Id", id));
        return row is null ? NotFound() : Ok(row);
    }
}

public sealed record CreateAssessmentRequest(string AssessmentName, string AssessmentType);
public sealed record AssessmentQuestionRequest(string QuestionText);
public sealed record AssignAssessmentRequest(long AssessmentId);
public sealed record SubmitAssessmentRequest(decimal Score, string Result);
