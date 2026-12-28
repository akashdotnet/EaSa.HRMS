using EaSa.HRMS.API.Services.Interface;
using EaSa.HRMS.Common.Model.V1.Request.Auth;
using EaSa.HRMS.Common.Model.V1.Request.EmployeeAuth;
using EaSa.HRMS.Common.Model.V1.Response.EmployeeAuth;
using EaSa.HRMS.DataLayer.Interface;
using Microsoft.Identity.Client.NativeInterop;

namespace EaSa.HRMS.API.Services;

public class EmployeeAuthService : IEmployeeAuthService
{
    private readonly IEmployeeAuthRepository _repository;
    private readonly IEmployeeSecurityService _security;

    private static readonly TimeSpan AccessLifetime =
        TimeSpan.FromMinutes(15);

    private static readonly TimeSpan RefreshLifetime =
        TimeSpan.FromDays(7);

    private static readonly TimeSpan OtpLifetime =
        TimeSpan.FromMinutes(5);

    private static readonly TimeSpan ResetLifetime =
        TimeSpan.FromMinutes(15);

    public EmployeeAuthService(
        IEmployeeAuthRepository repository,
        IEmployeeSecurityService security)
    {
        _repository = repository;
        _security = security;
    }

    // 1. EMPLOYEE LOGIN
    public async Task<EmployeeAuthResponse> LoginAsync(
        EmployeeLoginRequest request,
        CancellationToken cancellationToken = default)
    {
        if (string.IsNullOrWhiteSpace(request.LoginIdentifier) ||
            string.IsNullOrWhiteSpace(request.Password))
        {
            return Fail("Invalid login credentials.");
        }

        var employee = await _repository.FindForLoginAsync(
            request.LoginIdentifier,
            cancellationToken);

        if (employee == null ||
            !employee.IsActive ||
            employee.IsLocked)
        {
            await _repository.RecordFailedLoginAsync(
                employee?.EmployeeId,
                request.LoginIdentifier,
                cancellationToken);

            return Fail("Invalid login credentials.");
        }

        if (!_security.VerifyPassword(
            request.Password,
            employee.PasswordHash))
        {
            await _repository.RecordFailedLoginAsync(
                employee.EmployeeId,
                request.LoginIdentifier,
                cancellationToken);

            return Fail("Invalid login credentials.");
        }

        var sessionId = Guid.NewGuid();

        var accessToken = _security.GenerateToken();
        var refreshToken = _security.GenerateToken();

        var now = DateTime.UtcNow;

        var accessExpiry = now.Add(AccessLifetime);
        var refreshExpiry = now.Add(RefreshLifetime);

        await _repository.CreateSessionAsync(
            employee.EmployeeId,
            sessionId,
            _security.HashToken(accessToken),
            _security.HashToken(refreshToken),
            accessExpiry,
            refreshExpiry,
            cancellationToken);

        return Success(
            "Employee login successful.",
            new EmployeeTokenResponse(
                employee.EmployeeId,
                accessToken,
                refreshToken,
                accessExpiry));
    }

    // 2. EMPLOYEE LOGOUT
    public async Task<EmployeeAuthResponse> LogoutAsync(
        long employeeId,
        Guid sessionId,
        CancellationToken cancellationToken = default)
    {
        await _repository.RevokeSessionAsync(
            employeeId,
            sessionId,
            cancellationToken);

        return Success("Employee logout successful.");
    }

    // 3. FORGOT PASSWORD
    public async Task<EmployeeAuthResponse> ForgotPasswordAsync(
        EmployeeForgotPasswordRequest request,
        CancellationToken cancellationToken = default)
    {
        const string message =
            "If the account exists, recovery instructions will be sent.";

        var employee = await _repository.FindByEmailAsync(
            request.Email,
            cancellationToken);

        if (employee == null || !employee.IsActive)
            return Success(message);

        var resetToken = _security.GenerateToken();

        await _repository.SavePasswordResetTokenAsync(
            employee.EmployeeId,
            _security.HashToken(resetToken),
            DateTime.UtcNow.Add(ResetLifetime),
            cancellationToken);

        //await _notifications.SendPasswordResetAsync(
        //    employee.Email,
        //    resetToken,
        //    cancellationToken);

        return Success(message);
    }

    // 4. SEND OTP
    public async Task<EmployeeAuthResponse> SendOtpAsync(
        long employeeId,
        EmployeeOtpRequest request,
        CancellationToken cancellationToken = default)
    {
        var employee = await _repository.FindByIdAsync(
            employeeId,
            cancellationToken);

        if (employee == null || !employee.IsActive)
            return Fail("Employee account unavailable.");

        if (string.IsNullOrWhiteSpace(request.Purpose))
            return Fail("OTP purpose is required.");

        var canSend = await _repository.CanResendOtpAsync(
            employeeId,
            request.Purpose,
            cancellationToken);

        if (!canSend)
            return Fail("Please wait before requesting another OTP.");

        var otp = _security.GenerateOtp();
        var challengeToken = _security.GenerateToken();

        await _repository.SaveOtpAsync(
            employeeId,
            request.Purpose,
            _security.HashToken(challengeToken),
            _security.HashOtp(challengeToken, otp),
            DateTime.UtcNow.Add(OtpLifetime),
            cancellationToken);

        //await _notifications.SendOtpAsync(
        //    employee.Email,
        //    otp,
        //    cancellationToken);

        return Success(
            "OTP sent successfully.",
            new
            {
                ChallengeToken = challengeToken,
                ExpiresInSeconds = 300
            });
    }

    // 5. RESEND OTP
    public Task<EmployeeAuthResponse> ResendOtpAsync(
        long employeeId,
        EmployeeOtpRequest request,
        CancellationToken cancellationToken = default)
    {
        return SendOtpAsync(
            employeeId,
            request,
            cancellationToken);
    }

