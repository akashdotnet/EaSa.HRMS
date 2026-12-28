using System.Security.Cryptography;
using System.Text;

namespace EaSa.HRMS.API.Services;

public sealed class EmployeeSecurityService
    : IEmployeeSecurityService
{
    private const int Iterations = 600_000;
    private const int SaltSize = 16;
    private const int HashSize = 32;

    private readonly byte[] _otpKey;

    public EmployeeSecurityService(
        IConfiguration configuration)
    {
        var secret = configuration["EmployeeSecurity:OtpHmacKey"];

        if (string.IsNullOrWhiteSpace(secret))
            throw new InvalidOperationException(
                "Employee OTP HMAC key is not configured.");

        _otpKey = Convert.FromBase64String(secret);

        if (_otpKey.Length < 32)
            throw new InvalidOperationException(
                "OTP HMAC key must contain at least 32 bytes.");
    }

    public string GenerateToken()
    {
        return Convert.ToHexString(
            RandomNumberGenerator.GetBytes(32));
    }

    public string GenerateOtp()
    {
        var number = RandomNumberGenerator.GetInt32(
            0, 1_000_000);

        return number.ToString("D6");
    }

    public string HashToken(string value)
    {
        return Convert.ToHexString(
            SHA256.HashData(
                Encoding.UTF8.GetBytes(value)));
    }

    public string HashOtp(
        string challengeToken,
        string otp)
    {
        var data = Encoding.UTF8.GetBytes(
            $"{challengeToken}:{otp}");

        return Convert.ToHexString(
            HMACSHA256.HashData(_otpKey, data));
    }

    public string HashPassword(string password)
    {
        var salt = RandomNumberGenerator.GetBytes(SaltSize);

        var hash = Rfc2898DeriveBytes.Pbkdf2(
            password,
            salt,
            Iterations,
            HashAlgorithmName.SHA256,
            HashSize);

        return $"PBKDF2-SHA256:{Iterations}:" +
               $"{Convert.ToBase64String(salt)}:" +
               $"{Convert.ToBase64String(hash)}";
    }

    public bool VerifyPassword(
    string password,
    string passwordHash)
    {
        if (string.IsNullOrWhiteSpace(password) ||
            string.IsNullOrWhiteSpace(passwordHash))
        {
            return false;
        }

        try
        {
            var parts = passwordHash.Split(':');

            if (parts.Length != 4)
                return false;

            if (parts[0] != "PBKDF2-SHA256")
                return false;

            if (!int.TryParse(parts[1], out int iterations))
                return false;

            if (iterations < 100_000 || iterations > 2_000_000)
                return false;

            byte[] salt = Convert.FromBase64String(parts[2]);

            byte[] storedHash = Convert.FromBase64String(parts[3]);

            if (salt.Length != 16 || storedHash.Length != 32)
                return false;

            byte[] computedHash = Rfc2898DeriveBytes.Pbkdf2(
                password,
                salt,
                iterations,
                HashAlgorithmName.SHA256,
                storedHash.Length);

            return CryptographicOperations.FixedTimeEquals(
                computedHash,
                storedHash);
        }
        catch (FormatException)
        {
            return false;
        }
        catch (ArgumentException)
        {
            return false;
        }
    }
}