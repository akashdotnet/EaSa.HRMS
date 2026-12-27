using System.Data;
using EaSa.HRMS.DataLayer.Interface;
using EaSa.HRMS.DataLayer.Model.Authentication;
using Microsoft.Data.SqlClient;

namespace EaSa.HRMS.DataLayer.Implementation;

public sealed class AuthenticationRepository(string connectionString) : IAuthenticationRepository
{
    private readonly string _connectionString = string.IsNullOrWhiteSpace(connectionString)
        ? throw new ArgumentException("A SQL Server connection string is required.", nameof(connectionString))
        : connectionString;

    public async Task<AuthUser?> GetUserForLoginAsync(string email, CancellationToken cancellationToken)
    {
        await using var connection = new SqlConnection(_connectionString);
        await using var command = new SqlCommand(
            "SELECT UserId, CompanyId, Name, Email, PasswordHash FROM recruitment.Users WHERE Email = @Email AND IsActive = 1",
            connection);
        Add(command, "@Email", SqlDbType.NVarChar, email, 256);
        await connection.OpenAsync(cancellationToken);
        await using var reader = await command.ExecuteReaderAsync(cancellationToken);
        return await reader.ReadAsync(cancellationToken)
            ? new AuthUser(reader.GetInt64(0), reader.GetInt64(1), reader.GetString(2), reader.GetString(3), reader.GetString(4))
            : null;
    }

    public async Task UpdatePasswordHashAsync(long userId, string passwordHash, CancellationToken cancellationToken)
    {
        await using var connection = new SqlConnection(_connectionString);
        await using var command = new SqlCommand(
            "UPDATE recruitment.Users SET PasswordHash = @PasswordHash, UpdatedAtUtc = SYSUTCDATETIME() WHERE UserId = @UserId AND IsActive = 1",
            connection);
        Add(command, "@PasswordHash", SqlDbType.NVarChar, passwordHash, 512);
        Add(command, "@UserId", SqlDbType.BigInt, userId);
        await connection.OpenAsync(cancellationToken);
        if (await command.ExecuteNonQueryAsync(cancellationToken) != 1)
        {
            throw new InvalidOperationException("The user password could not be updated.");
        }
    }

    public async Task CreateSessionAsync(
        long userId,
        Guid sessionId,
        string accessTokenHash,
        string refreshTokenHash,
        DateTime accessExpiresAt,
        DateTime refreshExpiresAt,
        string? ipAddress,
        CancellationToken cancellationToken)
    {
        await using var connection = new SqlConnection(_connectionString);
        await connection.OpenAsync(cancellationToken);
        await using var transaction = (SqlTransaction)await connection.BeginTransactionAsync(cancellationToken);
        await using (var session = new SqlCommand(
            "INSERT INTO recruitment.AuthSessions (SessionId, UserId, AccessTokenHash, AccessExpiresAtUtc) SELECT @SessionId, UserId, @AccessTokenHash, @AccessExpiresAtUtc FROM recruitment.Users WHERE UserId = @UserId AND IsActive = 1",
            connection, transaction))
        {
            Add(session, "@SessionId", SqlDbType.UniqueIdentifier, sessionId);
            Add(session, "@UserId", SqlDbType.BigInt, userId);
            Add(session, "@AccessTokenHash", SqlDbType.VarBinary, Convert.FromHexString(accessTokenHash), 32);
            Add(session, "@AccessExpiresAtUtc", SqlDbType.DateTime2, accessExpiresAt);
            if (await session.ExecuteNonQueryAsync(cancellationToken) != 1)
            {
                throw new InvalidOperationException("The user is no longer active.");
            }
        }

        await using (var refresh = new SqlCommand(
            "INSERT INTO recruitment.RefreshTokens (UserId, SessionId, TokenHash, ExpiresAtUtc) VALUES (@UserId, @SessionId, @TokenHash, @ExpiresAtUtc)",
            connection, transaction))
        {
            Add(refresh, "@UserId", SqlDbType.BigInt, userId);
            Add(refresh, "@SessionId", SqlDbType.UniqueIdentifier, sessionId);
            Add(refresh, "@TokenHash", SqlDbType.NVarChar, refreshTokenHash, 512);
            Add(refresh, "@ExpiresAtUtc", SqlDbType.DateTime2, refreshExpiresAt);
            await refresh.ExecuteNonQueryAsync(cancellationToken);
        }

        await using (var audit = new SqlCommand(
            "INSERT INTO recruitment.LoginAuditLogs (UserId, IPAddress, Result) VALUES (@UserId, @IPAddress, N'Success')",
            connection, transaction))
        {
            Add(audit, "@UserId", SqlDbType.BigInt, userId);
            Add(audit, "@IPAddress", SqlDbType.VarChar, ipAddress, 45);
            await audit.ExecuteNonQueryAsync(cancellationToken);
        }

        await transaction.CommitAsync(cancellationToken);
    }

