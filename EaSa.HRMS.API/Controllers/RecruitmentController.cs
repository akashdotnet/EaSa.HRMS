using System.ComponentModel.DataAnnotations;
using EaSa.HRMS.DataLayer.Interface;
using Microsoft.AspNetCore.Mvc;

namespace EaSa.HRMS.API.Controllers;

[ApiController]
[Route("api/v1")]
public sealed class RecruitmentController(IRecruitmentRepository recruitmentRepository) : ControllerBase
{

    [HttpGet("requisitions")]
    public Task<IReadOnlyList<Dictionary<string, object?>>> GetRequisitions(
        [FromQuery, Range(1, 1_000_000)] int pageNumber = 1,
        [FromQuery, Range(1, 100)] int pageSize = 25,
        CancellationToken cancellationToken = default) => QueryAsync(
        "SELECT * FROM dbo.JobRequisitions WHERE IsDeleted = 0 ORDER BY CreatedAt DESC OFFSET @Offset ROWS FETCH NEXT @PageSize ROWS ONLY",
        cancellationToken, ("@Offset", (pageNumber - 1) * pageSize), ("@PageSize", pageSize));

    [HttpPost("requisitions")]
    public async Task<IActionResult> CreateRequisition(CreateRequisitionRequest request, CancellationToken cancellationToken)
    {
        if (request.BudgetMax < request.BudgetMin)
            return BadRequest(new ProblemDetails { Title = "BudgetMax must be greater than or equal to BudgetMin." });

        var requisition = await QuerySingleAsync(
            "INSERT INTO dbo.JobRequisitions (DepartmentId, RequestedById, Title, Headcount, BudgetMin, BudgetMax) OUTPUT INSERTED.* VALUES (@DepartmentId, @RequestedById, @Title, @Headcount, @BudgetMin, @BudgetMax)",
            cancellationToken,
            ("@DepartmentId", request.DepartmentId), ("@RequestedById", request.RequestedById),
            ("@Title", request.Title), ("@Headcount", request.Headcount),
            ("@BudgetMin", request.BudgetMin), ("@BudgetMax", request.BudgetMax));
        return Created($"/api/v1/requisitions/{requisition["Id"]}", requisition);
    }

    [HttpGet("requisitions/{id:guid}")]
    public async Task<IActionResult> GetRequisition(Guid id, CancellationToken cancellationToken)
    {
        var result = await QuerySingleOrDefaultAsync("SELECT * FROM dbo.JobRequisitions WHERE Id = @Id AND IsDeleted = 0", cancellationToken, ("@Id", id));
        return result is null ? NotFound() : Ok(result);
    }

    [HttpPut("requisitions/{id:guid}")]
    public async Task<IActionResult> UpdateRequisition(Guid id, UpdateRequisitionRequest request, CancellationToken cancellationToken)
    {
        if (request.BudgetMax < request.BudgetMin)
            return BadRequest(new ProblemDetails { Title = "BudgetMax must be greater than or equal to BudgetMin." });

        var updated = await QuerySingleOrDefaultAsync(
            "UPDATE dbo.JobRequisitions SET DepartmentId = @DepartmentId, Title = @Title, Headcount = @Headcount, BudgetMin = @BudgetMin, BudgetMax = @BudgetMax, UpdatedAt = SYSUTCDATETIME() OUTPUT INSERTED.* WHERE Id = @Id AND IsDeleted = 0 AND Status = 'Draft'",
            cancellationToken, ("@Id", id), ("@DepartmentId", request.DepartmentId), ("@Title", request.Title),
            ("@Headcount", request.Headcount), ("@BudgetMin", request.BudgetMin), ("@BudgetMax", request.BudgetMax));
        return updated is null ? await MissingOrConflictAsync("dbo.JobRequisitions", id, cancellationToken) : Ok(updated);
    }

    [HttpPost("requisitions/{id:guid}/submit")]
    public Task<IActionResult> SubmitRequisition(Guid id, CancellationToken cancellationToken) => ChangeRequisitionStatus(id, "Draft", "PendingApproval", cancellationToken);

    [HttpPost("requisitions/{id:guid}/approve")]
    public Task<IActionResult> ApproveRequisition(Guid id, CancellationToken cancellationToken) => ChangeRequisitionStatus(id, "PendingApproval", "Approved", cancellationToken);

    [HttpPost("requisitions/{id:guid}/reject")]
    public Task<IActionResult> RejectRequisition(Guid id, CancellationToken cancellationToken) => ChangeRequisitionStatus(id, "PendingApproval", "Rejected", cancellationToken);

    [HttpGet("requisitions/pending-approvals")]
    public Task<IReadOnlyList<Dictionary<string, object?>>> GetPendingRequisitions(CancellationToken cancellationToken) => QueryAsync(
        "SELECT * FROM dbo.JobRequisitions WHERE IsDeleted = 0 AND Status = 'PendingApproval' ORDER BY CreatedAt",
        cancellationToken);

    [HttpGet("jobs")]
    public Task<IReadOnlyList<Dictionary<string, object?>>> GetJobs(
        [FromQuery, Range(1, 1_000_000)] int pageNumber = 1,
        [FromQuery, Range(1, 100)] int pageSize = 25,
        CancellationToken cancellationToken = default) => QueryAsync(
        "SELECT * FROM dbo.JobPostings WHERE IsDeleted = 0 ORDER BY CreatedAt DESC OFFSET @Offset ROWS FETCH NEXT @PageSize ROWS ONLY",
        cancellationToken, ("@Offset", (pageNumber - 1) * pageSize), ("@PageSize", pageSize));

