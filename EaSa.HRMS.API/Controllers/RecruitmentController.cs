using System.ComponentModel.DataAnnotations;
using EaSa.HRMS.DataLayer.Interface;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Hosting;

namespace EaSa.HRMS.API.Controllers;

[ApiController]
[Route("api/v1")]
public sealed class RecruitmentController(IRecruitmentRepository recruitmentRepository, IWebHostEnvironment environment) : ControllerBase
{

    [HttpGet("requisitions")]
    public Task<IReadOnlyList<Dictionary<string, object?>>> GetRequisitions(
        [FromQuery, Range(1, 1_000_000)] int pageNumber = 1,
        [FromQuery, Range(1, 100)] int pageSize = 25,
        CancellationToken cancellationToken = default) => QueryAsync(
        "SELECT r.RequisitionId, COALESCE(NULLIF(r.Title, ''), dsg.Name, d.Name, CONCAT('Requisition ', r.RequisitionId)) AS Title, d.Name AS Department, r.DepartmentId, r.RequestedBy, r.Positions AS Headcount, r.BudgetMin, r.BudgetMax, r.Status, r.CreatedAtUtc, r.UpdatedAtUtc FROM recruitment.JobRequisitions r LEFT JOIN recruitment.Departments d ON d.DepartmentId = r.DepartmentId LEFT JOIN recruitment.Designations dsg ON dsg.DesignationId = r.DesignationId ORDER BY r.CreatedAtUtc DESC OFFSET @Offset ROWS FETCH NEXT @PageSize ROWS ONLY",
        cancellationToken, ("@Offset", (pageNumber - 1) * pageSize), ("@PageSize", pageSize));

    [HttpPost("requisitions")]
    public async Task<IActionResult> CreateRequisition(CreateRequisitionRequest request, CancellationToken cancellationToken)
    {
        if (request.BudgetMax < request.BudgetMin)
            return BadRequest(new ProblemDetails { Title = "BudgetMax must be greater than or equal to BudgetMin." });

        var requisition = await QuerySingleAsync(
            "INSERT INTO recruitment.JobRequisitions (CompanyId, DepartmentId, DesignationId, RequestedBy, Positions, Status, Title, Headcount, BudgetMin, BudgetMax) OUTPUT INSERTED.* SELECT d.CompanyId, d.DepartmentId, (SELECT TOP 1 de.DesignationId FROM recruitment.Designations de WHERE de.CompanyId=d.CompanyId ORDER BY de.DesignationId), @RequestedById, @Headcount, 'Draft', @Title, @Headcount, @BudgetMin, @BudgetMax FROM recruitment.Departments d WHERE d.DepartmentId=@DepartmentId",
            cancellationToken,
            ("@DepartmentId", request.DepartmentId), ("@RequestedById", request.RequestedById),
            ("@Title", request.Title), ("@Headcount", request.Headcount),
            ("@BudgetMin", request.BudgetMin), ("@BudgetMax", request.BudgetMax));
        return Created($"/api/v1/requisitions/{requisition["RequisitionId"]}", requisition);
    }

    [HttpGet("requisitions/{id:long}")]
    public async Task<IActionResult> GetRequisition(long id, CancellationToken cancellationToken)
    {
        var result = await QuerySingleOrDefaultAsync("SELECT * FROM recruitment.JobRequisitions WHERE RequisitionId = @Id", cancellationToken, ("@Id", id));
        return result is null ? NotFound() : Ok(result);
    }

    [HttpPut("requisitions/{id:long}")]
    public async Task<IActionResult> UpdateRequisition(long id, UpdateRequisitionRequest request, CancellationToken cancellationToken)
    {
        if (request.BudgetMax < request.BudgetMin)
            return BadRequest(new ProblemDetails { Title = "BudgetMax must be greater than or equal to BudgetMin." });

        var updated = await QuerySingleOrDefaultAsync(
            "UPDATE recruitment.JobRequisitions SET DepartmentId = @DepartmentId, Title = @Title, Headcount = @Headcount, BudgetMin = @BudgetMin, BudgetMax = @BudgetMax, UpdatedAtUtc = SYSUTCDATETIME() OUTPUT INSERTED.* WHERE RequisitionId = @Id AND Status = 'Draft'",
            cancellationToken, ("@Id", id), ("@DepartmentId", request.DepartmentId), ("@Title", request.Title),
            ("@Headcount", request.Headcount), ("@BudgetMin", request.BudgetMin), ("@BudgetMax", request.BudgetMax));
        return updated is null ? await MissingOrConflictAsync("recruitment.JobRequisitions", id, cancellationToken) : Ok(updated);
    }

    [HttpPost("requisitions/{id:long}/submit")]
    public Task<IActionResult> SubmitRequisition(long id, CancellationToken cancellationToken) => ChangeRequisitionStatus(id, "Draft", "PendingApproval", cancellationToken);

    [HttpPost("requisitions/{id:long}/approve")]
    public Task<IActionResult> ApproveRequisition(long id, CancellationToken cancellationToken) => ChangeRequisitionStatus(id, "PendingApproval", "Approved", cancellationToken);

    [HttpPost("requisitions/{id:long}/reject")]
    public Task<IActionResult> RejectRequisition(long id, CancellationToken cancellationToken) => ChangeRequisitionStatus(id, "PendingApproval", "Rejected", cancellationToken);

    [HttpGet("requisitions/pending-approvals")]
    public Task<IReadOnlyList<Dictionary<string, object?>>> GetPendingRequisitions(CancellationToken cancellationToken) => QueryAsync(
        "SELECT * FROM recruitment.JobRequisitions WHERE Status = 'PendingApproval' ORDER BY CreatedAtUtc",
        cancellationToken);

