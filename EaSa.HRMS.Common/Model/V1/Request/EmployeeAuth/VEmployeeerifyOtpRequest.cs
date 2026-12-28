using System.ComponentModel.DataAnnotations;

namespace EaSa.HRMS.Common.Model.V1.Request.Auth;

public class VEmployeeerifyOtpRequest
{
    [Required]
    public string ChallengeToken { get; set; } = "";

    [Required]
    public string Otp { get; set; } = "";
}