    [HttpPost("jobs")]
    public async Task<IActionResult> CreateJob(CreateJobRequest request, CancellationToken cancellationToken)
    {
        var jobId = Guid.NewGuid();
        var created = await recruitmentRepository.CreateJobAsync(
            jobId, request.RequisitionId, request.Title, request.Slug, request.Description,
            request.Requirements, request.Location, request.EmploymentType, request.ClosingDate, cancellationToken);
        if (!created)
        {
            return Conflict(new ProblemDetails { Title = "The requisition must exist and be approved before creating a job." });
        }

        var job = await QuerySingleAsync("SELECT * FROM dbo.JobPostings WHERE Id = @Id", cancellationToken, ("@Id", jobId));
        return Created($"/api/v1/jobs/{jobId}", job);
    }

    [HttpGet("jobs/{id:guid}")]
    public async Task<IActionResult> GetJob(Guid id, CancellationToken cancellationToken)
    {
        var result = await QuerySingleOrDefaultAsync("SELECT * FROM dbo.JobPostings WHERE Id = @Id AND IsDeleted = 0", cancellationToken, ("@Id", id));
        return result is null ? NotFound() : Ok(result);
    }

    [HttpPut("jobs/{id:guid}")]
    public async Task<IActionResult> UpdateJob(Guid id, UpdateJobRequest request, CancellationToken cancellationToken)
    {
        var result = await QuerySingleOrDefaultAsync(
            "UPDATE dbo.JobPostings SET Title = @Title, Slug = @Slug, Description = @Description, Requirements = @Requirements, Location = @Location, EmploymentType = @EmploymentType, ClosingDate = @ClosingDate, UpdatedAt = SYSUTCDATETIME() OUTPUT INSERTED.* WHERE Id = @Id AND IsDeleted = 0 AND Status <> 'Closed'",
            cancellationToken, ("@Id", id), ("@Title", request.Title), ("@Slug", request.Slug),
            ("@Description", request.Description), ("@Requirements", request.Requirements),
            ("@Location", request.Location), ("@EmploymentType", request.EmploymentType), ("@ClosingDate", request.ClosingDate));
        return result is null ? await MissingOrConflictAsync("dbo.JobPostings", id, cancellationToken) : Ok(result);
    }

    [HttpPost("jobs/{id:guid}/publish")]
    public Task<IActionResult> PublishJob(Guid id, CancellationToken cancellationToken) => ChangeJobStatus(id, "Paused", "Open", cancellationToken);

    [HttpPost("jobs/{id:guid}/close")]
    public Task<IActionResult> CloseJob(Guid id, CancellationToken cancellationToken) => ChangeJobStatus(id, "Open", "Closed", cancellationToken);

    [HttpPost("jobs/{id:guid}/reopen")]
    public Task<IActionResult> ReopenJob(Guid id, CancellationToken cancellationToken) => ChangeJobStatus(id, "Closed", "Open", cancellationToken);

    [HttpGet("jobs/{id:guid}/applications")]
    public Task<IReadOnlyList<Dictionary<string, object?>>> GetJobApplications(Guid id, CancellationToken cancellationToken) => QueryAsync(
        "SELECT a.*, c.FirstName, c.LastName, c.Email, s.Name AS CurrentStage FROM dbo.JobApplications a JOIN dbo.Candidates c ON c.Id = a.CandidateId JOIN dbo.PipelineStages s ON s.Id = a.CurrentStageId WHERE a.JobPostingId = @Id AND a.IsDeleted = 0 ORDER BY a.AppliedAt DESC",
        cancellationToken, ("@Id", id));

    [HttpGet("jobs/{id:guid}/statistics")]
    public async Task<IActionResult> GetJobStatistics(Guid id, CancellationToken cancellationToken)
    {
        var result = await QuerySingleOrDefaultAsync(
            "SELECT j.Id AS JobId, COUNT(a.Id) AS ApplicationCount, SUM(CASE WHEN a.Status = 'Hired' THEN 1 ELSE 0 END) AS HiredCount, SUM(CASE WHEN a.Status = 'Rejected' THEN 1 ELSE 0 END) AS RejectedCount FROM dbo.JobPostings j LEFT JOIN dbo.JobApplications a ON a.JobPostingId = j.Id AND a.IsDeleted = 0 WHERE j.Id = @Id AND j.IsDeleted = 0 GROUP BY j.Id",
            cancellationToken, ("@Id", id));
        return result is null ? NotFound() : Ok(result);
    }

    [HttpGet("candidates")]
    public Task<IReadOnlyList<Dictionary<string, object?>>> GetCandidates(
        [FromQuery] string? search,
        [FromQuery, Range(1, 1_000_000)] int pageNumber = 1,
        [FromQuery, Range(1, 100)] int pageSize = 25,
        CancellationToken cancellationToken = default) => QueryAsync(
        "SELECT * FROM dbo.Candidates WHERE IsDeleted = 0 AND (@Search IS NULL OR FirstName LIKE @Pattern OR LastName LIKE @Pattern OR Email LIKE @Pattern) ORDER BY CreatedAt DESC OFFSET @Offset ROWS FETCH NEXT @PageSize ROWS ONLY",
        cancellationToken, ("@Search", string.IsNullOrWhiteSpace(search) ? null : search),
        ("@Pattern", string.IsNullOrWhiteSpace(search) ? null : $"%{search}%"),
        ("@Offset", (pageNumber - 1) * pageSize), ("@PageSize", pageSize));