    [HttpGet("jobs")]
    public Task<IReadOnlyList<Dictionary<string, object?>>> GetJobs(
        [FromQuery, Range(1, 1_000_000)] int pageNumber = 1,
        [FromQuery, Range(1, 100)] int pageSize = 25,
        CancellationToken cancellationToken = default) => QueryAsync(
        "SELECT * FROM recruitment.Jobs WHERE 1=1 ORDER BY CreatedAtUtc DESC OFFSET @Offset ROWS FETCH NEXT @PageSize ROWS ONLY",
        cancellationToken, ("@Offset", (pageNumber - 1) * pageSize), ("@PageSize", pageSize));

    [HttpPost("jobs")]
    public async Task<IActionResult> CreateJob(CreateJobRequest request, CancellationToken cancellationToken)
    {
        var created = await recruitmentRepository.CreateJobAsync(
            request.RequisitionId, request.Title, request.Slug, request.Description,
            request.Requirements, request.Location, request.EmploymentType, request.ClosingDate, cancellationToken);
        if (!created)
        {
            return Conflict(new ProblemDetails { Title = "The requisition must exist and be approved before creating a job." });
        }

        var job = await QuerySingleAsync("SELECT * FROM recruitment.Jobs WHERE Slug = @Slug", cancellationToken, ("@Slug", request.Slug));
        return Created($"/api/v1/jobs/{job["JobId"]}", job);
    }

    [HttpGet("jobs/{id:long}")]
    public async Task<IActionResult> GetJob(long id, CancellationToken cancellationToken)
    {
        var result = await QuerySingleOrDefaultAsync("SELECT * FROM recruitment.Jobs WHERE JobId = @Id", cancellationToken, ("@Id", id));
        return result is null ? NotFound() : Ok(result);
    }

    [HttpPut("jobs/{id:long}")]
    public async Task<IActionResult> UpdateJob(long id, UpdateJobRequest request, CancellationToken cancellationToken)
    {
        var result = await QuerySingleOrDefaultAsync(
            "UPDATE recruitment.Jobs SET JobTitle = @Title, Slug = @Slug, Description = @Description, Requirements = @Requirements, Location = @Location, EmploymentType = @EmploymentType, ClosingDate = @ClosingDate, UpdatedAtUtc = SYSUTCDATETIME() OUTPUT INSERTED.* WHERE JobId = @Id AND Status <> 'Closed'",
            cancellationToken, ("@Id", id), ("@Title", request.Title), ("@Slug", request.Slug),
            ("@Description", request.Description), ("@Requirements", request.Requirements),
            ("@Location", request.Location), ("@EmploymentType", request.EmploymentType), ("@ClosingDate", request.ClosingDate));
        return result is null ? await MissingOrConflictAsync("recruitment.Jobs", id, cancellationToken) : Ok(result);
    }

    [HttpPost("jobs/{id:long}/publish")]
    public Task<IActionResult> PublishJob(long id, CancellationToken cancellationToken) => ChangeJobStatus(id, "Paused", "Open", cancellationToken);

    [HttpPost("jobs/{id:long}/close")]
    public Task<IActionResult> CloseJob(long id, CancellationToken cancellationToken) => ChangeJobStatus(id, "Open", "Closed", cancellationToken);

    [HttpPost("jobs/{id:long}/reopen")]
    public Task<IActionResult> ReopenJob(long id, CancellationToken cancellationToken) => ChangeJobStatus(id, "Closed", "Open", cancellationToken);

    [HttpGet("jobs/{id:long}/applications")]
    public Task<IReadOnlyList<Dictionary<string, object?>>> GetJobApplications(long id, CancellationToken cancellationToken) => QueryAsync(
        "SELECT a.*, c.FirstName, c.LastName, c.Email, s.StageName AS CurrentStage FROM recruitment.Applications a JOIN recruitment.Candidates c ON c.CandidateId = a.CandidateId JOIN recruitment.PipelineStages s ON s.StageId = a.CurrentStageId WHERE a.JobId = @Id ORDER BY a.AppliedAtUtc DESC",
        cancellationToken, ("@Id", id));

    [HttpGet("jobs/{id:long}/statistics")]
    public async Task<IActionResult> GetJobStatistics(long id, CancellationToken cancellationToken)
    {
        var result = await QuerySingleOrDefaultAsync(
            "SELECT j.JobId AS JobId, COUNT(a.ApplicationId) AS ApplicationCount, SUM(CASE WHEN a.Status = 'Hired' THEN 1 ELSE 0 END) AS HiredCount, SUM(CASE WHEN a.Status = 'Rejected' THEN 1 ELSE 0 END) AS RejectedCount FROM recruitment.Jobs j LEFT JOIN recruitment.Applications a ON a.JobId = j.JobId WHERE j.JobId = @Id GROUP BY j.JobId",
            cancellationToken, ("@Id", id));
        return result is null ? NotFound() : Ok(result);
    }

    [HttpGet("candidates")]
    public Task<IReadOnlyList<Dictionary<string, object?>>> GetCandidates(
        [FromQuery] string? search,
        [FromQuery, Range(1, 1_000_000)] int pageNumber = 1,
        [FromQuery, Range(1, 100)] int pageSize = 25,
        CancellationToken cancellationToken = default) => QueryAsync(
        "SELECT c.CandidateId, c.CompanyId, c.FirstName, c.LastName, c.Email, c.Phone, c.CurrentLocation, c.LinkedInUrl, c.PortfolioUrl, c.ResumeUrl, COALESCE(NULLIF(LTRIM(RTRIM(c.Source)), ''), source.SourceName, 'Not specified') AS Source, c.CreatedAtUtc, c.UpdatedAtUtc FROM recruitment.Candidates c OUTER APPLY (SELECT TOP (1) s.Name AS SourceName FROM recruitment.CandidateSources cs JOIN recruitment.Sources s ON s.SourceId = cs.SourceId WHERE cs.CandidateId = c.CandidateId ORDER BY s.Name) source WHERE (@Search IS NULL OR c.FirstName LIKE @Pattern OR c.LastName LIKE @Pattern OR c.Email LIKE @Pattern) ORDER BY c.CreatedAtUtc DESC OFFSET @Offset ROWS FETCH NEXT @PageSize ROWS ONLY",
        cancellationToken, ("@Search", string.IsNullOrWhiteSpace(search) ? null : search),
        ("@Pattern", string.IsNullOrWhiteSpace(search) ? null : $"%{search}%"),
        ("@Offset", (pageNumber - 1) * pageSize), ("@PageSize", pageSize));

