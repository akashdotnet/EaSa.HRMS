using System.Data;
using EaSa.HRMS.Common.Model.V1.Request.EmployeeAuth;
using EaSa.HRMS.DataLayer.Interface;
using EaSa.HRMS.DataLayer.Model.EmployeeAuth;
using Microsoft.Data.SqlClient;

namespace EaSa.HRMS.DataLayer.Implementation
{
    public sealed class EmployeeAuthRepository : IEmployeeAuthRepository
    {
        private readonly string _connectionString;

        public EmployeeAuthRepository(string connectionString)
        {
            _connectionString =
                !string.IsNullOrWhiteSpace(connectionString)
                    ? connectionString
                    : throw new ArgumentException(
                        "HRMS connection string is required.",
                        nameof(connectionString));
        }

        private SqlConnection CreateConnection()
        {
            return new SqlConnection(_connectionString);
        }

        private static SqlCommand CreateProcedure(
            SqlConnection connection,
            string procedureName)
        {
            return new SqlCommand(procedureName, connection)
            {
                CommandType = CommandType.StoredProcedure,
                CommandTimeout = 30
            };
        }

        private static void Add(
            SqlCommand command,
            string name,
            SqlDbType type,
            object? value,
            int size = 0)
        {
            var parameter = size > 0
                ? new SqlParameter(name, type, size)
                : new SqlParameter(name, type);

            parameter.Value = value ?? DBNull.Value;
            command.Parameters.Add(parameter);
        }

        private static EmployeeAccount ReadEmployee(
            SqlDataReader reader)
        {
            return new EmployeeAccount(
                reader.GetInt32(reader.GetOrdinal("EmployeeId")),
                reader.GetString(reader.GetOrdinal("EmployeeCode")),
                reader.GetString(reader.GetOrdinal("FullName")),
                reader.GetString(reader.GetOrdinal("Email")),
                reader.GetString(reader.GetOrdinal("PasswordHash")),
                reader.GetBoolean(reader.GetOrdinal("IsActive")),
                reader.GetBoolean(reader.GetOrdinal("IsLocked"))
            );
        }

        // 1. FIND EMPLOYEE FOR LOGIN
        public async Task<EmployeeAccount?> FindForLoginAsync(
            string loginIdentifier,
            CancellationToken ct)
        {
            await using var connection = CreateConnection();

            await using var command = CreateProcedure(
                connection,
                "dbo.usp_EmployeeLogin");

            Add(command, "@LoginIdentifier",
                SqlDbType.NVarChar, loginIdentifier, 255);

            await connection.OpenAsync(ct);

            await using var reader =
                await command.ExecuteReaderAsync(ct);

            return await reader.ReadAsync(ct)
                ? ReadEmployee(reader)
                : null;
        }

        // 2. FIND EMPLOYEE BY EMAIL
        public async Task<EmployeeAccount?> FindByEmailAsync(
            string email,
            CancellationToken ct)
        {
            await using var connection = CreateConnection();

            await using var command = CreateProcedure(
                connection,
                "dbo.usp_GetEmployeeByEmail");

            Add(command, "@Email",
                SqlDbType.NVarChar, email, 255);

            await connection.OpenAsync(ct);

            await using var reader =
                await command.ExecuteReaderAsync(ct);

            return await reader.ReadAsync(ct)
                ? ReadEmployee(reader)
                : null;
        }

        // 3. FIND EMPLOYEE BY Id
        public async Task<EmployeeAccount?> FindByIdAsync(
            long EmployeeId,
            CancellationToken ct)
        {
            await using var connection = CreateConnection();

            await using var command = CreateProcedure(
                connection,
                "dbo.usp_GetEmployeeById");

            Add(command, "@EmployeeId",
                SqlDbType.BigInt, EmployeeId);

            await connection.OpenAsync(ct);

            await using var reader =
                await command.ExecuteReaderAsync(ct);

            return await reader.ReadAsync(ct)
                ? ReadEmployee(reader)
                : null;
        }

        // 4. RECORD FAILED LOGIN
        public async Task RecordFailedLoginAsync(
            long? EmployeeId,
            string loginIdentifier,
            CancellationToken ct)
        {
            await using var connection = CreateConnection();

            await using var command = CreateProcedure(
                connection,
                "dbo.usp_RecordFailedLogin");

            Add(command, "@EmployeeId",
                SqlDbType.BigInt, EmployeeId);

            Add(command, "@LoginIdentifier",
                SqlDbType.NVarChar, loginIdentifier, 255);

            await connection.OpenAsync(ct);
            await command.ExecuteNonQueryAsync(ct);
        }