    public async Task<AuthenticatedSessionUser?> RotateRefreshTokenAsync(
        string currentRefreshTokenHash,
        string newAccessTokenHash,
        string newRefreshTokenHash,
        DateTime accessExpiresAt,
        DateTime refreshExpiresAt,
        CancellationToken cancellationToken)
    {
        await using var connection = new SqlConnection(_connectionString);
        await connection.OpenAsync(cancellationToken);
        await using var transaction = (SqlTransaction)await connection.BeginTransactionAsync(cancellationToken);
        long userId;
        Guid sessionId;
        await using (var rotate = new SqlCommand(
            "UPDATE rt SET RevokedAtUtc = SYSUTCDATETIME() OUTPUT INSERTED.UserId, INSERTED.SessionId FROM recruitment.RefreshTokens rt JOIN recruitment.Users u ON u.UserId = rt.UserId JOIN recruitment.AuthSessions s ON s.SessionId = rt.SessionId WHERE rt.TokenHash = @CurrentTokenHash AND rt.ExpiresAtUtc > SYSUTCDATETIME() AND rt.RevokedAtUtc IS NULL AND s.RevokedAtUtc IS NULL AND u.IsActive = 1",
            connection, transaction))
        {
            Add(rotate, "@CurrentTokenHash", SqlDbType.NVarChar, currentRefreshTokenHash, 512);
            await using var reader = await rotate.ExecuteReaderAsync(cancellationToken);
            if (!await reader.ReadAsync(cancellationToken))
            {
                await transaction.RollbackAsync(cancellationToken);
                return null;
            }
            userId = reader.GetInt64(0);
            sessionId = reader.GetGuid(1);
        }

        await using (var updateAccess = new SqlCommand(
            "UPDATE recruitment.AuthSessions SET AccessTokenHash = @AccessTokenHash, AccessExpiresAtUtc = @AccessExpiresAtUtc WHERE SessionId = @SessionId AND RevokedAtUtc IS NULL",
            connection, transaction))
        {
            Add(updateAccess, "@AccessTokenHash", SqlDbType.VarBinary, Convert.FromHexString(newAccessTokenHash), 32);
            Add(updateAccess, "@AccessExpiresAtUtc", SqlDbType.DateTime2, accessExpiresAt);
            Add(updateAccess, "@SessionId", SqlDbType.UniqueIdentifier, sessionId);
            if (await updateAccess.ExecuteNonQueryAsync(cancellationToken) != 1)
            {
                await transaction.RollbackAsync(cancellationToken);
                return null;
            }
        }

        await using (var saveRefresh = new SqlCommand(
            "INSERT INTO recruitment.RefreshTokens (UserId, SessionId, TokenHash, ExpiresAtUtc) VALUES (@UserId, @SessionId, @TokenHash, @ExpiresAtUtc)",
            connection, transaction))
        {
            Add(saveRefresh, "@UserId", SqlDbType.BigInt, userId);
            Add(saveRefresh, "@SessionId", SqlDbType.UniqueIdentifier, sessionId);
            Add(saveRefresh, "@TokenHash", SqlDbType.NVarChar, newRefreshTokenHash, 512);
            Add(saveRefresh, "@ExpiresAtUtc", SqlDbType.DateTime2, refreshExpiresAt);
            await saveRefresh.ExecuteNonQueryAsync(cancellationToken);
        }

        var principal = await ReadPrincipalAsync(connection, transaction, userId, sessionId, cancellationToken);
        await transaction.CommitAsync(cancellationToken);
        return principal;
    }