    [HttpGet("candidates/search")]
    public Task<IReadOnlyList<Dictionary<string, object?>>> SearchCandidates([FromQuery, Required] string q, CancellationToken cancellationToken) => QueryAsync(
        "SELECT TOP (100) c.CandidateId, c.CompanyId, c.FirstName, c.LastName, c.Email, c.Phone, c.CurrentLocation, c.LinkedInUrl, c.PortfolioUrl, c.ResumeUrl, COALESCE(NULLIF(LTRIM(RTRIM(c.Source)), ''), source.SourceName, 'Not specified') AS Source, c.CreatedAtUtc, c.UpdatedAtUtc FROM recruitment.Candidates c OUTER APPLY (SELECT TOP (1) s.Name AS SourceName FROM recruitment.CandidateSources cs JOIN recruitment.Sources s ON s.SourceId = cs.SourceId WHERE cs.CandidateId = c.CandidateId ORDER BY s.Name) source WHERE (c.FirstName LIKE @Pattern OR c.LastName LIKE @Pattern OR c.Email LIKE @Pattern OR c.Phone LIKE @Pattern) ORDER BY c.LastName, c.FirstName",
        cancellationToken, ("@Pattern", $"%{q}%"));

    [HttpPost("candidates")]
    public async Task<IActionResult> CreateCandidate(CreateCandidateRequest request, CancellationToken cancellationToken)
    {
        var candidate = await QuerySingleAsync(
            "INSERT INTO recruitment.Candidates (CompanyId, FirstName, LastName, Email, Phone, LinkedInUrl, PortfolioUrl, ResumeUrl, Source) OUTPUT INSERTED.* SELECT TOP 1 c.CompanyId, @FirstName, @LastName, @Email, @Phone, @LinkedInUrl, @PortfolioUrl, @ResumeUrl, @Source FROM recruitment.Companies c ORDER BY c.CompanyId",
            cancellationToken, ("@FirstName", request.FirstName), ("@LastName", request.LastName), ("@Email", request.Email),
            ("@Phone", request.Phone), ("@LinkedInUrl", request.LinkedInUrl), ("@PortfolioUrl", request.PortfolioUrl),
            ("@ResumeUrl", request.ResumeUrl), ("@Source", request.Source));
        return Created($"/api/v1/candidates/{candidate["CandidateId"]}", candidate);
    }

    [HttpGet("candidates/{id:long}")]
    public async Task<IActionResult> GetCandidate(long id, CancellationToken cancellationToken)
    {
        var result = await QuerySingleOrDefaultAsync("SELECT c.CandidateId, c.CompanyId, c.FirstName, c.LastName, c.Email, c.Phone, c.CurrentLocation, c.LinkedInUrl, c.PortfolioUrl, c.ResumeUrl, COALESCE(NULLIF(LTRIM(RTRIM(c.Source)), ''), source.SourceName, 'Not specified') AS Source, c.CreatedAtUtc, c.UpdatedAtUtc FROM recruitment.Candidates c OUTER APPLY (SELECT TOP (1) s.Name AS SourceName FROM recruitment.CandidateSources cs JOIN recruitment.Sources s ON s.SourceId = cs.SourceId WHERE cs.CandidateId = c.CandidateId ORDER BY s.Name) source WHERE c.CandidateId = @Id", cancellationToken, ("@Id", id));
        return result is null ? NotFound() : Ok(result);
    }

    [HttpPut("candidates/{id:long}")]
    public async Task<IActionResult> UpdateCandidate(long id, UpdateCandidateRequest request, CancellationToken cancellationToken)
    {
        var result = await QuerySingleOrDefaultAsync(
            "UPDATE recruitment.Candidates SET FirstName = @FirstName, LastName = @LastName, Email = @Email, Phone = @Phone, LinkedInUrl = @LinkedInUrl, PortfolioUrl = @PortfolioUrl, ResumeUrl = COALESCE(@ResumeUrl, ResumeUrl), Source = @Source, UpdatedAtUtc = SYSUTCDATETIME() OUTPUT INSERTED.* WHERE CandidateId = @Id",
            cancellationToken, ("@Id", id), ("@FirstName", request.FirstName), ("@LastName", request.LastName),
            ("@Email", request.Email), ("@Phone", request.Phone), ("@LinkedInUrl", request.LinkedInUrl),
            ("@PortfolioUrl", request.PortfolioUrl), ("@ResumeUrl", request.ResumeUrl), ("@Source", request.Source));
        return result is null ? NotFound() : Ok(result);
    }

    [HttpDelete("candidates/{id:long}")]
    public async Task<IActionResult> DeleteCandidate(long id, CancellationToken cancellationToken)
    {
        var deleted = await recruitmentRepository.ExecuteAsync(
            "DELETE FROM recruitment.Candidates WHERE CandidateId = @Id",
            cancellationToken,
            ("@Id", id));
        return deleted == 0 ? NotFound() : NoContent();
    }

    [HttpGet("candidates/{id:long}/applications")]
    public Task<IReadOnlyList<Dictionary<string, object?>>> GetCandidateApplications(long id, CancellationToken cancellationToken) => QueryAsync(
        "SELECT a.*, j.JobTitle AS JobTitle, s.StageName AS CurrentStage FROM recruitment.Applications a JOIN recruitment.Jobs j ON j.JobId = a.JobId JOIN recruitment.PipelineStages s ON s.StageId = a.CurrentStageId WHERE a.CandidateId = @Id ORDER BY a.AppliedAtUtc DESC",
        cancellationToken, ("@Id", id));

