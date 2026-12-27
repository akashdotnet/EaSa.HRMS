using Microsoft.AspNetCore.Mvc;

namespace EaSa.HRMS.API.Controllers;

[ApiController]
[Route("api/v1/onboarding")]
public sealed class OnboardingController : RouteScaffoldController
{
    [HttpGet]
    public IActionResult GetOnboardings() => NotImplementedRoute();

    [HttpPost]
    public IActionResult StartOnboarding() => NotImplementedRoute();

    [HttpGet("{id:guid}")]
    public IActionResult GetOnboarding(Guid id) => NotImplementedRoute();

    [HttpPost("{id:guid}/tasks")]
    public IActionResult AddTask(Guid id) => NotImplementedRoute();

    [HttpPatch("tasks/{taskId:guid}/complete")]
    public IActionResult CompleteTask(Guid taskId) => NotImplementedRoute();

    [HttpPost("{id:guid}/documents")]
    public IActionResult UploadDocument(Guid id) => NotImplementedRoute();

    [HttpPost("{id:guid}/complete")]
    public IActionResult CompleteOnboarding(Guid id) => NotImplementedRoute();

    [HttpPost("{id:guid}/convert-to-employee")]
    public IActionResult ConvertToEmployee(Guid id) => NotImplementedRoute();
}
