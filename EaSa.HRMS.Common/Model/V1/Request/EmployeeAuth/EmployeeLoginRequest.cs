using System.ComponentModel.DataAnnotations;

namespace EaSa.HRMS.Common.Model.V1.Request.Auth;

public class EmployeeLoginRequest
{
    [Required]
    public string LoginIdentifier { get; set; } = "";

    [Required]
    public string Password { get; set; } = "";
}
