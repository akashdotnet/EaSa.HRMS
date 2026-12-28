
using System.ComponentModel.DataAnnotations;

namespace EaSa.HRMS.Common.Model.V1.Request.Auth;

public class EmployeeChangePasswordRequest
{
    [Required]
    public string CurrentPassword { get; set; } = "";

    [Required]
    [MinLength(12)]
    public string NewPassword { get; set; } = "";
}