    [HttpGet("candidates/{id:long}/documents")]
    public Task<IReadOnlyList<Dictionary<string, object?>>> GetCandidateDocuments(long id, CancellationToken cancellationToken) => QueryAsync(
        "SELECT * FROM recruitment.CandidateDocuments WHERE CandidateId = @Id ORDER BY UploadedAtUtc DESC", cancellationToken, ("@Id", id));

    [HttpPost("candidates/{id:long}/resume")]
    public async Task<IActionResult> UploadCandidateResume(long id, CandidateResumeRequest request, CancellationToken cancellationToken)
    {
        var result = await QuerySingleOrDefaultAsync(
            "UPDATE recruitment.Candidates SET ResumeUrl = @ResumeUrl, UpdatedAtUtc = SYSUTCDATETIME() OUTPUT INSERTED.* WHERE CandidateId = @Id",
            cancellationToken, ("@Id", id), ("@ResumeUrl", request.ResumeUrl));
        return result is null ? NotFound() : Ok(result);
    }

    [HttpPost("candidates/{id:long}/resume/upload")]
    [RequestSizeLimit(10 * 1024 * 1024 + 64 * 1024)]
    public async Task<IActionResult> UploadCandidateResumeFile(long id, [FromForm] IFormFile file, CancellationToken cancellationToken)
    {
        if (file is null || file.Length == 0) return BadRequest(new ProblemDetails { Title = "Select a PDF resume to upload." });
        if (file.Length > 10 * 1024 * 1024) return BadRequest(new ProblemDetails { Title = "Resume files must be 10 MB or smaller." });
        if (!await ExistsAsync("SELECT 1 FROM recruitment.Candidates WHERE CandidateId = @Id", id, cancellationToken)) return NotFound();

        await using var input = file.OpenReadStream();
        var signature = new byte[5];
        var signatureLength = await input.ReadAsync(signature, cancellationToken);
        if (signatureLength != signature.Length || !signature.AsSpan().SequenceEqual("%PDF-"u8))
            return BadRequest(new ProblemDetails { Title = "Only valid PDF resumes are supported." });

        var storageDirectory = Path.Combine(environment.ContentRootPath, "App_Data", "CandidateResumes");
        Directory.CreateDirectory(storageDirectory);
        var temporaryPath = Path.Combine(storageDirectory, $"{Guid.NewGuid():N}.tmp");
        var resumePath = Path.Combine(storageDirectory, $"{id}.pdf");
        try
        {
            await using (var output = new FileStream(temporaryPath, FileMode.CreateNew, FileAccess.Write, FileShare.None, 81920, FileOptions.Asynchronous))
                await file.CopyToAsync(output, cancellationToken);

            System.IO.File.Move(temporaryPath, resumePath, true);
            var resumeUrl = $"/api/v1/candidates/{id}/resume/download";
            var candidate = await QuerySingleOrDefaultAsync(
                "UPDATE recruitment.Candidates SET ResumeUrl = @ResumeUrl, UpdatedAtUtc = SYSUTCDATETIME() OUTPUT INSERTED.CandidateId WHERE CandidateId = @Id",
                cancellationToken, ("@Id", id), ("@ResumeUrl", resumeUrl));
            if (candidate is null)
            {
                System.IO.File.Delete(resumePath);
                return NotFound();
            }
            return Ok(new { resumeUrl });
        }
        finally
        {
            if (System.IO.File.Exists(temporaryPath)) System.IO.File.Delete(temporaryPath);
        }
    }

    [HttpGet("candidates/{id:long}/resume/download")]
    public IActionResult DownloadCandidateResume(long id)
    {
        var resumePath = Path.Combine(environment.ContentRootPath, "App_Data", "CandidateResumes", $"{id}.pdf");
        return System.IO.File.Exists(resumePath)
            ? PhysicalFile(resumePath, "application/pdf", $"candidate-{id}-resume.pdf")
            : NotFound();
    }

    [HttpPost("candidates/{id:long}/documents")]
    public async Task<IActionResult> AddCandidateDocument(long id, CandidateDocumentRequest request, CancellationToken cancellationToken)
    {
        if (!await ExistsAsync("SELECT 1 FROM recruitment.Candidates WHERE CandidateId = @Id", id, cancellationToken)) return NotFound();
        var document = await QuerySingleAsync(
            "INSERT INTO recruitment.CandidateDocuments (CandidateId, DocumentType, FileUrl) OUTPUT INSERTED.* VALUES (@CandidateId, @DocumentType, @FileUrl)",
            cancellationToken, ("@CandidateId", id), ("@DocumentType", request.DocumentType), ("@FileUrl", request.FileUrl));
        return Created($"/api/v1/candidates/{id}/documents/{document["Id"]}", document);
    }

    [HttpGet("applications")]
    public Task<IReadOnlyList<Dictionary<string, object?>>> GetApplications(
        [FromQuery, Range(1, 1_000_000)] int pageNumber = 1,
        [FromQuery, Range(1, 100)] int pageSize = 25,
        CancellationToken cancellationToken = default) => QueryAsync(
        "SELECT a.*, c.FirstName, c.LastName, j.JobTitle AS JobTitle, s.StageName AS CurrentStage FROM recruitment.Applications a JOIN recruitment.Candidates c ON c.CandidateId = a.CandidateId JOIN recruitment.Jobs j ON j.JobId = a.JobId JOIN recruitment.PipelineStages s ON s.StageId = a.CurrentStageId ORDER BY a.AppliedAtUtc DESC OFFSET @Offset ROWS FETCH NEXT @PageSize ROWS ONLY",
        cancellationToken, ("@Offset", (pageNumber - 1) * pageSize), ("@PageSize", pageSize));

