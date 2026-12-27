using EaSa.HRMS.DataLayer.Interface;
using Microsoft.AspNetCore.Identity;
using Microsoft.AspNetCore.Mvc;

namespace EaSa.HRMS.API.Controllers;

[ApiController]
[Route("api/v1")]
public sealed class UsersRolesController(IRecruitmentRepository repository) : ControllerBase
{
    private readonly PasswordHasher<object> _passwordHasher = new();

    [HttpGet("users")]
    public Task<IReadOnlyList<Dictionary<string, object?>>> GetUsers(CancellationToken ct) => repository.QueryAsync("SELECT UserId, CompanyId, Name, Email, IsActive, CreatedAtUtc, UpdatedAtUtc FROM recruitment.Users ORDER BY Name", ct);

    [HttpPost("users")]
    public async Task<IActionResult> CreateUser(CreateRecruitmentUserRequest request, CancellationToken ct)
    {
        var hash = _passwordHasher.HashPassword(new object(), request.Password);
        var row = await repository.QuerySingleOrDefaultAsync("INSERT INTO recruitment.Users (CompanyId, Name, Email, PasswordHash, IsActive) OUTPUT INSERTED.UserId, INSERTED.CompanyId, INSERTED.Name, INSERTED.Email, INSERTED.IsActive, INSERTED.CreatedAtUtc VALUES (@CompanyId, @Name, @Email, @PasswordHash, 1)", ct, ("@CompanyId", request.CompanyId), ("@Name", request.Name), ("@Email", request.Email), ("@PasswordHash", hash));
        return row is null ? Conflict() : Created($"/api/v1/users/{row["UserId"]}", row);
    }

    [HttpGet("users/{id:long}")]
    public async Task<IActionResult> GetUser(long id, CancellationToken ct)
    {
        var row = await repository.QuerySingleOrDefaultAsync("SELECT UserId, CompanyId, Name, Email, IsActive, CreatedAtUtc, UpdatedAtUtc FROM recruitment.Users WHERE UserId=@Id", ct, ("@Id", id));
        return row is null ? NotFound() : Ok(row);
    }

    [HttpPut("users/{id:long}")]
    public async Task<IActionResult> UpdateUser(long id, UpdateRecruitmentUserRequest request, CancellationToken ct)
    {
        var row = await repository.QuerySingleOrDefaultAsync("UPDATE recruitment.Users SET Name=@Name, Email=@Email, UpdatedAtUtc=SYSUTCDATETIME() OUTPUT INSERTED.UserId, INSERTED.CompanyId, INSERTED.Name, INSERTED.Email, INSERTED.IsActive, INSERTED.CreatedAtUtc, INSERTED.UpdatedAtUtc WHERE UserId=@Id", ct, ("@Id", id), ("@Name", request.Name), ("@Email", request.Email));
        return row is null ? NotFound() : Ok(row);
    }

    [HttpPatch("users/{id:long}/status")]
    public async Task<IActionResult> UpdateUserStatus(long id, UserStatusRequest request, CancellationToken ct)
    {
        var row = await repository.QuerySingleOrDefaultAsync("UPDATE recruitment.Users SET IsActive=@IsActive, UpdatedAtUtc=SYSUTCDATETIME() OUTPUT INSERTED.UserId, INSERTED.Name, INSERTED.Email, INSERTED.IsActive WHERE UserId=@Id", ct, ("@Id", id), ("@IsActive", request.IsActive));
        return row is null ? NotFound() : Ok(row);
    }

    [HttpGet("roles")]
    public Task<IReadOnlyList<Dictionary<string, object?>>> GetRoles(CancellationToken ct) => repository.QueryAsync("SELECT r.*, c.CompanyName FROM recruitment.Roles r JOIN recruitment.Companies c ON c.CompanyId=r.CompanyId ORDER BY r.RoleName", ct);

    [HttpPost("roles")]
    public async Task<IActionResult> CreateRole(CreateRoleRequest request, CancellationToken ct)
    {
        var row = await repository.QuerySingleOrDefaultAsync("INSERT INTO recruitment.Roles (CompanyId, RoleName) OUTPUT INSERTED.* VALUES (@CompanyId, @RoleName)", ct, ("@CompanyId", request.CompanyId), ("@RoleName", request.RoleName));
        return row is null ? Conflict() : Created($"/api/v1/roles/{row["RoleId"]}", row);
    }

    [HttpPut("roles/{id:long}")]
    public async Task<IActionResult> UpdateRole(long id, CreateRoleRequest request, CancellationToken ct)
    {
        var row = await repository.QuerySingleOrDefaultAsync("UPDATE recruitment.Roles SET CompanyId=@CompanyId, RoleName=@RoleName, IsActive=@IsActive OUTPUT INSERTED.* WHERE RoleId=@Id", ct, ("@Id", id), ("@CompanyId", request.CompanyId), ("@RoleName", request.RoleName), ("@IsActive", request.IsActive));
        return row is null ? NotFound() : Ok(row);
    }

    [HttpGet("permissions")]
    public Task<IReadOnlyList<Dictionary<string, object?>>> GetPermissions(CancellationToken ct) => repository.QueryAsync("SELECT * FROM recruitment.Permissions ORDER BY PermissionCode", ct);

    [HttpPut("roles/{id:long}/permissions")]
    public async Task<IActionResult> ReplaceRolePermissions(long id, RolePermissionsRequest request, CancellationToken ct)
    {
        await repository.ExecuteAsync("DELETE FROM recruitment.RolePermissions WHERE RoleId=@Id", ct, ("@Id", id));
        foreach (var permissionId in request.PermissionIds.Distinct())
            await repository.ExecuteAsync("INSERT INTO recruitment.RolePermissions (RoleId, PermissionId) SELECT @RoleId, @PermissionId WHERE EXISTS (SELECT 1 FROM recruitment.Permissions WHERE PermissionId=@PermissionId)", ct, ("@RoleId", id), ("@PermissionId", permissionId));
        return Ok(new { RoleId = id, PermissionIds = request.PermissionIds });
    }
}

public sealed record CreateRecruitmentUserRequest(long CompanyId, string Name, string Email, string Password);
public sealed record UpdateRecruitmentUserRequest(string Name, string Email);
public sealed record UserStatusRequest(bool IsActive);
public sealed record CreateRoleRequest(long CompanyId, string RoleName, bool IsActive = true);
public sealed record RolePermissionsRequest(long[] PermissionIds);