    [HttpGet("candidates/search")]
    public Task<IReadOnlyList<Dictionary<string, object?>>> SearchCandidates([FromQuery, Required] string q, CancellationToken cancellationToken) => QueryAsync(
        "SELECT TOP (100) * FROM dbo.Candidates WHERE IsDeleted = 0 AND (FirstName LIKE @Pattern OR LastName LIKE @Pattern OR Email LIKE @Pattern OR Phone LIKE @Pattern) ORDER BY LastName, FirstName",
        cancellationToken, ("@Pattern", $"%{q}%"));

    [HttpPost("candidates")]
    public async Task<IActionResult> CreateCandidate(CreateCandidateRequest request, CancellationToken cancellationToken)
    {
        var candidate = await QuerySingleAsync(
            "INSERT INTO dbo.Candidates (FirstName, LastName, Email, Phone, LinkedInUrl, PortfolioUrl, ResumeUrl, Source) OUTPUT INSERTED.* VALUES (@FirstName, @LastName, @Email, @Phone, @LinkedInUrl, @PortfolioUrl, @ResumeUrl, @Source)",
            cancellationToken, ("@FirstName", request.FirstName), ("@LastName", request.LastName), ("@Email", request.Email),
            ("@Phone", request.Phone), ("@LinkedInUrl", request.LinkedInUrl), ("@PortfolioUrl", request.PortfolioUrl),
            ("@ResumeUrl", request.ResumeUrl), ("@Source", request.Source));
        return Created($"/api/v1/candidates/{candidate["Id"]}", candidate);
    }

    [HttpGet("candidates/{id:guid}")]
    public async Task<IActionResult> GetCandidate(Guid id, CancellationToken cancellationToken)
    {
        var result = await QuerySingleOrDefaultAsync("SELECT * FROM dbo.Candidates WHERE Id = @Id AND IsDeleted = 0", cancellationToken, ("@Id", id));
        return result is null ? NotFound() : Ok(result);
    }

    [HttpPut("candidates/{id:guid}")]
    public async Task<IActionResult> UpdateCandidate(Guid id, UpdateCandidateRequest request, CancellationToken cancellationToken)
    {
        var result = await QuerySingleOrDefaultAsync(
            "UPDATE dbo.Candidates SET FirstName = @FirstName, LastName = @LastName, Email = @Email, Phone = @Phone, LinkedInUrl = @LinkedInUrl, PortfolioUrl = @PortfolioUrl, ResumeUrl = @ResumeUrl, Source = @Source, UpdatedAt = SYSUTCDATETIME() OUTPUT INSERTED.* WHERE Id = @Id AND IsDeleted = 0",
            cancellationToken, ("@Id", id), ("@FirstName", request.FirstName), ("@LastName", request.LastName),
            ("@Email", request.Email), ("@Phone", request.Phone), ("@LinkedInUrl", request.LinkedInUrl),
            ("@PortfolioUrl", request.PortfolioUrl), ("@ResumeUrl", request.ResumeUrl), ("@Source", request.Source));
        return result is null ? NotFound() : Ok(result);
    }

    [HttpDelete("candidates/{id:guid}")]
    public async Task<IActionResult> DeleteCandidate(Guid id, CancellationToken cancellationToken)
    {
        var count = await ExecuteAsync("UPDATE dbo.Candidates SET IsDeleted = 1, UpdatedAt = SYSUTCDATETIME() WHERE Id = @Id AND IsDeleted = 0", cancellationToken, ("@Id", id));
        return count == 0 ? NotFound() : NoContent();
    }

    [HttpGet("candidates/{id:guid}/applications")]
    public Task<IReadOnlyList<Dictionary<string, object?>>> GetCandidateApplications(Guid id, CancellationToken cancellationToken) => QueryAsync(
        "SELECT a.*, j.Title AS JobTitle, s.Name AS CurrentStage FROM dbo.JobApplications a JOIN dbo.JobPostings j ON j.Id = a.JobPostingId JOIN dbo.PipelineStages s ON s.Id = a.CurrentStageId WHERE a.CandidateId = @Id AND a.IsDeleted = 0 ORDER BY a.AppliedAt DESC",
        cancellationToken, ("@Id", id));

    [HttpGet("candidates/{id:guid}/documents")]
    public Task<IReadOnlyList<Dictionary<string, object?>>> GetCandidateDocuments(Guid id, CancellationToken cancellationToken) => QueryAsync(
        "SELECT * FROM dbo.CandidateDocuments WHERE CandidateId = @Id ORDER BY UploadedAt DESC", cancellationToken, ("@Id", id));

