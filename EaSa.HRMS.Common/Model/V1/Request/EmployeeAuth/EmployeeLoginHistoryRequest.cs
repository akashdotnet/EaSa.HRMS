
namespace EaSa.HRMS.Common.Model.V1.Request.EmployeeAuth;

public class EmployeeLoginHistoryRequest
{
    public DateTime LoginAtUtc { get; set; }

    public string Status { get; set; } = string.Empty;

    public string? IpAddress { get; set; }

    public EmployeeLoginHistoryRequest(
        DateTime loginAtUtc,
        string status,
        string? ipAddress)
    {
        LoginAtUtc = loginAtUtc;
        Status = status;
        IpAddress = ipAddress;
    }
}
