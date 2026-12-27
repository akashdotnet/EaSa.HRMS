namespace EaSa.HRMS.DataLayer.Model.Authentication;

public sealed record AuthUser(long UserId, long CompanyId, string Name, string Email, string PasswordHash);

public sealed record AuthenticatedSessionUser(
    long UserId,
    long CompanyId,
    string Name,
    string Email,
    Guid SessionId,
    IReadOnlyList<string> Roles,
    IReadOnlyList<string> Permissions);

public sealed record PasswordResetAccount(long UserId, string Email);
