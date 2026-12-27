using Microsoft.AspNetCore.Mvc;

namespace EaSa.HRMS.API.Controllers;

[ApiController]
[Route("api/v1")]
public sealed class OrganizationMastersController : RouteScaffoldController
{
    [HttpGet("companies")]
    public IActionResult GetCompanies() => NotImplementedRoute();

    [HttpPost("companies")]
    public IActionResult CreateCompany() => NotImplementedRoute();

    [HttpPut("companies/{id:guid}")]
    public IActionResult UpdateCompany(Guid id) => NotImplementedRoute();

    [HttpGet("departments")]
    public IActionResult GetDepartments() => NotImplementedRoute();

    [HttpPost("departments")]
    public IActionResult CreateDepartment() => NotImplementedRoute();

    [HttpPut("departments/{id:guid}")]
    public IActionResult UpdateDepartment(Guid id) => NotImplementedRoute();

    [HttpGet("designations")]
    public IActionResult GetDesignations() => NotImplementedRoute();

    [HttpPost("designations")]
    public IActionResult CreateDesignation() => NotImplementedRoute();

    [HttpGet("locations")]
    public IActionResult GetLocations() => NotImplementedRoute();

    [HttpGet("skills")]
    public IActionResult GetSkills() => NotImplementedRoute();

    [HttpPost("skills")]
    public IActionResult CreateSkill() => NotImplementedRoute();

    [HttpGet("employment-types")]
    public IActionResult GetEmploymentTypes() => NotImplementedRoute();
}
