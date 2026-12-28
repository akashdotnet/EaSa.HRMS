using System.ComponentModel.DataAnnotations;

namespace EaSa.HRMS.Common.Model.V1.Request.Auth;

public class EmployeeOtpRequest
{
    [Required]
    public string Purpose { get; set; } = "";
}
