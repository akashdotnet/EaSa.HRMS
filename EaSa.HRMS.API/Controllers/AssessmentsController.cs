using Microsoft.AspNetCore.Mvc;

namespace EaSa.HRMS.API.Controllers;

[ApiController]
[Route("api/v1")]
public sealed class AssessmentsController : RouteScaffoldController
{
    [HttpGet("assessments")]
    public IActionResult GetAssessments() => NotImplementedRoute();

    [HttpPost("assessments")]
    public IActionResult CreateAssessment() => NotImplementedRoute();

    [HttpPut("assessments/{id:guid}")]
    public IActionResult UpdateAssessment(Guid id) => NotImplementedRoute();

    [HttpPost("assessments/{id:guid}/questions")]
    public IActionResult AddQuestions(Guid id) => NotImplementedRoute();

    [HttpPost("applications/{id:guid}/assessments")]
    public IActionResult AssignAssessment(Guid id) => NotImplementedRoute();

    [HttpGet("applications/{id:guid}/assessments")]
    public IActionResult GetApplicationAssessments(Guid id) => NotImplementedRoute();

    [HttpPost("candidate-assessments/{id:guid}/submit")]
    public IActionResult SubmitCandidateAssessment(Guid id) => NotImplementedRoute();

    [HttpGet("candidate-assessments/{id:guid}/result")]
    public IActionResult GetCandidateAssessmentResult(Guid id) => NotImplementedRoute();
}