    [HttpPost("candidates/{id:guid}/resume")]
    public async Task<IActionResult> UploadCandidateResume(Guid id, CandidateResumeRequest request, CancellationToken cancellationToken)
    {
        var result = await QuerySingleOrDefaultAsync(
            "UPDATE dbo.Candidates SET ResumeUrl = @ResumeUrl, UpdatedAt = SYSUTCDATETIME() OUTPUT INSERTED.* WHERE Id = @Id AND IsDeleted = 0",
            cancellationToken, ("@Id", id), ("@ResumeUrl", request.ResumeUrl));
        return result is null ? NotFound() : Ok(result);
    }

    [HttpPost("candidates/{id:guid}/documents")]
    public async Task<IActionResult> AddCandidateDocument(Guid id, CandidateDocumentRequest request, CancellationToken cancellationToken)
    {
        if (!await ExistsAsync("SELECT 1 FROM dbo.Candidates WHERE Id = @Id AND IsDeleted = 0", id, cancellationToken)) return NotFound();
        var document = await QuerySingleAsync(
            "INSERT INTO dbo.CandidateDocuments (CandidateId, DocumentType, FileUrl) OUTPUT INSERTED.* VALUES (@CandidateId, @DocumentType, @FileUrl)",
            cancellationToken, ("@CandidateId", id), ("@DocumentType", request.DocumentType), ("@FileUrl", request.FileUrl));
        return Created($"/api/v1/candidates/{id}/documents/{document["Id"]}", document);
    }

    [HttpGet("applications")]
    public Task<IReadOnlyList<Dictionary<string, object?>>> GetApplications(
        [FromQuery, Range(1, 1_000_000)] int pageNumber = 1,
        [FromQuery, Range(1, 100)] int pageSize = 25,
        CancellationToken cancellationToken = default) => QueryAsync(
        "SELECT a.*, c.FirstName, c.LastName, j.Title AS JobTitle, s.Name AS CurrentStage FROM dbo.JobApplications a JOIN dbo.Candidates c ON c.Id = a.CandidateId JOIN dbo.JobPostings j ON j.Id = a.JobPostingId JOIN dbo.PipelineStages s ON s.Id = a.CurrentStageId WHERE a.IsDeleted = 0 ORDER BY a.AppliedAt DESC OFFSET @Offset ROWS FETCH NEXT @PageSize ROWS ONLY",
        cancellationToken, ("@Offset", (pageNumber - 1) * pageSize), ("@PageSize", pageSize));

    [HttpPost("applications")]
    public async Task<IActionResult> CreateApplication(CreateApplicationRequest request, CancellationToken cancellationToken)
    {
        var application = await QuerySingleOrDefaultAsync(
            "INSERT INTO dbo.JobApplications (JobPostingId, CandidateId, CurrentStageId) OUTPUT INSERTED.* SELECT @JobPostingId, @CandidateId, s.Id FROM dbo.JobPostings j JOIN dbo.PipelineStages s ON s.JobPostingId = j.Id AND s.OrderIndex = 1 AND s.IsDeleted = 0 WHERE j.Id = @JobPostingId AND j.Status = 'Open' AND j.IsDeleted = 0 AND EXISTS (SELECT 1 FROM dbo.Candidates c WHERE c.Id = @CandidateId AND c.IsDeleted = 0)",
            cancellationToken, ("@JobPostingId", request.JobPostingId), ("@CandidateId", request.CandidateId));
        return application is null
            ? Conflict(new ProblemDetails { Title = "Application could not be created. Verify the job is open, the candidate exists, and no application already exists." })
            : Created($"/api/v1/applications/{application["Id"]}", application);
    }

    [HttpGet("applications/{id:guid}")]
    public async Task<IActionResult> GetApplication(Guid id, CancellationToken cancellationToken)
    {
        var result = await QuerySingleOrDefaultAsync("SELECT * FROM dbo.JobApplications WHERE Id = @Id AND IsDeleted = 0", cancellationToken, ("@Id", id));
        return result is null ? NotFound() : Ok(result);
    }

    [HttpPut("applications/{id:guid}")]
    public async Task<IActionResult> UpdateApplication(Guid id, UpdateApplicationRequest request, CancellationToken cancellationToken)
    {
        var result = await QuerySingleOrDefaultAsync(
            "UPDATE dbo.JobApplications SET MatchScore = @MatchScore, UpdatedAt = SYSUTCDATETIME() OUTPUT INSERTED.* WHERE Id = @Id AND IsDeleted = 0",
            cancellationToken, ("@Id", id), ("@MatchScore", request.MatchScore));
        return result is null ? NotFound() : Ok(result);
    }

    [HttpPatch("applications/{id:guid}/status")]
    public async Task<IActionResult> UpdateApplicationStatus(Guid id, ApplicationStatusRequest request, CancellationToken cancellationToken)
    {
        if (request.Status is not ("Active" or "Hired" or "Rejected" or "Withdrawn"))
            return BadRequest(new ProblemDetails { Title = "Status must be Active, Hired, Rejected, or Withdrawn." });
        var result = await QuerySingleOrDefaultAsync(
            "UPDATE dbo.JobApplications SET Status = @Status, UpdatedAt = SYSUTCDATETIME() OUTPUT INSERTED.* WHERE Id = @Id AND IsDeleted = 0",
            cancellationToken, ("@Id", id), ("@Status", request.Status));
        return result is null ? NotFound() : Ok(result);
    }