    public async Task RevokeSessionAsync(Guid sessionId, long userId, CancellationToken cancellationToken)
    {
        await using var connection = new SqlConnection(_connectionString);
        await connection.OpenAsync(cancellationToken);
        await using var transaction = (SqlTransaction)await connection.BeginTransactionAsync(cancellationToken);
        await using (var session = new SqlCommand(
            "UPDATE recruitment.AuthSessions SET RevokedAtUtc = SYSUTCDATETIME() WHERE SessionId = @SessionId AND UserId = @UserId AND RevokedAtUtc IS NULL",
            connection, transaction))
        {
            Add(session, "@SessionId", SqlDbType.UniqueIdentifier, sessionId);
            Add(session, "@UserId", SqlDbType.BigInt, userId);
            await session.ExecuteNonQueryAsync(cancellationToken);
        }
        await using (var refresh = new SqlCommand(
            "UPDATE recruitment.RefreshTokens SET RevokedAtUtc = SYSUTCDATETIME() WHERE SessionId = @SessionId AND RevokedAtUtc IS NULL",
            connection, transaction))
        {
            Add(refresh, "@SessionId", SqlDbType.UniqueIdentifier, sessionId);
            await refresh.ExecuteNonQueryAsync(cancellationToken);
        }
        await transaction.CommitAsync(cancellationToken);
    }

    public async Task<PasswordResetAccount?> GetPasswordResetAccountAsync(string email, CancellationToken cancellationToken)
    {
        await using var connection = new SqlConnection(_connectionString);
        await using var command = new SqlCommand(
            "SELECT UserId, Email FROM recruitment.Users WHERE Email = @Email AND IsActive = 1",
            connection);
        Add(command, "@Email", SqlDbType.NVarChar, email, 256);
        await connection.OpenAsync(cancellationToken);
        await using var reader = await command.ExecuteReaderAsync(cancellationToken);
        return await reader.ReadAsync(cancellationToken)
            ? new PasswordResetAccount(reader.GetInt64(0), reader.GetString(1))
            : null;
    }

    public async Task SavePasswordResetTokenAsync(long userId, string tokenHash, CancellationToken cancellationToken)
    {
        await using var connection = new SqlConnection(_connectionString);
        await connection.OpenAsync(cancellationToken);
        await using var transaction = (SqlTransaction)await connection.BeginTransactionAsync(cancellationToken);
        await using (var invalidate = new SqlCommand(
            "UPDATE recruitment.PasswordResetTokens SET UsedAtUtc = SYSUTCDATETIME() WHERE UserId = @UserId AND UsedAtUtc IS NULL",
            connection, transaction))
        {
            Add(invalidate, "@UserId", SqlDbType.BigInt, userId);
            await invalidate.ExecuteNonQueryAsync(cancellationToken);
        }
        await using (var insert = new SqlCommand(
            "INSERT INTO recruitment.PasswordResetTokens (UserId, TokenHash, ExpiresAtUtc) VALUES (@UserId, @TokenHash, DATEADD(MINUTE, 30, SYSUTCDATETIME()))",
            connection, transaction))
        {
            Add(insert, "@UserId", SqlDbType.BigInt, userId);
            Add(insert, "@TokenHash", SqlDbType.NVarChar, tokenHash, 512);
            await insert.ExecuteNonQueryAsync(cancellationToken);
        }
        await transaction.CommitAsync(cancellationToken);
    }

    public async Task RevokePasswordResetTokenAsync(string tokenHash, CancellationToken cancellationToken)
    {
        await using var connection = new SqlConnection(_connectionString);
        await using var command = new SqlCommand(
            "UPDATE recruitment.PasswordResetTokens SET UsedAtUtc = SYSUTCDATETIME() WHERE TokenHash = @TokenHash AND UsedAtUtc IS NULL",
            connection);
        Add(command, "@TokenHash", SqlDbType.NVarChar, tokenHash, 512);
        await connection.OpenAsync(cancellationToken);
        await command.ExecuteNonQueryAsync(cancellationToken);
    }

