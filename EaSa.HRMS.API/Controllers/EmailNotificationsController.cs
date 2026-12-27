using Microsoft.AspNetCore.Mvc;

namespace EaSa.HRMS.API.Controllers;

[ApiController]
[Route("api/v1")]
public sealed class EmailNotificationsController : RouteScaffoldController
{
    [HttpGet("email-templates")]
    public IActionResult GetEmailTemplates() => NotImplementedRoute();

    [HttpPost("email-templates")]
    public IActionResult CreateEmailTemplate() => NotImplementedRoute();

    [HttpPut("email-templates/{id:guid}")]
    public IActionResult UpdateEmailTemplate(Guid id) => NotImplementedRoute();

    [HttpPost("emails/send")]
    public IActionResult SendEmail() => NotImplementedRoute();

    [HttpGet("emails/logs")]
    public IActionResult GetEmailLogs() => NotImplementedRoute();

    [HttpGet("notifications")]
    public IActionResult GetNotifications() => NotImplementedRoute();

    [HttpPatch("notifications/{id:guid}/read")]
    public IActionResult MarkNotificationRead(Guid id) => NotImplementedRoute();

    [HttpPatch("notifications/read-all")]
    public IActionResult MarkAllNotificationsRead() => NotImplementedRoute();
}