    [HttpGet("applications/{id:guid}/history")]
    public Task<IReadOnlyList<Dictionary<string, object?>>> GetApplicationHistory(Guid id, CancellationToken cancellationToken) => QueryAsync(
        "SELECT l.*, fs.Name AS FromStage, ts.Name AS ToStage FROM dbo.ApplicationStageLogs l LEFT JOIN dbo.PipelineStages fs ON fs.Id = l.FromStageId JOIN dbo.PipelineStages ts ON ts.Id = l.ToStageId WHERE l.ApplicationId = @Id ORDER BY l.ChangedAt DESC",
        cancellationToken, ("@Id", id));

    [HttpGet("applications/{id:guid}/timeline")]
    public Task<IReadOnlyList<Dictionary<string, object?>>> GetApplicationTimeline(Guid id, CancellationToken cancellationToken) => QueryAsync(
        "SELECT l.Id, 'StageChanged' AS EventType, l.Notes AS Description, l.ChangedAt AS OccurredAt, fs.Name AS FromStage, ts.Name AS ToStage FROM dbo.ApplicationStageLogs l LEFT JOIN dbo.PipelineStages fs ON fs.Id = l.FromStageId JOIN dbo.PipelineStages ts ON ts.Id = l.ToStageId WHERE l.ApplicationId = @Id UNION ALL SELECT i.Id, 'Interview' AS EventType, i.RoundName AS Description, i.ScheduledAt AS OccurredAt, NULL, NULL FROM dbo.Interviews i WHERE i.ApplicationId = @Id AND i.IsDeleted = 0 ORDER BY OccurredAt DESC",
        cancellationToken, ("@Id", id));

    [HttpGet("interviews")]
    public Task<IReadOnlyList<Dictionary<string, object?>>> GetInterviews(
        [FromQuery, Range(1, 1_000_000)] int pageNumber = 1,
        [FromQuery, Range(1, 100)] int pageSize = 25,
        CancellationToken cancellationToken = default) => QueryAsync(
        "SELECT * FROM dbo.Interviews WHERE IsDeleted = 0 ORDER BY ScheduledAt OFFSET @Offset ROWS FETCH NEXT @PageSize ROWS ONLY",
        cancellationToken, ("@Offset", (pageNumber - 1) * pageSize), ("@PageSize", pageSize));

    [HttpPost("interviews")]
    public async Task<IActionResult> CreateInterview(CreateInterviewRequest request, CancellationToken cancellationToken)
    {
        var interview = await QuerySingleAsync(
            "INSERT INTO dbo.Interviews (ApplicationId, RoundName, ScheduledAt, DurationMinutes, MeetingLink, Location) OUTPUT INSERTED.* VALUES (@ApplicationId, @RoundName, @ScheduledAt, @DurationMinutes, @MeetingLink, @Location)",
            cancellationToken, ("@ApplicationId", request.ApplicationId), ("@RoundName", request.RoundName),
            ("@ScheduledAt", request.ScheduledAt), ("@DurationMinutes", request.DurationMinutes),
            ("@MeetingLink", request.MeetingLink), ("@Location", request.Location));
        return Created($"/api/v1/interviews/{interview["Id"]}", interview);
    }

    [HttpGet("interviews/{id:guid}")]
    public async Task<IActionResult> GetInterview(Guid id, CancellationToken cancellationToken)
    {
        var result = await QuerySingleOrDefaultAsync("SELECT * FROM dbo.Interviews WHERE Id = @Id AND IsDeleted = 0", cancellationToken, ("@Id", id));
        return result is null ? NotFound() : Ok(result);
    }

    [HttpPut("interviews/{id:guid}")]
    public async Task<IActionResult> UpdateInterview(Guid id, UpdateInterviewRequest request, CancellationToken cancellationToken)
    {
        var result = await QuerySingleOrDefaultAsync(
            "UPDATE dbo.Interviews SET RoundName = @RoundName, ScheduledAt = @ScheduledAt, DurationMinutes = @DurationMinutes, MeetingLink = @MeetingLink, Location = @Location, UpdatedAt = SYSUTCDATETIME() OUTPUT INSERTED.* WHERE Id = @Id AND IsDeleted = 0 AND Status = 'Scheduled'",
            cancellationToken, ("@Id", id), ("@RoundName", request.RoundName), ("@ScheduledAt", request.ScheduledAt),
            ("@DurationMinutes", request.DurationMinutes), ("@MeetingLink", request.MeetingLink), ("@Location", request.Location));
        return result is null ? await MissingOrConflictAsync("dbo.Interviews", id, cancellationToken) : Ok(result);
    }

    [HttpPost("interviews/{id:guid}/reschedule")]
    public async Task<IActionResult> RescheduleInterview(Guid id, RescheduleInterviewRequest request, CancellationToken cancellationToken)
    {
        var result = await QuerySingleOrDefaultAsync(
            "UPDATE dbo.Interviews SET ScheduledAt = @ScheduledAt, UpdatedAt = SYSUTCDATETIME() OUTPUT INSERTED.* WHERE Id = @Id AND IsDeleted = 0 AND Status = 'Scheduled'",
            cancellationToken, ("@Id", id), ("@ScheduledAt", request.ScheduledAt));
        return result is null ? await MissingOrConflictAsync("dbo.Interviews", id, cancellationToken) : Ok(result);
    }

