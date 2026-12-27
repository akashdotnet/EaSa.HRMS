using EaSa.HRMS.DataLayer.Interface;
using Microsoft.AspNetCore.Mvc;

namespace EaSa.HRMS.API.Controllers;

[ApiController]
[Route("api/v1/onboarding")]
public sealed class OnboardingController(IRecruitmentRepository repository) : ControllerBase
{
    [HttpGet]
    public Task<IReadOnlyList<Dictionary<string, object?>>> GetOnboardings(CancellationToken ct) => repository.QueryAsync("SELECT o.*, c.FirstName, c.LastName, c.Email FROM recruitment.Onboarding o JOIN recruitment.Candidates c ON c.CandidateId=o.CandidateId ORDER BY o.CreatedAtUtc DESC", ct);

    [HttpPost]
    public async Task<IActionResult> StartOnboarding(StartOnboardingRequest request, CancellationToken ct)
    {
        var row = await repository.QuerySingleOrDefaultAsync("INSERT INTO recruitment.Onboarding (CandidateId, ApplicationId, JoiningDate, Status) OUTPUT INSERTED.* VALUES (@CandidateId, @ApplicationId, @JoiningDate, 'Started')", ct, ("@CandidateId", request.CandidateId), ("@ApplicationId", request.ApplicationId), ("@JoiningDate", request.JoiningDate));
        return row is null ? Conflict() : Created($"/api/v1/onboarding/{row["OnboardingId"]}", row);
    }

    [HttpGet("{id:long}")]
    public async Task<IActionResult> GetOnboarding(long id, CancellationToken ct)
    {
        var row = await repository.QuerySingleOrDefaultAsync("SELECT o.*, c.FirstName, c.LastName, c.Email FROM recruitment.Onboarding o JOIN recruitment.Candidates c ON c.CandidateId=o.CandidateId WHERE o.OnboardingId=@Id", ct, ("@Id", id));
        return row is null ? NotFound() : Ok(row);
    }

    [HttpPost("{id:long}/tasks")]
    public async Task<IActionResult> AddTask(long id, OnboardingTaskRequest request, CancellationToken ct)
    {
        var taskIdRow = await repository.QuerySingleOrDefaultAsync("INSERT INTO recruitment.OnboardingTasks (TaskName, IsMandatory) OUTPUT INSERTED.* VALUES (@Name, @Mandatory)", ct, ("@Name", request.TaskName), ("@Mandatory", request.IsMandatory));
        if (taskIdRow is null) return BadRequest();
        var row = await repository.QuerySingleOrDefaultAsync("INSERT INTO recruitment.OnboardingTaskAssignments (OnboardingId, TaskId, AssignedTo, Status) OUTPUT INSERTED.* VALUES (@OnboardingId, @TaskId, @AssignedTo, 'Pending')", ct, ("@OnboardingId", id), ("@TaskId", taskIdRow["TaskId"]), ("@AssignedTo", request.AssignedTo));
        return row is null ? NotFound() : Created($"/api/v1/onboarding/{id}/tasks", row);
    }

    [HttpPatch("tasks/{taskId:long}/complete")]
    public async Task<IActionResult> CompleteTask(long taskId, CancellationToken ct)
    {
        var count = await repository.ExecuteAsync("UPDATE recruitment.OnboardingTaskAssignments SET Status='Completed' WHERE TaskId=@Id", ct, ("@Id", taskId));
        return count == 0 ? NotFound() : Ok(new { TaskId = taskId, Status = "Completed" });
    }

    [HttpPost("{id:long}/documents")]
    public async Task<IActionResult> UploadDocument(long id, OnboardingDocumentRequest request, CancellationToken ct)
    {
        var row = await repository.QuerySingleOrDefaultAsync("INSERT INTO recruitment.CandidateJoiningDocuments (OnboardingId, DocumentType, BlobPath) OUTPUT INSERTED.* VALUES (@Id, @Type, @Path)", ct, ("@Id", id), ("@Type", request.DocumentType), ("@Path", request.BlobPath));
        return row is null ? NotFound() : Created($"/api/v1/onboarding/{id}/documents", row);
    }

    [HttpPost("{id:long}/complete")]
    public async Task<IActionResult> CompleteOnboarding(long id, CancellationToken ct)
    {
        var row = await repository.QuerySingleOrDefaultAsync("UPDATE recruitment.Onboarding SET Status='Completed' OUTPUT INSERTED.* WHERE OnboardingId=@Id", ct, ("@Id", id));
        return row is null ? NotFound() : Ok(row);
    }

    [HttpPost("{id:long}/convert-to-employee")]
    public async Task<IActionResult> ConvertToEmployee(long id, EmployeeConversionRequest request, CancellationToken ct)
    {
        var row = await repository.QuerySingleOrDefaultAsync("INSERT INTO recruitment.EmployeeConversions (OnboardingId, EmployeeId) OUTPUT INSERTED.* VALUES (@Id, @EmployeeId)", ct, ("@Id", id), ("@EmployeeId", request.EmployeeId));
        if (row is not null) await repository.ExecuteAsync("UPDATE recruitment.Onboarding SET Status='Converted' WHERE OnboardingId=@Id", ct, ("@Id", id));
        return row is null ? Conflict() : Ok(row);
    }
}

public sealed record StartOnboardingRequest(long CandidateId, long ApplicationId, DateOnly JoiningDate);
public sealed record OnboardingTaskRequest(string TaskName, bool IsMandatory = true, long? AssignedTo = null);
public sealed record OnboardingDocumentRequest(string DocumentType, string BlobPath);
public sealed record EmployeeConversionRequest(string EmployeeId);
