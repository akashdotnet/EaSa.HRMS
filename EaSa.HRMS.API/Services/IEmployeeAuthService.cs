using EaSa.HRMS.Common.Model.V1.Request.Auth;
using EaSa.HRMS.Common.Model.V1.Request.EmployeeAuth;
using EaSa.HRMS.Common.Model.V1.Response.EmployeeAuth;

namespace EaSa.HRMS.API.Services.Interface
{
    public interface IEmployeeAuthService
    {
        // 1. Employee Login
        Task<EmployeeAuthResponse> LoginAsync(
            EmployeeLoginRequest request,
            CancellationToken cancellationToken = default);

        // 2. Employee Logout
        Task<EmployeeAuthResponse> LogoutAsync(
            long employeeId,
            Guid sessionId,
            CancellationToken cancellationToken = default);

        // 3. Forgot Password
        Task<EmployeeAuthResponse> ForgotPasswordAsync(
            EmployeeForgotPasswordRequest request,
            CancellationToken cancellationToken = default);

        // 4. Send OTP
        Task<EmployeeAuthResponse> SendOtpAsync(
            long employeeId,
            EmployeeOtpRequest request,
            CancellationToken cancellationToken = default);

        // 5. Resend OTP
        Task<EmployeeAuthResponse> ResendOtpAsync(
            long employeeId,
            EmployeeOtpRequest request,
            CancellationToken cancellationToken = default);

        // 6. Verify OTP
        Task<EmployeeAuthResponse> VerifyOtpAsync(
            VEmployeeerifyOtpRequest request,
            CancellationToken cancellationToken = default);

        // 7. Reset Password
        Task<EmployeeAuthResponse> ResetPasswordAsync(
            EmployeeResetPasswordRequest request,
            CancellationToken cancellationToken = default);

        // 8. Change Password
        Task<EmployeeAuthResponse> ChangePasswordAsync(
            long employeeId,
            EmployeeChangePasswordRequest request,
            CancellationToken cancellationToken = default);

        // 9. Refresh Token
        Task<EmployeeAuthResponse> RefreshTokenAsync(
            EmployeeRefreshTokenRequest request,
            CancellationToken cancellationToken = default);

        // 10. Logout All Devices
        Task<EmployeeAuthResponse> LogoutAllAsync(
            long employeeId,
            CancellationToken cancellationToken = default);

        // 11. Employee Login History
        Task<IReadOnlyList<EmployeeLoginHistoryRequest>>
            GetLoginHistoryAsync(
                long employeeId,
                CancellationToken cancellationToken = default);

        // 12. Current Employee Profile
        Task<EmployeeProfileRequest?> GetCurrentEmployeeAsync(
            long employeeId,
            CancellationToken cancellationToken = default);
    }
}