    [HttpPost("interviews/{id:guid}/cancel")]
    public async Task<IActionResult> CancelInterview(Guid id, CancellationToken cancellationToken)
    {
        var result = await QuerySingleOrDefaultAsync(
            "UPDATE dbo.Interviews SET Status = 'Cancelled', UpdatedAt = SYSUTCDATETIME() OUTPUT INSERTED.* WHERE Id = @Id AND IsDeleted = 0 AND Status = 'Scheduled'",
            cancellationToken, ("@Id", id));
        return result is null ? await MissingOrConflictAsync("dbo.Interviews", id, cancellationToken) : Ok(result);
    }

    [HttpPost("interviews/{id:guid}/feedback")]
    public async Task<IActionResult> AddInterviewFeedback(Guid id, InterviewFeedbackRequest request, CancellationToken cancellationToken)
    {
        if (request.Rating is < 1 or > 5) return BadRequest(new ProblemDetails { Title = "Rating must be between 1 and 5." });
        if (!await ExistsAsync("SELECT 1 FROM dbo.Interviews WHERE Id = @Id AND IsDeleted = 0", id, cancellationToken)) return NotFound();
        var feedback = await QuerySingleAsync(
            "INSERT INTO dbo.InterviewFeedbacks (InterviewId, InterviewerUserId, Rating, Strengths, Concerns, Recommendation) SELECT @InterviewId, @InterviewerUserId, @Rating, @Strengths, @Concerns, @Recommendation WHERE EXISTS (SELECT 1 FROM dbo.Interviews WHERE Id = @InterviewId AND IsDeleted = 0); SELECT TOP (1) * FROM dbo.InterviewFeedbacks WHERE InterviewId = @InterviewId AND InterviewerUserId = @InterviewerUserId ORDER BY SubmittedAt DESC",
            cancellationToken, ("@InterviewId", id), ("@InterviewerUserId", request.InterviewerUserId), ("@Rating", request.Rating),
            ("@Strengths", request.Strengths), ("@Concerns", request.Concerns), ("@Recommendation", request.Recommendation));
        return Created($"/api/v1/interviews/{id}/feedback", feedback);
    }

    [HttpGet("interviews/{id:guid}/feedback")]
    public Task<IReadOnlyList<Dictionary<string, object?>>> GetInterviewFeedback(Guid id, CancellationToken cancellationToken) => QueryAsync(
        "SELECT * FROM dbo.InterviewFeedbacks WHERE InterviewId = @Id ORDER BY SubmittedAt DESC", cancellationToken, ("@Id", id));

    [HttpGet("interviews/calendar")]
    public Task<IReadOnlyList<Dictionary<string, object?>>> GetInterviewCalendar(
        [FromQuery] DateTime? from,
        [FromQuery] DateTime? to,
        CancellationToken cancellationToken) => QueryAsync(
        "SELECT * FROM dbo.Interviews WHERE IsDeleted = 0 AND (@From IS NULL OR ScheduledAt >= @From) AND (@To IS NULL OR ScheduledAt < @To) ORDER BY ScheduledAt",
        cancellationToken, ("@From", from), ("@To", to));

    [HttpGet("offers")]
    public Task<IReadOnlyList<Dictionary<string, object?>>> GetOffers(
        [FromQuery, Range(1, 1_000_000)] int pageNumber = 1,
        [FromQuery, Range(1, 100)] int pageSize = 25,
        CancellationToken cancellationToken = default) => QueryAsync(
        "SELECT * FROM dbo.JobOffers WHERE IsDeleted = 0 ORDER BY CreatedAt DESC OFFSET @Offset ROWS FETCH NEXT @PageSize ROWS ONLY",
        cancellationToken, ("@Offset", (pageNumber - 1) * pageSize), ("@PageSize", pageSize));

    [HttpPost("offers")]
    public async Task<IActionResult> CreateOffer(CreateOfferRequest request, CancellationToken cancellationToken)
    {
        if (request.ExpiryDate < request.JoiningDate) return BadRequest(new ProblemDetails { Title = "Expiry date must not be before the joining date." });
        var offer = await QuerySingleAsync(
            "INSERT INTO dbo.JobOffers (ApplicationId, OfferedSalary, JoiningDate, ExpiryDate, OfferLetterUrl) OUTPUT INSERTED.* VALUES (@ApplicationId, @OfferedSalary, @JoiningDate, @ExpiryDate, @OfferLetterUrl)",
            cancellationToken, ("@ApplicationId", request.ApplicationId), ("@OfferedSalary", request.OfferedSalary),
            ("@JoiningDate", request.JoiningDate), ("@ExpiryDate", request.ExpiryDate), ("@OfferLetterUrl", request.OfferLetterUrl));
        return Created($"/api/v1/offers/{offer["Id"]}", offer);
    }

    [HttpGet("offers/{id:guid}")]
    public async Task<IActionResult> GetOffer(Guid id, CancellationToken cancellationToken)
    {
        var result = await QuerySingleOrDefaultAsync("SELECT * FROM dbo.JobOffers WHERE Id = @Id AND IsDeleted = 0", cancellationToken, ("@Id", id));
        return result is null ? NotFound() : Ok(result);
    }

