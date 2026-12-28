using System.ComponentModel.DataAnnotations;

namespace EaSa.HRMS.Common.Model.V1.Request.Auth;

public class EmployeeResetPasswordRequest
{
    [Required]
    public string ResetToken { get; set; } = "";

    [Required]
    [MinLength(12)]
    public string NewPassword { get; set; } = "";
}
