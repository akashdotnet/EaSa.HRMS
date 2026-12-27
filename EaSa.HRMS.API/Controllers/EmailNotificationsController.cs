using EaSa.HRMS.DataLayer.Interface;
using Microsoft.AspNetCore.Mvc;

namespace EaSa.HRMS.API.Controllers;

[ApiController]
[Route("api/v1")]
public sealed class EmailNotificationsController(IRecruitmentRepository repository) : ControllerBase
{
    [HttpGet("email-templates")]
    public Task<IReadOnlyList<Dictionary<string, object?>>> GetEmailTemplates(CancellationToken ct) => repository.QueryAsync("SELECT * FROM recruitment.EmailTemplates ORDER BY Name", ct);

    [HttpPost("email-templates")]
    public async Task<IActionResult> CreateEmailTemplate(EmailTemplateRequest request, CancellationToken ct)
    {
        var row = await repository.QuerySingleOrDefaultAsync("INSERT INTO recruitment.EmailTemplates (CompanyId, Name, Subject, Body) OUTPUT INSERTED.* VALUES (@CompanyId, @Name, @Subject, @Body)", ct, ("@CompanyId", request.CompanyId), ("@Name", request.Name), ("@Subject", request.Subject), ("@Body", request.Body));
        return row is null ? Conflict() : Created($"/api/v1/email-templates/{row["TemplateId"]}", row);
    }

    [HttpPut("email-templates/{id:long}")]
    public async Task<IActionResult> UpdateEmailTemplate(long id, EmailTemplateRequest request, CancellationToken ct)
    {
        var row = await repository.QuerySingleOrDefaultAsync("UPDATE recruitment.EmailTemplates SET CompanyId=@CompanyId, Name=@Name, Subject=@Subject, Body=@Body, IsActive=@IsActive OUTPUT INSERTED.* WHERE TemplateId=@Id", ct, ("@Id", id), ("@CompanyId", request.CompanyId), ("@Name", request.Name), ("@Subject", request.Subject), ("@Body", request.Body), ("@IsActive", request.IsActive));
        return row is null ? NotFound() : Ok(row);
    }

    [HttpPost("emails/send")]
    public async Task<IActionResult> SendEmail(SendEmailRequest request, CancellationToken ct)
    {
        var row = await repository.QuerySingleOrDefaultAsync("INSERT INTO recruitment.EmailQueue (Recipient, Subject, Body, Status) OUTPUT INSERTED.* VALUES (@Recipient, @Subject, @Body, 'Queued')", ct, ("@Recipient", request.Recipient), ("@Subject", request.Subject), ("@Body", request.Body));
        return row is null ? BadRequest() : Accepted(row);
    }

    [HttpGet("emails/logs")]
    public Task<IReadOnlyList<Dictionary<string, object?>>> GetEmailLogs(CancellationToken ct) => repository.QueryAsync("SELECT l.*, q.Recipient, q.Subject, q.Status AS QueueStatus FROM recruitment.EmailLogs l JOIN recruitment.EmailQueue q ON q.EmailId=l.EmailId ORDER BY l.SentAtUtc DESC", ct);

    [HttpGet("notifications")]
    public Task<IReadOnlyList<Dictionary<string, object?>>> GetNotifications(CancellationToken ct) => repository.QueryAsync("SELECT n.*, u.Name AS UserName FROM recruitment.Notifications n JOIN recruitment.Users u ON u.UserId=n.UserId ORDER BY n.CreatedAtUtc DESC", ct);

    [HttpPatch("notifications/{id:long}/read")]
    public async Task<IActionResult> MarkNotificationRead(long id, CancellationToken ct)
    {
        var row = await repository.QuerySingleOrDefaultAsync("UPDATE recruitment.Notifications SET IsRead=1 OUTPUT INSERTED.* WHERE NotificationId=@Id", ct, ("@Id", id));
        return row is null ? NotFound() : Ok(row);
    }

    [HttpPatch("notifications/read-all")]
    public async Task<IActionResult> MarkAllNotificationsRead(CancellationToken ct)
    {
        var count = await repository.ExecuteAsync("UPDATE recruitment.Notifications SET IsRead=1 WHERE IsRead=0", ct);
        return Ok(new { Updated = count });
    }
}

public sealed record EmailTemplateRequest(long CompanyId, string Name, string Subject, string Body, bool IsActive = true);
public sealed record SendEmailRequest(string Recipient, string Subject, string Body);
