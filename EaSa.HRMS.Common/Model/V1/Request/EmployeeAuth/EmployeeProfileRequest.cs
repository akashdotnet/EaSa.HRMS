
namespace EaSa.HRMS.Common.Model.V1.Request.EmployeeAuth;

public class EmployeeProfileRequest
{
    public long EmployeeId { get; set; }

    public string EmployeeCode { get; set; } = string.Empty;

    public string FullName { get; set; } = string.Empty;

    public string Email { get; set; } = string.Empty;

    public EmployeeProfileRequest(
        long employeeId,
        string employeeCode,
        string fullName,
        string email)
    {
        EmployeeId = employeeId;
        EmployeeCode = employeeCode;
        FullName = fullName;
        Email = email;
    }
}
