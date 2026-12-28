namespace EaSa.HRMS.API.Services;

public interface IEmployeeSecurityService
{
    string GenerateToken();

    string GenerateOtp();

    string HashToken(string value);

    string HashOtp(string challengeToken, string otp);

    string HashPassword(string password);

    bool VerifyPassword(
        string password,
        string passwordHash);
}