    [HttpPut("offers/{id:guid}")]
    public async Task<IActionResult> UpdateOffer(Guid id, UpdateOfferRequest request, CancellationToken cancellationToken)
    {
        if (request.ExpiryDate < request.JoiningDate) return BadRequest(new ProblemDetails { Title = "Expiry date must not be before the joining date." });
        var result = await QuerySingleOrDefaultAsync(
            "UPDATE dbo.JobOffers SET OfferedSalary = @OfferedSalary, JoiningDate = @JoiningDate, ExpiryDate = @ExpiryDate, OfferLetterUrl = @OfferLetterUrl, UpdatedAt = SYSUTCDATETIME() OUTPUT INSERTED.* WHERE Id = @Id AND IsDeleted = 0 AND Status = 'Draft'",
            cancellationToken, ("@Id", id), ("@OfferedSalary", request.OfferedSalary), ("@JoiningDate", request.JoiningDate),
            ("@ExpiryDate", request.ExpiryDate), ("@OfferLetterUrl", request.OfferLetterUrl));
        return result is null ? await MissingOrConflictAsync("dbo.JobOffers", id, cancellationToken) : Ok(result);
    }

    [HttpPost("offers/{id:guid}/send")]
    public Task<IActionResult> SendOffer(Guid id, CancellationToken cancellationToken) => ChangeOfferStatus(id, "Draft", "Sent", true, cancellationToken);

    [HttpPost("offers/{id:guid}/accept")]
    public Task<IActionResult> AcceptOffer(Guid id, CancellationToken cancellationToken) => ChangeOfferStatus(id, "Sent", "Accepted", false, cancellationToken);

    [HttpPost("offers/{id:guid}/decline")]
    public Task<IActionResult> DeclineOffer(Guid id, CancellationToken cancellationToken) => ChangeOfferStatus(id, "Sent", "Declined", false, cancellationToken);

    private async Task<IActionResult> ChangeRequisitionStatus(Guid id, string from, string to, CancellationToken cancellationToken)
    {
        var result = await QuerySingleOrDefaultAsync(
            "UPDATE dbo.JobRequisitions SET Status = @ToStatus, UpdatedAt = SYSUTCDATETIME() OUTPUT INSERTED.* WHERE Id = @Id AND IsDeleted = 0 AND Status = @FromStatus",
            cancellationToken, ("@Id", id), ("@FromStatus", from), ("@ToStatus", to));
        return result is null ? await MissingOrConflictAsync("dbo.JobRequisitions", id, cancellationToken) : Ok(result);
    }

    private async Task<IActionResult> ChangeJobStatus(Guid id, string from, string to, CancellationToken cancellationToken)
    {
        var result = await QuerySingleOrDefaultAsync(
            "UPDATE dbo.JobPostings SET Status = @ToStatus, PublishedAt = CASE WHEN @ToStatus = 'Open' THEN COALESCE(PublishedAt, SYSUTCDATETIME()) ELSE PublishedAt END, UpdatedAt = SYSUTCDATETIME() OUTPUT INSERTED.* WHERE Id = @Id AND IsDeleted = 0 AND Status = @FromStatus",
            cancellationToken, ("@Id", id), ("@FromStatus", from), ("@ToStatus", to));
        return result is null ? await MissingOrConflictAsync("dbo.JobPostings", id, cancellationToken) : Ok(result);
    }

    private async Task<IActionResult> ChangeOfferStatus(Guid id, string from, string to, bool setSentAt, CancellationToken cancellationToken)
    {
        var result = await QuerySingleOrDefaultAsync(
            "UPDATE dbo.JobOffers SET Status = @ToStatus, SentAt = CASE WHEN @SetSentAt = 1 THEN SYSUTCDATETIME() ELSE SentAt END, RespondedAt = CASE WHEN @SetSentAt = 0 THEN SYSUTCDATETIME() ELSE RespondedAt END, UpdatedAt = SYSUTCDATETIME() OUTPUT INSERTED.* WHERE Id = @Id AND IsDeleted = 0 AND Status = @FromStatus AND (ExpiryDate >= CAST(SYSUTCDATETIME() AS date) OR @ToStatus = 'Sent')",
            cancellationToken, ("@Id", id), ("@FromStatus", from), ("@ToStatus", to), ("@SetSentAt", setSentAt));
        return result is null ? await MissingOrConflictAsync("dbo.JobOffers", id, cancellationToken) : Ok(result);
    }

    private async Task<IActionResult> MissingOrConflictAsync(string table, Guid id, CancellationToken cancellationToken)
    {
        var exists = await ExistsAsync($"SELECT 1 FROM {table} WHERE Id = @Id AND IsDeleted = 0", id, cancellationToken);
        return exists ? Conflict(new ProblemDetails { Title = "The resource is not in a state that allows this operation." }) : NotFound();
    }

    private Task<bool> ExistsAsync(string sql, Guid id, CancellationToken cancellationToken) =>
        recruitmentRepository.ExistsAsync(sql, id, cancellationToken);

    private Task<int> ExecuteAsync(string sql, CancellationToken cancellationToken, params (string Name, object? Value)[] parameters) =>
        recruitmentRepository.ExecuteAsync(sql, cancellationToken, parameters);

    private Task<IReadOnlyList<Dictionary<string, object?>>> QueryAsync(string sql, CancellationToken cancellationToken, params (string Name, object? Value)[] parameters) =>
        recruitmentRepository.QueryAsync(sql, cancellationToken, parameters);