    // 6. VERIFY OTP
    public async Task<EmployeeAuthResponse> VerifyOtpAsync(
        VEmployeeerifyOtpRequest request,
        CancellationToken cancellationToken = default)
    {
        if (string.IsNullOrWhiteSpace(request.ChallengeToken) ||
            string.IsNullOrWhiteSpace(request.Otp))
        {
            return Fail("Invalid OTP.");
        }

        var verified = await _repository.ConsumeOtpAsync(
            _security.HashToken(request.ChallengeToken),
            _security.HashOtp(
                request.ChallengeToken,
                request.Otp),
            cancellationToken);

        return verified
            ? Success("OTP verified successfully.")
            : Fail("Invalid or expired OTP.");
    }

    // 7. RESET PASSWORD
    public async Task<EmployeeAuthResponse> ResetPasswordAsync(
        EmployeeResetPasswordRequest request,
        CancellationToken cancellationToken = default)
    {
        if (!IsValidPassword(request.NewPassword))
            return Fail(
                "Password does not meet security requirements.");

        var passwordHash = _security.HashPassword(
            request.NewPassword);

        var updated = await _repository.ConsumePasswordResetAsync(
            _security.HashToken(request.ResetToken),
            passwordHash,
            cancellationToken);

        return updated
            ? Success("Password reset successfully.")
            : Fail("Invalid or expired reset token.");
    }

    // 8. CHANGE PASSWORD
    public async Task<EmployeeAuthResponse> ChangePasswordAsync(
        long employeeId,
       EmployeeChangePasswordRequest request,
        CancellationToken cancellationToken = default)
    {
        var employee = await _repository.FindByIdAsync(
            employeeId,
            cancellationToken);

        if (employee == null || !employee.IsActive)
            return Fail("Employee account unavailable.");

        if (!_security.VerifyPassword(
            request.CurrentPassword,
            employee.PasswordHash))
        {
            return Fail("Current password is incorrect.");
        }

        if (!IsValidPassword(request.NewPassword))
            return Fail(
                "Password does not meet security requirements.");

        if (_security.VerifyPassword(
            request.NewPassword,
            employee.PasswordHash))
        {
            return Fail(
                "New password must differ from current password.");
        }

        await _repository.UpdatePasswordAsync(
            employeeId,
            _security.HashPassword(request.NewPassword),
            cancellationToken);

        await _repository.RevokeAllSessionsAsync(
            employeeId,
            cancellationToken);

        return Success(
            "Password changed successfully. Please login again.");
    }

    // 9. REFRESH TOKEN
    public async Task<EmployeeAuthResponse> RefreshTokenAsync(
        EmployeeRefreshTokenRequest request,
        CancellationToken cancellationToken = default)
    {
        if (string.IsNullOrWhiteSpace(request.RefreshToken))
            return Fail("Invalid refresh token.");

        var accessToken = _security.GenerateToken();
        var refreshToken = _security.GenerateToken();

        var now = DateTime.UtcNow;
        var accessExpiry = now.Add(AccessLifetime);

        var session = await _repository.RotateRefreshTokenAsync(
            _security.HashToken(request.RefreshToken),
            _security.HashToken(accessToken),
            _security.HashToken(refreshToken),
            accessExpiry,
            now.Add(RefreshLifetime),
            cancellationToken);

        if (session == null)
            return Fail("Invalid or expired refresh token.");

        return Success(
            "Token refreshed successfully.",
            new EmployeeTokenResponse(
                session.EmployeeId,
                accessToken,
                refreshToken,
                accessExpiry));
    }

    // 10. LOGOUT ALL DEVICES
    public async Task<EmployeeAuthResponse> LogoutAllAsync(
        long employeeId,
        CancellationToken cancellationToken = default)
    {
        await _repository.RevokeAllSessionsAsync(
            employeeId,
            cancellationToken);

        return Success("Logged out from all devices.");
    }

    // 11. EMPLOYEE LOGIN HISTORY
    public async Task<IReadOnlyList<EmployeeLoginHistoryRequest>>
        GetLoginHistoryAsync(
            long employeeId,
            CancellationToken cancellationToken = default)
    {
        var records = await _repository.GetLoginHistoryAsync(
            employeeId,
            cancellationToken);

        return records
            .Select(x => new EmployeeLoginHistoryRequest(
                x.LoginAtUtc,
                x.Status,
                x.IpAddress))
            .ToList();
    }

    // 12. CURRENT EMPLOYEE PROFILE
    public async Task<EmployeeProfileRequest?> GetCurrentEmployeeAsync(
        long employeeId,
        CancellationToken cancellationToken = default)
    {
        var employee = await _repository.FindByIdAsync(
            employeeId,
            cancellationToken);

        if (employee == null || !employee.IsActive)
            return null;

        return new EmployeeProfileRequest(
            employee.EmployeeId,
            employee.EmployeeCode,
            employee.FullName,
            employee.Email);
    }

    // PASSWORD VALIDATION
    private static bool IsValidPassword(string? password)
    {
        if (string.IsNullOrWhiteSpace(password) ||
            password.Length < 12)
            return false;

        return password.Any(char.IsUpper)
            && password.Any(char.IsLower)
            && password.Any(char.IsDigit)
            && password.Any(ch => !char.IsLetterOrDigit(ch));
    }

    // SUCCESS RESPONSE
    private static EmployeeAuthResponse Success(
        string message,
        object? data = null)
    {
        return new EmployeeAuthResponse(
            true,
            message,
            data);
    }

    // FAILED RESPONSE
    private static EmployeeAuthResponse Fail(string message)
    {
        return new EmployeeAuthResponse(
            false,
            message);
    }

}