        // 5. CREATE EMPLOYEE SESSION
        public async Task CreateSessionAsync(
            long EmployeeId,
            Guid sessionId,
            string accessTokenHash,
            string refreshTokenHash,
            DateTime accessExpiresAtUtc,
            DateTime refreshExpiresAtUtc,
            CancellationToken ct)
        {
            await using var connection = CreateConnection();

            await using var command = CreateProcedure(
                connection,
                "dbo.usp_CreateSession");

            Add(command, "@EmployeeId",
                SqlDbType.BigInt, EmployeeId);

            Add(command, "@SessionId",
                SqlDbType.UniqueIdentifier, sessionId);

            Add(command, "@AccessTokenHash",
                SqlDbType.VarBinary,
                Convert.FromHexString(accessTokenHash), 32);

            Add(command, "@RefreshTokenHash",
                SqlDbType.VarBinary,
                Convert.FromHexString(refreshTokenHash), 32);

            Add(command, "@AccessExpiresAtUtc",
                SqlDbType.DateTime2, accessExpiresAtUtc);

            Add(command, "@RefreshExpiresAtUtc",
                SqlDbType.DateTime2, refreshExpiresAtUtc);

            await connection.OpenAsync(ct);
            await command.ExecuteNonQueryAsync(ct);
        }

        // 6. ROTATE REFRESH TOKEN
        public async Task<EmployeeSession?> RotateRefreshTokenAsync(
            string oldRefreshTokenHash,
            string newAccessTokenHash,
            string newRefreshTokenHash,
            DateTime accessExpiresAtUtc,
            DateTime refreshExpiresAtUtc,
            CancellationToken ct)
        {
            await using var connection = CreateConnection();

            await using var command = CreateProcedure(
                connection,
                "dbo.usp_RotateRefreshToken");

            Add(command, "@OldRefreshTokenHash",
                SqlDbType.VarBinary,
                Convert.FromHexString(oldRefreshTokenHash), 32);

            Add(command, "@NewAccessTokenHash",
                SqlDbType.VarBinary,
                Convert.FromHexString(newAccessTokenHash), 32);

            Add(command, "@NewRefreshTokenHash",
                SqlDbType.VarBinary,
                Convert.FromHexString(newRefreshTokenHash), 32);

            Add(command, "@AccessExpiresAtUtc",
                SqlDbType.DateTime2, accessExpiresAtUtc);

            Add(command, "@RefreshExpiresAtUtc",
                SqlDbType.DateTime2, refreshExpiresAtUtc);

            await connection.OpenAsync(ct);

            await using var reader =
                await command.ExecuteReaderAsync(ct);

            if (!await reader.ReadAsync(ct))
                return null;

            return new EmployeeSession(
                reader.GetInt64(reader.GetOrdinal("EmployeeId")),
                reader.GetGuid(reader.GetOrdinal("SessionID"))
            );
        }

        // 7. REVOKE CURRENT SESSION
        public async Task RevokeSessionAsync(
            long EmployeeId,
            Guid sessionId,
            CancellationToken ct)
        {
            await using var connection = CreateConnection();

            await using var command = CreateProcedure(
                connection,
                "dbo.usp_RevokeSession");

            Add(command, "@EmployeeId",
                SqlDbType.BigInt, EmployeeId);

            Add(command, "@SessionID",
                SqlDbType.UniqueIdentifier, sessionId);

            await connection.OpenAsync(ct);
            await command.ExecuteNonQueryAsync(ct);
        }

        // 8. REVOKE ALL SESSIONS
        public async Task RevokeAllSessionsAsync(
            long EmployeeId,
            CancellationToken ct)
        {
            await using var connection = CreateConnection();

            await using var command = CreateProcedure(
                connection,
                "dbo.usp_RevokeAllSessions");

            Add(command, "@EmployeeId",
                SqlDbType.BigInt, EmployeeId);

            await connection.OpenAsync(ct);
            await command.ExecuteNonQueryAsync(ct);
        }

        // 9. SAVE OTP
        public async Task SaveOtpAsync(
            long EmployeeId,
            string purpose,
            string challengeHash,
            string otpHash,
            DateTime expiresAtUtc,
            CancellationToken ct)
        {
            await using var connection = CreateConnection();

            await using var command = CreateProcedure(
                connection,
                "dbo.usp_SaveOtp");

            Add(command, "@EmployeeId",
                SqlDbType.BigInt, EmployeeId);

            Add(command, "@Purpose",
                SqlDbType.NVarChar, purpose, 30);

            Add(command, "@ChallengeHash",
                SqlDbType.VarBinary,
                Convert.FromHexString(challengeHash), 32);

            Add(command, "@OtpHash",
                SqlDbType.VarBinary,
                Convert.FromHexString(otpHash), 32);

            Add(command, "@ExpiresAtUtc",
                SqlDbType.DateTime2, expiresAtUtc);

            await connection.OpenAsync(ct);
            await command.ExecuteNonQueryAsync(ct);
        }