    public async Task<bool> ResetPasswordAsync(string tokenHash, string passwordHash, CancellationToken cancellationToken)
    {
        await using var connection = new SqlConnection(_connectionString);
        await connection.OpenAsync(cancellationToken);
        await using var transaction = (SqlTransaction)await connection.BeginTransactionAsync(cancellationToken);
        long userId;
        await using (var consume = new SqlCommand(
            "UPDATE recruitment.PasswordResetTokens SET UsedAtUtc = SYSUTCDATETIME() OUTPUT INSERTED.UserId WHERE TokenHash = @TokenHash AND UsedAtUtc IS NULL AND ExpiresAtUtc > SYSUTCDATETIME()",
            connection, transaction))
        {
            Add(consume, "@TokenHash", SqlDbType.NVarChar, tokenHash, 512);
            var result = await consume.ExecuteScalarAsync(cancellationToken);
            if (result is null)
            {
                await transaction.RollbackAsync(cancellationToken);
                return false;
            }
            userId = Convert.ToInt64(result);
        }

        await using (var update = new SqlCommand(
            "UPDATE recruitment.Users SET PasswordHash = @PasswordHash, UpdatedAtUtc = SYSUTCDATETIME() WHERE UserId = @UserId AND IsActive = 1",
            connection, transaction))
        {
            Add(update, "@PasswordHash", SqlDbType.NVarChar, passwordHash, 512);
            Add(update, "@UserId", SqlDbType.BigInt, userId);
            if (await update.ExecuteNonQueryAsync(cancellationToken) != 1)
            {
                await transaction.RollbackAsync(cancellationToken);
                return false;
            }
        }

        await using (var revoke = new SqlCommand(
            "UPDATE recruitment.AuthSessions SET RevokedAtUtc = SYSUTCDATETIME() WHERE UserId = @UserId AND RevokedAtUtc IS NULL; UPDATE recruitment.RefreshTokens SET RevokedAtUtc = SYSUTCDATETIME() WHERE UserId = @UserId AND RevokedAtUtc IS NULL",
            connection, transaction))
        {
            Add(revoke, "@UserId", SqlDbType.BigInt, userId);
            await revoke.ExecuteNonQueryAsync(cancellationToken);
        }
        await transaction.CommitAsync(cancellationToken);
        return true;
    }

    public async Task<AuthenticatedSessionUser?> AuthenticateAccessTokenAsync(string accessTokenHash, CancellationToken cancellationToken)
    {
        await using var connection = new SqlConnection(_connectionString);
        await connection.OpenAsync(cancellationToken);
        long userId;
        Guid sessionId;
        await using (var command = new SqlCommand(
            "SELECT u.UserId, s.SessionId FROM recruitment.AuthSessions s JOIN recruitment.Users u ON u.UserId = s.UserId WHERE s.AccessTokenHash = @AccessTokenHash AND s.AccessExpiresAtUtc > SYSUTCDATETIME() AND s.RevokedAtUtc IS NULL AND u.IsActive = 1",
            connection))
        {
            Add(command, "@AccessTokenHash", SqlDbType.VarBinary, Convert.FromHexString(accessTokenHash), 32);
            await using var reader = await command.ExecuteReaderAsync(cancellationToken);
            if (!await reader.ReadAsync(cancellationToken)) return null;
            userId = reader.GetInt64(0);
            sessionId = reader.GetGuid(1);
        }
        return await ReadPrincipalAsync(connection, null, userId, sessionId, cancellationToken);
    }

    private static async Task<AuthenticatedSessionUser> ReadPrincipalAsync(
        SqlConnection connection,
        SqlTransaction? transaction,
        long userId,
        Guid sessionId,
        CancellationToken cancellationToken)
    {
        await using var command = new SqlCommand(
            "SELECT u.CompanyId, u.Name, u.Email, r.RoleName, p.PermissionCode FROM recruitment.Users u LEFT JOIN recruitment.UserRoles ur ON ur.UserId = u.UserId LEFT JOIN recruitment.Roles r ON r.RoleId = ur.RoleId AND r.IsActive = 1 LEFT JOIN recruitment.RolePermissions rp ON rp.RoleId = r.RoleId LEFT JOIN recruitment.Permissions p ON p.PermissionId = rp.PermissionId WHERE u.UserId = @UserId AND u.IsActive = 1",
            connection, transaction);
        Add(command, "@UserId", SqlDbType.BigInt, userId);
        await using var reader = await command.ExecuteReaderAsync(cancellationToken);
        long companyId = 0;
        string name = string.Empty;
        string email = string.Empty;
        var roles = new HashSet<string>(StringComparer.OrdinalIgnoreCase);
        var permissions = new HashSet<string>(StringComparer.OrdinalIgnoreCase);
        while (await reader.ReadAsync(cancellationToken))
        {
            companyId = reader.GetInt64(0);
            name = reader.GetString(1);
            email = reader.GetString(2);
            if (!reader.IsDBNull(3)) roles.Add(reader.GetString(3));
            if (!reader.IsDBNull(4)) permissions.Add(reader.GetString(4));
        }
        return new AuthenticatedSessionUser(userId, companyId, name, email, sessionId, roles.ToArray(), permissions.ToArray());
    }

    private static void Add(SqlCommand command, string name, SqlDbType type, object value, int size = 0)
    {
        var parameter = size > 0 ? new SqlParameter(name, type, size) : new SqlParameter(name, type);
        parameter.Value = value;
        command.Parameters.Add(parameter);
    }
}
