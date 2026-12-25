using System.ComponentModel.DataAnnotations;
using EaSa.HRMS.Common.Model.V1.Request.Employee;
using EaSa.HRMS.DataLayer.Interface;
using Microsoft.AspNetCore.Mvc;

namespace EaSa.HRMS.API.Controllers;

[Route("api/[controller]")]
[ApiController]
public sealed class EmployeeController(IEmployeeRepository employeeRepository) : ControllerBase
{
    [HttpGet]
    public async Task<IActionResult> GetAll(
        [FromQuery] int? companyId,
        [FromQuery] string? search,
        [FromQuery, Range(1, 1_000_000)] int pageNumber = 1,
        [FromQuery, Range(1, 100)] int pageSize = 25,
        CancellationToken cancellationToken = default)
    {
        if (companyId is <= 0)
        {
            ModelState.AddModelError(nameof(companyId), "Company ID must be greater than zero.");
            return ValidationProblem(ModelState);
        }

        var employees = await employeeRepository.GetAllAsync(companyId, search, pageNumber, pageSize, cancellationToken);
        return Ok(employees);
    }

    [HttpGet("{id:int}")]
    public async Task<IActionResult> GetById(int id, CancellationToken cancellationToken)
    {
        if (id <= 0)
        {
            return BadRequest(new ProblemDetails { Title = "Employee ID must be greater than zero." });
        }

        var employee = await employeeRepository.GetByIdAsync(id, cancellationToken);
        return employee is null ? NotFound() : Ok(employee);
    }

    [HttpPost]
    public async Task<IActionResult> Create(CreateEmployeeRequest request, CancellationToken cancellationToken)
    {
        var employeeId = await employeeRepository.CreateAsync(request, cancellationToken);
        var employee = await employeeRepository.GetByIdAsync(employeeId, cancellationToken);
        return CreatedAtAction(nameof(GetById), new { id = employeeId }, employee);
    }

    [HttpPut("{id:int}")]
    public async Task<IActionResult> Update(int id, UpdateEmployeeRequest request, CancellationToken cancellationToken)
    {
        if (id <= 0)
        {
            return BadRequest(new ProblemDetails { Title = "Employee ID must be greater than zero." });
        }

        var updated = await employeeRepository.UpdateAsync(id, request, cancellationToken);
        if (!updated)
        {
            return NotFound();
        }

        var employee = await employeeRepository.GetByIdAsync(id, cancellationToken);
        return Ok(employee);
    }

    [HttpDelete("{id:int}")]
    public async Task<IActionResult> Delete(int id, CancellationToken cancellationToken)
    {
        if (id <= 0)
        {
            return BadRequest(new ProblemDetails { Title = "Employee ID must be greater than zero." });
        }

        return await employeeRepository.DeleteAsync(id, cancellationToken) ? NoContent() : NotFound();
    }
}