    [HttpPost("applications")]
    public async Task<IActionResult> CreateApplication(CreateApplicationRequest request, CancellationToken cancellationToken)
    {
        var application = await QuerySingleOrDefaultAsync(
            "INSERT INTO recruitment.Applications (JobId, CandidateId, CurrentStageId, Status) OUTPUT INSERTED.* SELECT @JobId, @CandidateId, s.StageId, 'Active' FROM recruitment.Jobs j JOIN recruitment.PipelineStages s ON s.JobId = j.JobId AND s.OrderIndex = 1 WHERE j.JobId = @JobId AND j.Status = 'Open' AND EXISTS (SELECT 1 FROM recruitment.Candidates c WHERE c.CandidateId = @CandidateId)",
            cancellationToken, ("@JobId", request.JobId), ("@CandidateId", request.CandidateId));
        return application is null
            ? Conflict(new ProblemDetails { Title = "Application could not be created. Verify the job is open, the candidate exists, and no application already exists." })
            : Created($"/api/v1/applications/{application["Id"]}", application);
    }

    [HttpGet("applications/{id:long}")]
    public async Task<IActionResult> GetApplication(long id, CancellationToken cancellationToken)
    {
        var result = await QuerySingleOrDefaultAsync("SELECT * FROM recruitment.Applications WHERE ApplicationId = @Id", cancellationToken, ("@Id", id));
        return result is null ? NotFound() : Ok(result);
    }

    [HttpPut("applications/{id:long}")]
    public async Task<IActionResult> UpdateApplication(long id, UpdateApplicationRequest request, CancellationToken cancellationToken)
    {
        var result = await QuerySingleOrDefaultAsync(
            "UPDATE recruitment.Applications SET MatchScore = @MatchScore, UpdatedAtUtc = SYSUTCDATETIME() OUTPUT INSERTED.* WHERE ApplicationId = @Id",
            cancellationToken, ("@Id", id), ("@MatchScore", request.MatchScore));
        return result is null ? NotFound() : Ok(result);
    }

    [HttpPatch("applications/{id:long}/status")]
    public async Task<IActionResult> UpdateApplicationStatus(long id, ApplicationStatusRequest request, CancellationToken cancellationToken)
    {
        if (request.Status is not ("Active" or "Hired" or "Rejected" or "Withdrawn"))
            return BadRequest(new ProblemDetails { Title = "Status must be Active, Hired, Rejected, or Withdrawn." });
        var result = await QuerySingleOrDefaultAsync(
            "UPDATE recruitment.Applications SET Status = @Status, UpdatedAtUtc = SYSUTCDATETIME() OUTPUT INSERTED.* WHERE ApplicationId = @Id",
            cancellationToken, ("@Id", id), ("@Status", request.Status));
        return result is null ? NotFound() : Ok(result);
    }

    [HttpGet("applications/{id:long}/history")]
    public Task<IReadOnlyList<Dictionary<string, object?>>> GetApplicationHistory(long id, CancellationToken cancellationToken) => QueryAsync(
        "SELECT l.*, fs.StageName AS FromStage, ts.StageName AS ToStage FROM recruitment.ApplicationStatusHistory l LEFT JOIN recruitment.PipelineStages fs ON fs.StageId = l.FromStageId LEFT JOIN recruitment.PipelineStages ts ON ts.StageId = l.ToStageId WHERE l.ApplicationId = @Id ORDER BY l.ChangedAtUtc DESC",
        cancellationToken, ("@Id", id));

    [HttpGet("applications/{id:long}/timeline")]
    public Task<IReadOnlyList<Dictionary<string, object?>>> GetApplicationTimeline(long id, CancellationToken cancellationToken) => QueryAsync(
        "SELECT l.LogId, 'StageChanged' AS EventType, l.Notes AS Description, l.ChangedAtUtc AS OccurredAt, fs.StageName AS FromStage, ts.StageName AS ToStage FROM recruitment.ApplicationStatusHistory l LEFT JOIN recruitment.PipelineStages fs ON fs.StageId = l.FromStageId LEFT JOIN recruitment.PipelineStages ts ON ts.StageId = l.ToStageId WHERE l.ApplicationId = @Id UNION ALL SELECT i.InterviewId, 'Interview' AS EventType, i.RoundName AS Description, i.ScheduledAtUtc AS OccurredAt, NULL, NULL FROM recruitment.Interviews i WHERE i.ApplicationId = @Id ORDER BY OccurredAt DESC",
        cancellationToken, ("@Id", id));

    [HttpGet("interviews")]
    public Task<IReadOnlyList<Dictionary<string, object?>>> GetInterviews(
        [FromQuery, Range(1, 1_000_000)] int pageNumber = 1,
        [FromQuery, Range(1, 100)] int pageSize = 25,
        CancellationToken cancellationToken = default) => QueryAsync(
        "SELECT * FROM recruitment.Interviews WHERE 1=1 ORDER BY ScheduledAtUtc OFFSET @Offset ROWS FETCH NEXT @PageSize ROWS ONLY",
        cancellationToken, ("@Offset", (pageNumber - 1) * pageSize), ("@PageSize", pageSize));

