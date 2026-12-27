using EaSa.HRMS.DataLayer.Model.Authentication;

namespace EaSa.HRMS.DataLayer.Interface;

public interface IAuthenticationRepository
{
    Task<AuthUser?> GetUserForLoginAsync(string email, CancellationToken cancellationToken);
    Task UpdatePasswordHashAsync(long userId, string passwordHash, CancellationToken cancellationToken);
    Task CreateSessionAsync(long userId, Guid sessionId, string accessTokenHash, string refreshTokenHash, DateTime accessExpiresAt, DateTime refreshExpiresAt, string? ipAddress, CancellationToken cancellationToken);
    Task<AuthenticatedSessionUser?> RotateRefreshTokenAsync(string currentRefreshTokenHash, string newAccessTokenHash, string newRefreshTokenHash, DateTime accessExpiresAt, DateTime refreshExpiresAt, CancellationToken cancellationToken);
    Task RevokeSessionAsync(Guid sessionId, long userId, CancellationToken cancellationToken);
    Task<PasswordResetAccount?> GetPasswordResetAccountAsync(string email, CancellationToken cancellationToken);
    Task SavePasswordResetTokenAsync(long userId, string tokenHash, CancellationToken cancellationToken);
    Task RevokePasswordResetTokenAsync(string tokenHash, CancellationToken cancellationToken);
    Task<bool> ResetPasswordAsync(string tokenHash, string passwordHash, CancellationToken cancellationToken);
    Task<AuthenticatedSessionUser?> AuthenticateAccessTokenAsync(string accessTokenHash, CancellationToken cancellationToken);
}
