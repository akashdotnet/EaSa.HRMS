
using EaSa.HRMS.API.Services.Interface;
using EaSa.HRMS.Common.Model.V1.Request.Auth;
using EaSa.HRMS.DataLayer.Interface;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.RateLimiting;
using System.Security.Claims;
using EmployeeAuth = EaSa.HRMS.Common.Model.V1.Request.Auth;

namespace EaSa.HRMS.API.Controllers
{

    [ApiController]
    [Route("api/v1/employee/auth")]
    public class EmployeeAuthController : ControllerBase
    {
        private readonly IEmployeeAuthService _authService;

        public EmployeeAuthController(
            IEmployeeAuthService authService)
        {
            _authService = authService;
        }
        [EnableRateLimiting("auth")]
        // 1. Employee Login
        [HttpPost("login")]
        [AllowAnonymous]
        public async Task<IActionResult> Login(
            [FromBody] EmployeeAuth.EmployeeLoginRequest request)
        {
            var result = await _authService.LoginAsync(request);

            if (!result.Success)
                return Unauthorized(result);

            return Ok(result);
        }

        // 2. Employee Logout
        [HttpPost("logout")]
        [Authorize]
        public async Task<IActionResult> Logout()
        {
            var employeeId = GetEmployeeId();
            var getSessionId = GetSessionId();
            var result = await _authService.LogoutAsync(employeeId,Guid.Parse(getSessionId));

            return Ok(result);
        }

        // 3. Forgot Password
        [HttpPost("forgot-password")]
        [AllowAnonymous]
        public async Task<IActionResult> ForgotPassword(
            [FromBody] EmployeeAuth.EmployeeForgotPasswordRequest request)
        {
            await _authService.ForgotPasswordAsync(request);

            return Ok(new
            {
                Success = true,
                Message =
                    "If the account exists, recovery instructions will be sent."
            });
        }

        // 4. Send OTP
        [HttpPost("send-otp")]
        [Authorize]
        public async Task<IActionResult> SendOtp(
            [FromBody] EmployeeOtpRequest request)
        {
            var result = await _authService.SendOtpAsync(
                GetEmployeeId(),
                request);

            return Ok(result);
        }

        // 5. Resend OTP
        [HttpPost("resend-otp")]
        [Authorize]
        public async Task<IActionResult> ResendOtp(
            [FromBody] EmployeeOtpRequest request)
        {
            var result = await _authService.ResendOtpAsync(
                GetEmployeeId(),
                request);

            return Ok(result);
        }

        // 6. Verify OTP
        [HttpPost("verify-otp")]
        [AllowAnonymous]
        public async Task<IActionResult> VerifyOtp(
            [FromBody] EmployeeAuth.VEmployeeerifyOtpRequest request)
        {
            var result = await _authService.VerifyOtpAsync(request);

            if (!result.Success)
                return BadRequest(result);

            return Ok(result);
        }

        // 7. Reset Password
        [HttpPost("reset-password")]
        [AllowAnonymous]
        public async Task<IActionResult> ResetPassword(
            [FromBody] EmployeeAuth.EmployeeResetPasswordRequest request)
        {
            var result = await _authService.ResetPasswordAsync(request);

            if (!result.Success)
                return BadRequest(result);

            return Ok(result);
        }

        // 8. Change Password
        [HttpPost("change-password")]
        [Authorize]
        public async Task<IActionResult> ChangePassword(
            [FromBody] EmployeeAuth.EmployeeChangePasswordRequest request)
        {
            var result = await _authService.ChangePasswordAsync(
                GetEmployeeId(),
                request);

            if (!result.Success)
                return BadRequest(result);

            return Ok(result);
        }

        // 9. Refresh Token
        [HttpPost("refresh-token")]
        [AllowAnonymous]
        public async Task<IActionResult> RefreshToken(
            [FromBody] EmployeeAuth.EmployeeRefreshTokenRequest request)
        {
            var result = await _authService.RefreshTokenAsync(request);

            if (!result.Success)
                return Unauthorized(result);

            return Ok(result);
        }

        // 10. Logout All Devices
        [HttpPost("logout-all")]
        [Authorize]
        public async Task<IActionResult> LogoutAll()
        {
            var result = await _authService.LogoutAllAsync(
                GetEmployeeId());

            return Ok(result);
        }

        // 11. Employee Login History
        [HttpGet("login-history")]
        [Authorize]
        public async Task<IActionResult> GetLoginHistory()
        {
            var result = await _authService.GetLoginHistoryAsync(
                GetEmployeeId());

            return Ok(result);
        }

        // 12. Current Employee Profile
        [HttpGet("me")]
        [Authorize]
        public async Task<IActionResult> GetCurrentEmployee()
        {
            var result = await _authService.GetCurrentEmployeeAsync(
                GetEmployeeId());

            return Ok(result);
        }

        private long GetEmployeeId()
        {
            var value = User.FindFirstValue(
                ClaimTypes.NameIdentifier);

            if (!long.TryParse(value, out var employeeId))
                throw new UnauthorizedAccessException(
                    "Invalid employee identity.");

            return employeeId;
        }

        private string GetSessionId()
        {
            return User.FindFirstValue("sid")
                ?? throw new UnauthorizedAccessException(
                    "Session identifier missing.");
        }
    }
   
}