    [HttpPost("interviews")]
    public async Task<IActionResult> CreateInterview(CreateInterviewRequest request, CancellationToken cancellationToken)
    {
        await recruitmentRepository.ExecuteAsync(
            "IF NOT EXISTS (SELECT 1 FROM recruitment.InterviewRounds ir JOIN recruitment.Applications a ON a.JobId=ir.JobId WHERE a.ApplicationId=@ApplicationId) INSERT INTO recruitment.InterviewRounds (JobId, RoundName, RoundOrder) SELECT a.JobId, @RoundName, 1 FROM recruitment.Applications a WHERE a.ApplicationId=@ApplicationId",
            cancellationToken, ("@ApplicationId", request.ApplicationId), ("@RoundName", request.RoundName));
        var interview = await QuerySingleAsync(
            "INSERT INTO recruitment.Interviews (ApplicationId, RoundId, InterviewDateUtc, StartTime, EndTime, Mode, Status, RoundName, ScheduledAtUtc, DurationMinutes, MeetingLink, Location) OUTPUT INSERTED.* SELECT @ApplicationId, (SELECT TOP 1 ir.RoundId FROM recruitment.InterviewRounds ir JOIN recruitment.Applications a ON a.JobId=ir.JobId WHERE a.ApplicationId=@ApplicationId ORDER BY ir.RoundOrder), CAST(@ScheduledAtUtc AS DATE), CAST(@ScheduledAtUtc AS TIME), CAST(DATEADD(MINUTE, @DurationMinutes, @ScheduledAtUtc) AS TIME), 'Virtual', 'Scheduled', @RoundName, @ScheduledAtUtc, @DurationMinutes, @MeetingLink, @Location",
            cancellationToken, ("@ApplicationId", request.ApplicationId), ("@RoundName", request.RoundName),
            ("@ScheduledAtUtc", request.ScheduledAtUtc), ("@DurationMinutes", request.DurationMinutes),
            ("@MeetingLink", request.MeetingLink), ("@Location", request.Location));
        return Created($"/api/v1/interviews/{interview["Id"]}", interview);
    }

    [HttpGet("interviews/{id:long}")]
    public async Task<IActionResult> GetInterview(long id, CancellationToken cancellationToken)
    {
        var result = await QuerySingleOrDefaultAsync("SELECT * FROM recruitment.Interviews WHERE InterviewId = @Id", cancellationToken, ("@Id", id));
        return result is null ? NotFound() : Ok(result);
    }

    [HttpPut("interviews/{id:long}")]
    public async Task<IActionResult> UpdateInterview(long id, UpdateInterviewRequest request, CancellationToken cancellationToken)
    {
        var result = await QuerySingleOrDefaultAsync(
            "UPDATE recruitment.Interviews SET RoundName = @RoundName, ScheduledAtUtc = @ScheduledAtUtc, DurationMinutes = @DurationMinutes, MeetingLink = @MeetingLink, Location = @Location, UpdatedAtUtc = SYSUTCDATETIME() OUTPUT INSERTED.* WHERE InterviewId = @Id AND Status = 'Scheduled'",
            cancellationToken, ("@Id", id), ("@RoundName", request.RoundName), ("@ScheduledAtUtc", request.ScheduledAtUtc),
            ("@DurationMinutes", request.DurationMinutes), ("@MeetingLink", request.MeetingLink), ("@Location", request.Location));
        return result is null ? await MissingOrConflictAsync("recruitment.Interviews", id, cancellationToken) : Ok(result);
    }

    [HttpPost("interviews/{id:long}/reschedule")]
    public async Task<IActionResult> RescheduleInterview(long id, RescheduleInterviewRequest request, CancellationToken cancellationToken)
    {
        var result = await QuerySingleOrDefaultAsync(
            "UPDATE recruitment.Interviews SET ScheduledAtUtc = @ScheduledAtUtc, UpdatedAtUtc = SYSUTCDATETIME() OUTPUT INSERTED.* WHERE InterviewId = @Id AND Status = 'Scheduled'",
            cancellationToken, ("@Id", id), ("@ScheduledAtUtc", request.ScheduledAtUtc));
        return result is null ? await MissingOrConflictAsync("recruitment.Interviews", id, cancellationToken) : Ok(result);
    }

    [HttpPost("interviews/{id:long}/cancel")]
    public async Task<IActionResult> CancelInterview(long id, CancellationToken cancellationToken)
    {
        var result = await QuerySingleOrDefaultAsync(
            "UPDATE recruitment.Interviews SET Status = 'Cancelled', UpdatedAtUtc = SYSUTCDATETIME() OUTPUT INSERTED.* WHERE InterviewId = @Id AND Status = 'Scheduled'",
            cancellationToken, ("@Id", id));
        return result is null ? await MissingOrConflictAsync("recruitment.Interviews", id, cancellationToken) : Ok(result);
    }

    [HttpPost("interviews/{id:long}/feedback")]
    public async Task<IActionResult> AddInterviewFeedback(long id, InterviewFeedbackRequest request, CancellationToken cancellationToken)
    {
        if (request.Rating is < 1 or > 5) return BadRequest(new ProblemDetails { Title = "Rating must be between 1 and 5." });
        if (!await ExistsAsync("SELECT 1 FROM recruitment.Interviews WHERE InterviewId = @Id", id, cancellationToken)) return NotFound();
        var feedback = await QuerySingleAsync(
            "INSERT INTO recruitment.InterviewFeedback (InterviewId, InterviewerId, InterviewerUserId, Rating, Strengths, Concerns, Recommendation, Comments) SELECT @InterviewId, @InterviewerUserId, @InterviewerUserId, @Rating, @Strengths, @Concerns, @Recommendation, CONCAT(COALESCE(@Strengths, ''), CASE WHEN @Concerns IS NULL THEN '' ELSE CHAR(13)+CHAR(10)+@Concerns END) WHERE EXISTS (SELECT 1 FROM recruitment.Interviews WHERE InterviewId = @InterviewId); SELECT TOP (1) * FROM recruitment.InterviewFeedback WHERE InterviewId = @InterviewId AND InterviewerId = @InterviewerUserId ORDER BY SubmittedAtUtc DESC",
            cancellationToken, ("@InterviewId", id), ("@InterviewerUserId", request.InterviewerUserId), ("@Rating", request.Rating),
            ("@Strengths", request.Strengths), ("@Concerns", request.Concerns), ("@Recommendation", request.Recommendation));
        return Created($"/api/v1/interviews/{id}/feedback", feedback);
    }