        // 10. CHECK OTP RESEND ELIGIBILITY
        public async Task<bool> CanResendOtpAsync(
            long EmployeeId,
            string purpose,
            CancellationToken ct)
        {
            await using var connection = CreateConnection();

            await using var command = CreateProcedure(
                connection,
                "dbo.usp_CanResendOtp");

            Add(command, "@EmployeeId",
                SqlDbType.BigInt, EmployeeId);

            Add(command, "@Purpose",
                SqlDbType.NVarChar, purpose, 30);

            await connection.OpenAsync(ct);

            var result = await command.ExecuteScalarAsync(ct);

            return result != null &&
                   result != DBNull.Value &&
                   Convert.ToBoolean(result);
        }

        // 11. VERIFY AND CONSUME OTP
        public async Task<bool> ConsumeOtpAsync(
            string challengeHash,
            string otpHash,
            CancellationToken ct)
        {
            await using var connection = CreateConnection();

            await using var command = CreateProcedure(
                connection,
                "dbo.usp_ConsumeOtp");

            Add(command, "@ChallengeHash",
                SqlDbType.VarBinary,
                Convert.FromHexString(challengeHash), 32);

            Add(command, "@OtpHash",
                SqlDbType.VarBinary,
                Convert.FromHexString(otpHash), 32);

            await connection.OpenAsync(ct);

            var result = await command.ExecuteScalarAsync(ct);

            return result != null &&
                   result != DBNull.Value &&
                   Convert.ToBoolean(result);
        }

        // 12. SAVE PASSWORD RESET TOKEN
        public async Task SavePasswordResetTokenAsync(
            long EmployeeId,
            string resetTokenHash,
            DateTime expiresAtUtc,
            CancellationToken ct)
        {
            await using var connection = CreateConnection();

            await using var command = CreateProcedure(
                connection,
                "dbo.usp_SavePasswordResetToken");

            Add(command, "@EmployeeId",
                SqlDbType.BigInt, EmployeeId);

            Add(command, "@ResetTokenHash",
                SqlDbType.VarBinary,
                Convert.FromHexString(resetTokenHash), 32);

            Add(command, "@ExpiresAtUtc",
                SqlDbType.DateTime2, expiresAtUtc);

            await connection.OpenAsync(ct);
            await command.ExecuteNonQueryAsync(ct);
        }

        // 13. RESET PASSWORD
        public async Task<bool> ConsumePasswordResetAsync(
            string resetTokenHash,
            string newPasswordHash,
            CancellationToken ct)
        {
            await using var connection = CreateConnection();

            await using var command = CreateProcedure(
                connection,
                "dbo.usp_ConsumePasswordReset");

            Add(command, "@ResetTokenHash",
                SqlDbType.VarBinary,
                Convert.FromHexString(resetTokenHash), 32);

            Add(command, "@NewPasswordHash",
                SqlDbType.NVarChar, newPasswordHash, 500);

            await connection.OpenAsync(ct);

            var result = await command.ExecuteScalarAsync(ct);

            return result != null &&
                   result != DBNull.Value &&
                   Convert.ToBoolean(result);
        }

        // 14. UPDATE EMPLOYEE PASSWORD
        public async Task UpdatePasswordAsync(
            long EmployeeId,
            string passwordHash,
            CancellationToken ct)
        {
            await using var connection = CreateConnection();

            await using var command = CreateProcedure(
                connection,
                "dbo.usp_UpdatePassword");

            Add(command, "@EmployeeId",
                SqlDbType.BigInt, EmployeeId);

            Add(command, "@PasswordHash",
                SqlDbType.NVarChar, passwordHash, 500);

            await connection.OpenAsync(ct);
            await command.ExecuteNonQueryAsync(ct);
        }

        // 15. EMPLOYEE LOGIN HISTORY
        public async Task<IReadOnlyList<EmployeeLoginHistoryRequest>>
            GetLoginHistoryAsync(
                long EmployeeId,
                CancellationToken ct)
        {
            var records = new List<EmployeeLoginHistoryRecord>();

            await using var connection = CreateConnection();

            await using var command = CreateProcedure(
                connection,
                "dbo.usp_GetLoginHistory");

            Add(command, "@EmployeeId",
                SqlDbType.BigInt, EmployeeId);

            await connection.OpenAsync(ct);

            await using var reader =
                await command.ExecuteReaderAsync(ct);

            while (await reader.ReadAsync(ct))
            {
                records.Add(new EmployeeLoginHistoryRecord(
                    reader.GetDateTime(
                        reader.GetOrdinal("LoginAtUtc")),

                    reader.GetString(
                        reader.GetOrdinal("Status")),

                    reader.IsDBNull(
                        reader.GetOrdinal("IpAddress"))
                        ? null
                        : reader.GetString(
                            reader.GetOrdinal("IpAddress"))
                ));
            }

            return (IReadOnlyList<EmployeeLoginHistoryRequest>)records;
        }
    }
}