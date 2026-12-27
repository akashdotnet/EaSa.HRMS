using EaSa.HRMS.DataLayer.Interface;
using Microsoft.AspNetCore.Mvc;

namespace EaSa.HRMS.API.Controllers;

[ApiController]
[Route("api/v1")]
public sealed class OrganizationMastersController(IRecruitmentRepository repository) : ControllerBase
{
    [HttpGet("companies")]
    public Task<IReadOnlyList<Dictionary<string, object?>>> GetCompanies(CancellationToken ct) => repository.QueryAsync("SELECT * FROM recruitment.Companies ORDER BY CompanyName", ct);

    [HttpPost("companies")]
    public async Task<IActionResult> CreateCompany(CompanyRequest request, CancellationToken ct)
    {
        var row = await repository.QuerySingleOrDefaultAsync("INSERT INTO recruitment.Companies (CompanyName, Code) OUTPUT INSERTED.* VALUES (@Name, @Code)", ct, ("@Name", request.CompanyName), ("@Code", request.Code));
        return row is null ? BadRequest() : Created($"/api/v1/companies/{row["CompanyId"]}", row);
    }

    [HttpPut("companies/{id:long}")]
    public async Task<IActionResult> UpdateCompany(long id, CompanyRequest request, CancellationToken ct)
    {
        var row = await repository.QuerySingleOrDefaultAsync("UPDATE recruitment.Companies SET CompanyName=@Name, Code=@Code, IsActive=@IsActive, UpdatedAtUtc=SYSUTCDATETIME() OUTPUT INSERTED.* WHERE CompanyId=@Id", ct, ("@Id", id), ("@Name", request.CompanyName), ("@Code", request.Code), ("@IsActive", request.IsActive));
        return row is null ? NotFound() : Ok(row);
    }

    [HttpGet("departments")]
    public Task<IReadOnlyList<Dictionary<string, object?>>> GetDepartments(CancellationToken ct) => repository.QueryAsync("SELECT d.*, c.CompanyName FROM recruitment.Departments d JOIN recruitment.Companies c ON c.CompanyId=d.CompanyId ORDER BY d.Name", ct);

    [HttpPost("departments")]
    public async Task<IActionResult> CreateDepartment(DepartmentRequest request, CancellationToken ct)
    {
        var row = await repository.QuerySingleOrDefaultAsync("INSERT INTO recruitment.Departments (CompanyId, Name, Code) OUTPUT INSERTED.* VALUES (@CompanyId, @Name, @Code)", ct, ("@CompanyId", request.CompanyId), ("@Name", request.Name), ("@Code", request.Code));
        return row is null ? BadRequest() : Created($"/api/v1/departments/{row["DepartmentId"]}", row);
    }

    [HttpPut("departments/{id:long}")]
    public async Task<IActionResult> UpdateDepartment(long id, DepartmentRequest request, CancellationToken ct)
    {
        var row = await repository.QuerySingleOrDefaultAsync("UPDATE recruitment.Departments SET CompanyId=@CompanyId, Name=@Name, Code=@Code, IsActive=@IsActive OUTPUT INSERTED.* WHERE DepartmentId=@Id", ct, ("@Id", id), ("@CompanyId", request.CompanyId), ("@Name", request.Name), ("@Code", request.Code), ("@IsActive", request.IsActive));
        return row is null ? NotFound() : Ok(row);
    }

    [HttpGet("designations")]
    public Task<IReadOnlyList<Dictionary<string, object?>>> GetDesignations(CancellationToken ct) => repository.QueryAsync("SELECT d.*, c.CompanyName, jl.Name AS JobLevelName FROM recruitment.Designations d JOIN recruitment.Companies c ON c.CompanyId=d.CompanyId JOIN recruitment.JobLevels jl ON jl.JobLevelId=d.JobLevelId ORDER BY d.Name", ct);

    [HttpPost("designations")]
    public async Task<IActionResult> CreateDesignation(DesignationRequest request, CancellationToken ct)
    {
        var row = await repository.QuerySingleOrDefaultAsync("INSERT INTO recruitment.Designations (CompanyId, Name, JobLevelId) OUTPUT INSERTED.* VALUES (@CompanyId, @Name, @JobLevelId)", ct, ("@CompanyId", request.CompanyId), ("@Name", request.Name), ("@JobLevelId", request.JobLevelId));
        return row is null ? BadRequest() : Created($"/api/v1/designations/{row["DesignationId"]}", row);
    }

    [HttpGet("locations")]
    public Task<IReadOnlyList<Dictionary<string, object?>>> GetLocations(CancellationToken ct) => repository.QueryAsync("SELECT l.*, c.CompanyName FROM recruitment.Locations l JOIN recruitment.Companies c ON c.CompanyId=l.CompanyId ORDER BY l.Name", ct);

    [HttpGet("skills")]
    public Task<IReadOnlyList<Dictionary<string, object?>>> GetSkills(CancellationToken ct) => repository.QueryAsync("SELECT * FROM recruitment.Skills ORDER BY Name", ct);

    [HttpPost("skills")]
    public async Task<IActionResult> CreateSkill(SkillRequest request, CancellationToken ct)
    {
        var row = await repository.QuerySingleOrDefaultAsync("INSERT INTO recruitment.Skills (Name, Category) OUTPUT INSERTED.* VALUES (@Name, @Category)", ct, ("@Name", request.Name), ("@Category", request.Category));
        return row is null ? Conflict() : Created($"/api/v1/skills/{row["SkillId"]}", row);
    }

    [HttpGet("employment-types")]
    public Task<IReadOnlyList<Dictionary<string, object?>>> GetEmploymentTypes(CancellationToken ct) => repository.QueryAsync("SELECT * FROM recruitment.EmploymentTypes ORDER BY Name", ct);
}

public sealed record CompanyRequest(string CompanyName, string Code, bool IsActive = true);
public sealed record DepartmentRequest(long CompanyId, string Name, string Code, bool IsActive = true);
public sealed record DesignationRequest(long CompanyId, string Name, long JobLevelId);
public sealed record SkillRequest(string Name, string? Category);
