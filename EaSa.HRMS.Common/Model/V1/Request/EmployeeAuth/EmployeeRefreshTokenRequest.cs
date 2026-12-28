
using System.ComponentModel.DataAnnotations;

namespace EaSa.HRMS.Common.Model.V1.Request.Auth;

public class EmployeeRefreshTokenRequest
{
    [Required]
    public string RefreshToken { get; set; } = "";
}