    private async Task<Dictionary<string, object?>> QuerySingleAsync(string sql, CancellationToken cancellationToken, params (string Name, object? Value)[] parameters) =>
        await QuerySingleOrDefaultAsync(sql, cancellationToken, parameters)
        ?? throw new InvalidOperationException("The database operation did not return the expected row.");

    private Task<Dictionary<string, object?>?> QuerySingleOrDefaultAsync(string sql, CancellationToken cancellationToken, params (string Name, object? Value)[] parameters) =>
        recruitmentRepository.QuerySingleOrDefaultAsync(sql, cancellationToken, parameters);
}

public sealed record CreateRequisitionRequest(
    [property: Required] Guid DepartmentId,
    [property: Required] Guid RequestedById,
    [property: Required, StringLength(150)] string Title,
    [property: Range(1, int.MaxValue)] int Headcount,
    [property: Range(typeof(decimal), "0", "9999999999999999")] decimal BudgetMin,
    [property: Range(typeof(decimal), "0", "9999999999999999")] decimal BudgetMax);

public sealed record UpdateRequisitionRequest(
    [property: Required] Guid DepartmentId,
    [property: Required, StringLength(150)] string Title,
    [property: Range(1, int.MaxValue)] int Headcount,
    [property: Range(typeof(decimal), "0", "9999999999999999")] decimal BudgetMin,
    [property: Range(typeof(decimal), "0", "9999999999999999")] decimal BudgetMax);

public sealed record CreateJobRequest(
    [property: Required] Guid RequisitionId,
    [property: Required, StringLength(150)] string Title,
    [property: Required, StringLength(180)] string Slug,
    [property: Required] string Description,
    string? Requirements,
    [property: Required, StringLength(100)] string Location,
    [property: Required, StringLength(30)] string EmploymentType,
    DateTime? ClosingDate);

public sealed record UpdateJobRequest(
    [property: Required, StringLength(150)] string Title,
    [property: Required, StringLength(180)] string Slug,
    [property: Required] string Description,
    string? Requirements,
    [property: Required, StringLength(100)] string Location,
    [property: Required, StringLength(30)] string EmploymentType,
    DateTime? ClosingDate);

public sealed record CreateCandidateRequest(
    [property: Required, StringLength(100)] string FirstName,
    [property: Required, StringLength(100)] string LastName,
    [property: Required, EmailAddress, StringLength(256)] string Email,
    [property: Required, StringLength(20)] string Phone,
    [property: Url, StringLength(500)] string? LinkedInUrl,
    [property: Url, StringLength(500)] string? PortfolioUrl,
    [property: Required, Url, StringLength(500)] string ResumeUrl,
    [property: Required, StringLength(30)] string Source);

public sealed record UpdateCandidateRequest(
    [property: Required, StringLength(100)] string FirstName,
    [property: Required, StringLength(100)] string LastName,
    [property: Required, EmailAddress, StringLength(256)] string Email,
    [property: Required, StringLength(20)] string Phone,
    [property: Url, StringLength(500)] string? LinkedInUrl,
    [property: Url, StringLength(500)] string? PortfolioUrl,
    [property: Required, Url, StringLength(500)] string ResumeUrl,
    [property: Required, StringLength(30)] string Source);

public sealed record CandidateDocumentRequest(
    [property: Required, StringLength(50)] string DocumentType,
    [property: Required, Url, StringLength(500)] string FileUrl);

public sealed record CandidateResumeRequest([property: Required, Url, StringLength(500)] string ResumeUrl);

public sealed record CreateApplicationRequest([property: Required] Guid JobPostingId, [property: Required] Guid CandidateId);
public sealed record UpdateApplicationRequest([property: Range(typeof(decimal), "0", "100")] decimal? MatchScore);
public sealed record ApplicationStatusRequest([property: Required] string Status);

public sealed record CreateInterviewRequest(
    [property: Required] Guid ApplicationId,
    [property: Required, StringLength(100)] string RoundName,
    DateTime ScheduledAt,
    [property: Range(1, 1440)] int DurationMinutes,
    [property: Url, StringLength(500)] string? MeetingLink,
    [property: StringLength(200)] string? Location);

public sealed record UpdateInterviewRequest(
    [property: Required, StringLength(100)] string RoundName,
    DateTime ScheduledAt,
    [property: Range(1, 1440)] int DurationMinutes,
    [property: Url, StringLength(500)] string? MeetingLink,
    [property: StringLength(200)] string? Location);

public sealed record RescheduleInterviewRequest(DateTime ScheduledAt);
public sealed record InterviewFeedbackRequest(
    [property: Required] Guid InterviewerUserId,
    [property: Range(1, 5)] int Rating,
    string? Strengths,
    string? Concerns,
    [property: Required, StringLength(30)] string Recommendation);

public sealed record CreateOfferRequest(
    [property: Required] Guid ApplicationId,
    [property: Range(typeof(decimal), "0.01", "9999999999999999")] decimal OfferedSalary,
    DateOnly JoiningDate,
    DateOnly ExpiryDate,
    [Url, StringLength(500)] string? OfferLetterUrl);

public sealed record UpdateOfferRequest(
    [property: Range(typeof(decimal), "0.01", "9999999999999999")] decimal OfferedSalary,
    DateOnly JoiningDate,
    DateOnly ExpiryDate,
    [Url, StringLength(500)] string? OfferLetterUrl);
