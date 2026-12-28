namespace EaSa.HRMS.DataLayer.Model.EmployeeAuth
{
    public sealed record EmployeeAccount(
        long EmployeeId,
        string EmployeeCode,
        string FullName,
        string Email,
        string PasswordHash,
        bool IsActive,
        bool IsLocked);

    public sealed record EmployeeSession(
        long EmployeeId,
        Guid SessionId);

    public sealed record EmployeeLoginHistoryRecord(
        DateTime LoginAtUtc,
        string Status,
        string? IpAddress);
}