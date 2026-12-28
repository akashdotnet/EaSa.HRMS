namespace EaSa.HRMS.Common.Model.V1.Request.EmployeeAuth;

public class EmployeeTokenResponse
{
    public long EmployeeId { get; set; }

    public string AccessToken { get; set; } = string.Empty;

    public string RefreshToken { get; set; } = string.Empty;

    public DateTime AccessExpiresAtUtc { get; set; }

    public EmployeeTokenResponse(
        long employeeId,
        string accessToken,
        string refreshToken,
        DateTime accessExpiresAtUtc)
    {
        EmployeeId = employeeId;
        AccessToken = accessToken;
        RefreshToken = refreshToken;
        AccessExpiresAtUtc = accessExpiresAtUtc;
    }
}