    [HttpGet("interviews/{id:long}/feedback")]
    public Task<IReadOnlyList<Dictionary<string, object?>>> GetInterviewFeedback(long id, CancellationToken cancellationToken) => QueryAsync(
        "SELECT * FROM recruitment.InterviewFeedback WHERE InterviewId = @Id ORDER BY SubmittedAtUtc DESC", cancellationToken, ("@Id", id));

    [HttpGet("interviews/calendar")]
    public Task<IReadOnlyList<Dictionary<string, object?>>> GetInterviewCalendar(
        [FromQuery] DateTime? from,
        [FromQuery] DateTime? to,
        CancellationToken cancellationToken) => QueryAsync(
        "SELECT * FROM recruitment.Interviews WHERE (@From IS NULL OR ScheduledAtUtc >= @From) AND (@To IS NULL OR ScheduledAtUtc < @To) ORDER BY ScheduledAtUtc",
        cancellationToken, ("@From", from), ("@To", to));

    [HttpGet("offers")]
    public Task<IReadOnlyList<Dictionary<string, object?>>> GetOffers(
        [FromQuery, Range(1, 1_000_000)] int pageNumber = 1,
        [FromQuery, Range(1, 100)] int pageSize = 25,
        CancellationToken cancellationToken = default) => QueryAsync(
        "SELECT * FROM recruitment.Offers WHERE 1=1 ORDER BY CreatedAtUtc DESC OFFSET @Offset ROWS FETCH NEXT @PageSize ROWS ONLY",
        cancellationToken, ("@Offset", (pageNumber - 1) * pageSize), ("@PageSize", pageSize));

    [HttpPost("offers")]
    public async Task<IActionResult> CreateOffer(CreateOfferRequest request, CancellationToken cancellationToken)
    {
        if (request.ExpiryDate < request.JoiningDate) return BadRequest(new ProblemDetails { Title = "Expiry date must not be before the joining date." });
        var offer = await QuerySingleAsync(
            "INSERT INTO recruitment.Offers (ApplicationId, OfferedCTC, OfferedSalary, JoiningDate, ExpiryDate, OfferLetterUrl, Status) OUTPUT INSERTED.* VALUES (@ApplicationId, @OfferedSalary, @OfferedSalary, @JoiningDate, @ExpiryDate, @OfferLetterUrl, 'Draft')",
            cancellationToken, ("@ApplicationId", request.ApplicationId), ("@OfferedSalary", request.OfferedSalary),
            ("@JoiningDate", request.JoiningDate), ("@ExpiryDate", request.ExpiryDate), ("@OfferLetterUrl", request.OfferLetterUrl));
        return Created($"/api/v1/offers/{offer["Id"]}", offer);
    }

    [HttpGet("offers/{id:long}")]
    public async Task<IActionResult> GetOffer(long id, CancellationToken cancellationToken)
    {
        var result = await QuerySingleOrDefaultAsync("SELECT * FROM recruitment.Offers WHERE OfferId = @Id", cancellationToken, ("@Id", id));
        return result is null ? NotFound() : Ok(result);
    }

    [HttpPut("offers/{id:long}")]
    public async Task<IActionResult> UpdateOffer(long id, UpdateOfferRequest request, CancellationToken cancellationToken)
    {
        if (request.ExpiryDate < request.JoiningDate) return BadRequest(new ProblemDetails { Title = "Expiry date must not be before the joining date." });
        var result = await QuerySingleOrDefaultAsync(
            "UPDATE recruitment.Offers SET OfferedSalary = @OfferedSalary, JoiningDate = @JoiningDate, ExpiryDate = @ExpiryDate, OfferLetterUrl = @OfferLetterUrl, UpdatedAtUtc = SYSUTCDATETIME() OUTPUT INSERTED.* WHERE OfferId = @Id AND Status = 'Draft'",
            cancellationToken, ("@Id", id), ("@OfferedSalary", request.OfferedSalary), ("@JoiningDate", request.JoiningDate),
            ("@ExpiryDate", request.ExpiryDate), ("@OfferLetterUrl", request.OfferLetterUrl));
        return result is null ? await MissingOrConflictAsync("recruitment.Offers", id, cancellationToken) : Ok(result);
    }

    [HttpPost("offers/{id:long}/send")]
    public Task<IActionResult> SendOffer(long id, CancellationToken cancellationToken) => ChangeOfferStatus(id, "Draft", "Sent", true, cancellationToken);

    [HttpPost("offers/{id:long}/accept")]
    public Task<IActionResult> AcceptOffer(long id, CancellationToken cancellationToken) => ChangeOfferStatus(id, "Sent", "Accepted", false, cancellationToken);

    [HttpPost("offers/{id:long}/decline")]
    public Task<IActionResult> DeclineOffer(long id, CancellationToken cancellationToken) => ChangeOfferStatus(id, "Sent", "Declined", false, cancellationToken);

    private async Task<IActionResult> ChangeRequisitionStatus(long id, string from, string to, CancellationToken cancellationToken)
    {
        var result = await QuerySingleOrDefaultAsync(
            "UPDATE recruitment.JobRequisitions SET Status = @ToStatus, UpdatedAtUtc = SYSUTCDATETIME() OUTPUT INSERTED.* WHERE RequisitionId = @Id AND Status = @FromStatus",
            cancellationToken, ("@Id", id), ("@FromStatus", from), ("@ToStatus", to));
        return result is null ? await MissingOrConflictAsync("recruitment.JobRequisitions", id, cancellationToken) : Ok(result);
    }

    private async Task<IActionResult> ChangeJobStatus(long id, string from, string to, CancellationToken cancellationToken)
    {
        var result = await QuerySingleOrDefaultAsync(
            "UPDATE recruitment.Jobs SET Status = @ToStatus, PublishedAtUtc = CASE WHEN @ToStatus = 'Open' THEN COALESCE(PublishedAtUtc, SYSUTCDATETIME()) ELSE PublishedAtUtc END, UpdatedAtUtc = SYSUTCDATETIME() OUTPUT INSERTED.* WHERE JobId = @Id AND Status = @FromStatus",
            cancellationToken, ("@Id", id), ("@FromStatus", from), ("@ToStatus", to));
        return result is null ? await MissingOrConflictAsync("recruitment.Jobs", id, cancellationToken) : Ok(result);
    }

