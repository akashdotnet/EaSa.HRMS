using EaSa.HRMS.Common.Model.V1.Request.EmployeeAuth;
using EaSa.HRMS.DataLayer.Model.EmployeeAuth;

namespace EaSa.HRMS.DataLayer.Interface
{
    public interface IEmployeeAuthRepository
    {
        Task<EmployeeAccount?> FindForLoginAsync(
            string loginIdentifier,
            CancellationToken ct);

        Task<EmployeeAccount?> FindByEmailAsync(
            string email,
            CancellationToken ct);

        Task<EmployeeAccount?> FindByIdAsync(
            long employeeId,
            CancellationToken ct);

        Task RecordFailedLoginAsync(
            long? employeeId,
            string loginIdentifier,
            CancellationToken ct);

        Task CreateSessionAsync(
            long employeeId,
            Guid sessionId,
            string accessTokenHash,
            string refreshTokenHash,
            DateTime accessExpiresAtUtc,
            DateTime refreshExpiresAtUtc,
            CancellationToken ct);

        Task<EmployeeSession?> RotateRefreshTokenAsync(
            string oldRefreshTokenHash,
            string newAccessTokenHash,
            string newRefreshTokenHash,
            DateTime accessExpiresAtUtc,
            DateTime refreshExpiresAtUtc,
            CancellationToken ct);

        Task RevokeSessionAsync(
            long employeeId,
            Guid sessionId,
            CancellationToken ct);

        Task RevokeAllSessionsAsync(
            long employeeId,
            CancellationToken ct);

        Task SaveOtpAsync(
            long employeeId,
            string purpose,
            string challengeHash,
            string otpHash,
            DateTime expiresAtUtc,
            CancellationToken ct);

        Task<bool> CanResendOtpAsync(
            long employeeId,
            string purpose,
            CancellationToken ct);

        Task<bool> ConsumeOtpAsync(
            string challengeHash,
            string otpHash,
            CancellationToken ct);

        Task<bool> ConsumePasswordResetAsync(
            string resetTokenHash,
            string newPasswordHash,
            CancellationToken ct);

        Task SavePasswordResetTokenAsync(
            long employeeId,
            string resetTokenHash,
            DateTime expiresAtUtc,
            CancellationToken ct);

        Task UpdatePasswordAsync(
            long employeeId,
            string passwordHash,
            CancellationToken ct);

        Task<IReadOnlyList<EmployeeLoginHistoryRequest>>
            GetLoginHistoryAsync(
                long employeeId,
                CancellationToken ct);
    }
}