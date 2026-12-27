using Microsoft.AspNetCore.Mvc;

namespace EaSa.HRMS.API.Controllers;

[ApiController]
[Route("api/v1")]
public sealed class UsersRolesController : RouteScaffoldController
{
    [HttpGet("users")]
    public IActionResult GetUsers() => NotImplementedRoute();

    [HttpPost("users")]
    public IActionResult CreateUser() => NotImplementedRoute();

    [HttpGet("users/{id:guid}")]
    public IActionResult GetUser(Guid id) => NotImplementedRoute();

    [HttpPut("users/{id:guid}")]
    public IActionResult UpdateUser(Guid id) => NotImplementedRoute();

    [HttpPatch("users/{id:guid}/status")]
    public IActionResult UpdateUserStatus(Guid id) => NotImplementedRoute();

    [HttpGet("roles")]
    public IActionResult GetRoles() => NotImplementedRoute();

    [HttpPost("roles")]
    public IActionResult CreateRole() => NotImplementedRoute();

    [HttpPut("roles/{id:guid}")]
    public IActionResult UpdateRole(Guid id) => NotImplementedRoute();

    [HttpGet("permissions")]
    public IActionResult GetPermissions() => NotImplementedRoute();

    [HttpPut("roles/{id:guid}/permissions")]
    public IActionResult ReplaceRolePermissions(Guid id) => NotImplementedRoute();
}