    private async Task<IActionResult> ChangeOfferStatus(long id, string from, string to, bool setSentAt, CancellationToken cancellationToken)
    {
        var result = await QuerySingleOrDefaultAsync(
            "UPDATE recruitment.Offers SET Status = @ToStatus, SentAtUtc = CASE WHEN @SetSentAt = 1 THEN SYSUTCDATETIME() ELSE SentAtUtc END, RespondedAtUtc = CASE WHEN @SetSentAt = 0 THEN SYSUTCDATETIME() ELSE RespondedAtUtc END, UpdatedAtUtc = SYSUTCDATETIME() OUTPUT INSERTED.* WHERE OfferId = @Id AND Status = @FromStatus AND (ExpiryDate >= CAST(SYSUTCDATETIME() AS date) OR @ToStatus = 'Sent')",
            cancellationToken, ("@Id", id), ("@FromStatus", from), ("@ToStatus", to), ("@SetSentAt", setSentAt));
        return result is null ? await MissingOrConflictAsync("recruitment.Offers", id, cancellationToken) : Ok(result);
    }

    private async Task<IActionResult> MissingOrConflictAsync(string table, long id, CancellationToken cancellationToken)
    {
        var primaryKey = table switch
        {
            "recruitment.JobRequisitions" => "RequisitionId",
            "recruitment.Jobs" => "JobId",
            "recruitment.Candidates" => "CandidateId",
            "recruitment.Applications" => "ApplicationId",
            "recruitment.Interviews" => "InterviewId",
            "recruitment.Offers" => "OfferId",
            _ => "Id"
        };
        var exists = await ExistsAsync($"SELECT 1 FROM {table} WHERE {primaryKey} = @Id", id, cancellationToken);
        return exists ? Conflict(new ProblemDetails { Title = "The resource is not in a state that allows this operation." }) : NotFound();
    }

    private Task<bool> ExistsAsync(string sql, long id, CancellationToken cancellationToken) =>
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
    [property: Required] long DepartmentId,
    [property: Required] long RequestedById,
    [property: Required, StringLength(150)] string Title,
    [property: Range(1, int.MaxValue)] int Headcount,
    [property: Range(typeof(decimal), "0", "9999999999999999")] decimal BudgetMin,
    [property: Range(typeof(decimal), "0", "9999999999999999")] decimal BudgetMax);

public sealed record UpdateRequisitionRequest(
    [property: Required] long DepartmentId,
    [property: Required, StringLength(150)] string Title,
    [property: Range(1, int.MaxValue)] int Headcount,
    [property: Range(typeof(decimal), "0", "9999999999999999")] decimal BudgetMin,
    [property: Range(typeof(decimal), "0", "9999999999999999")] decimal BudgetMax);

public sealed record CreateJobRequest(
    [property: Required] long RequisitionId,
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
    [property: StringLength(1000)] string? ResumeUrl,
    [property: Required, StringLength(30)] string Source);

public sealed record UpdateCandidateRequest(
    [property: Required, StringLength(100)] string FirstName,
    [property: Required, StringLength(100)] string LastName,
    [property: Required, EmailAddress, StringLength(256)] string Email,
    [property: Required, StringLength(20)] string Phone,
    [property: Url, StringLength(500)] string? LinkedInUrl,
    [property: Url, StringLength(500)] string? PortfolioUrl,
    [property: StringLength(1000)] string? ResumeUrl,
    [property: Required, StringLength(30)] string Source);

public sealed record CandidateDocumentRequest(
    [property: Required, StringLength(50)] string DocumentType,
    [property: Required, Url, StringLength(500)] string FileUrl);

public sealed record CandidateResumeRequest([property: Required, Url, StringLength(500)] string ResumeUrl);

public sealed record CreateApplicationRequest([property: Required] long JobId, [property: Required] long CandidateId);
public sealed record UpdateApplicationRequest([property: Range(typeof(decimal), "0", "100")] decimal? MatchScore);
public sealed record ApplicationStatusRequest([property: Required] string Status);

public sealed record CreateInterviewRequest(
    [property: Required] long ApplicationId,
    [property: Required, StringLength(100)] string RoundName,
    DateTime ScheduledAtUtc,
    [property: Range(1, 1440)] int DurationMinutes,
    [property: Url, StringLength(500)] string? MeetingLink,
    [property: StringLength(200)] string? Location);

public sealed record UpdateInterviewRequest(
    [property: Required, StringLength(100)] string RoundName,
    DateTime ScheduledAtUtc,
    [property: Range(1, 1440)] int DurationMinutes,
    [property: Url, StringLength(500)] string? MeetingLink,
    [property: StringLength(200)] string? Location);

public sealed record RescheduleInterviewRequest(DateTime ScheduledAtUtc);
public sealed record InterviewFeedbackRequest(
    [property: Required] long InterviewerUserId,
    [property: Range(1, 5)] int Rating,
    string? Strengths,
    string? Concerns,
    [property: Required, StringLength(30)] string Recommendation);

public sealed record CreateOfferRequest(
    [property: Required] long ApplicationId,
    [property: Range(typeof(decimal), "0.01", "9999999999999999")] decimal OfferedSalary,
    DateOnly JoiningDate,
    DateOnly ExpiryDate,
    [Url, StringLength(500)] string? OfferLetterUrl);

public sealed record UpdateOfferRequest(
    [property: Range(typeof(decimal), "0.01", "9999999999999999")] decimal OfferedSalary,
    DateOnly JoiningDate,
    DateOnly ExpiryDate,
    [Url, StringLength(500)] string? OfferLetterUrl);











