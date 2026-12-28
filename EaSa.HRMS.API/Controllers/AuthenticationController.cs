using System.ComponentModel.DataAnnotations;
using System.Net;
using System.Net.Mail;
using System.Security.Claims;
using System.Security.Cryptography;
using System.Text;
using EaSa.HRMS.DataLayer.Interface;
using EaSa.HRMS.DataLayer.Model.Authentication;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Identity;
using Microsoft.AspNetCore.Mvc;

namespace EaSa.HRMS.API.Controllers;

[ApiController]
[Route("api/v1/auth")]
public sealed class AuthenticationController(
    IConfiguration configuration,
    IAuthenticationRepository authenticationRepository) : ControllerBase
{
    private readonly PasswordHasher<object> _passwordHasher = new();

    [HttpPost("login")]
    [AllowAnonymous]
    public async Task<IActionResult> Login(AuthLoginRequest request, CancellationToken cancellationToken)
    {
        var user = await authenticationRepository.GetUserForLoginAsync(request.UserName, cancellationToken);
        if (user is null)
        {
            return Unauthorized(new ProblemDetails { Title = "Invalid username or password." });
        }

        var verification = _passwordHasher.VerifyHashedPassword(new object(), user.PasswordHash, request.Password);
        if (verification == PasswordVerificationResult.Failed)
        {
            return Unauthorized(new ProblemDetails { Title = "Invalid username or password." });
        }

        if (verification == PasswordVerificationResult.SuccessRehashNeeded)
        {
            var upgradedHash = _passwordHasher.HashPassword(new object(), request.Password);
            await authenticationRepository.UpdatePasswordHashAsync(user.UserId, upgradedHash, cancellationToken);
        }

        var tokens = CreateTokenPair();
        var sessionId = Guid.NewGuid();
        await authenticationRepository.CreateSessionAsync(
            user.UserId,
            sessionId,
            HashToken(tokens.AccessToken),
            HashToken(tokens.RefreshToken),
            tokens.AccessExpiresAt,
            tokens.RefreshExpiresAt,
            HttpContext.Connection.RemoteIpAddress?.ToString(),
            cancellationToken);

        return Ok(new AuthLoginResponse(user.UserId, user.Name, "Bearer", tokens.AccessToken, tokens.RefreshToken, tokens.AccessExpiresAt));
    }

    [HttpPost("refresh-token")]
    [AllowAnonymous]
    public async Task<IActionResult> RefreshToken(AuthRefreshTokenRequest request, CancellationToken cancellationToken)
    {
        var tokens = CreateTokenPair();
        var principal = await authenticationRepository.RotateRefreshTokenAsync(
            HashToken(request.RefreshToken),
            HashToken(tokens.AccessToken),
            HashToken(tokens.RefreshToken),
            tokens.AccessExpiresAt,
            tokens.RefreshExpiresAt,
            cancellationToken);
        if (principal is null)
        {
            return Unauthorized(new ProblemDetails { Title = "Refresh token is invalid, expired, or revoked." });
        }

        return Ok(new AuthTokenResponse("Bearer", tokens.AccessToken, tokens.RefreshToken, tokens.AccessExpiresAt, principal.UserId, principal.SessionId));
    }

    [HttpPost("logout")]
    [Authorize]
    public async Task<IActionResult> Logout(CancellationToken cancellationToken)
    {
        if (!long.TryParse(User.FindFirstValue(ClaimTypes.NameIdentifier), out var userId)
            || !Guid.TryParse(User.FindFirstValue("sid"), out var sessionId))
        {
            return Unauthorized();
        }

        await authenticationRepository.RevokeSessionAsync(sessionId, userId, cancellationToken);
        return NoContent();
    }

    [HttpPost("forgot-password")]
    [AllowAnonymous]
    public async Task<IActionResult> ForgotPassword(AuthForgotPasswordRequest request, CancellationToken cancellationToken)
    {
        var smtpHost = configuration["Smtp:Host"];
        var fromAddress = configuration["Smtp:From"];
        var resetPage = configuration["Authentication:PasswordResetUrl"];
        if (string.IsNullOrWhiteSpace(smtpHost) || string.IsNullOrWhiteSpace(fromAddress) || string.IsNullOrWhiteSpace(resetPage))
        {
            return Problem(
                statusCode: StatusCodes.Status503ServiceUnavailable,
                title: "Password reset email is not configured.",
                detail: "Configure Smtp:Host, Smtp:From, and Authentication:PasswordResetUrl to enable password reset.");
        }

        var account = await authenticationRepository.GetPasswordResetAccountAsync(request.UserName, cancellationToken);
        if (account is null)
        {
            return Accepted(new { message = "If the account is active and has a registered email, reset instructions will be sent." });
        }

        var resetToken = CreateToken();
        var resetTokenHash = HashToken(resetToken);
        await authenticationRepository.SavePasswordResetTokenAsync(account.UserId, resetTokenHash, cancellationToken);

        try
        {
            await SendResetEmailAsync(configuration, smtpHost, fromAddress, account.Email, resetPage, resetToken, cancellationToken);
        }
        catch (SmtpException)
        {
            await authenticationRepository.RevokePasswordResetTokenAsync(resetTokenHash, cancellationToken);
            return Problem(
                statusCode: StatusCodes.Status503ServiceUnavailable,
                title: "Password reset email could not be sent.",
                detail: "The configured email service did not accept the reset message.");
        }

        return Accepted(new { message = "If the account is active and has a registered email, reset instructions will be sent." });
    }

    [HttpPost("reset-password")]
    [AllowAnonymous]
    public async Task<IActionResult> ResetPassword(AuthResetPasswordRequest request, CancellationToken cancellationToken)
    {
        var passwordHash = _passwordHasher.HashPassword(new object(), request.NewPassword);
        var reset = await authenticationRepository.ResetPasswordAsync(HashToken(request.ResetToken), passwordHash, cancellationToken);
        return reset
            ? NoContent()
            : BadRequest(new ProblemDetails { Title = "Reset token is invalid, expired, or already used." });
    }

    [HttpGet("me")]
    [Authorize]
    public IActionResult GetCurrentUser() => Ok(new
    {
        userId = User.FindFirstValue(ClaimTypes.NameIdentifier),
        companyId = User.FindFirstValue("company_id"),
        name = User.Identity?.Name,
        email = User.FindFirstValue(ClaimTypes.Email),
        roles = User.FindAll(ClaimTypes.Role).Select(claim => claim.Value),
        permissions = User.FindAll("permission").Select(claim => claim.Value)
    });

    private static async Task SendResetEmailAsync(
        IConfiguration configuration,
        string smtpHost,
        string fromAddress,
        string toAddress,
        string resetPage,
        string resetToken,
        CancellationToken cancellationToken)
    {
        var uriBuilder = new UriBuilder(resetPage);
        var separator = string.IsNullOrEmpty(uriBuilder.Query) ? "?" : "&";
        uriBuilder.Query = $"{uriBuilder.Query.TrimStart('?')}{separator.TrimStart('?')}token={Uri.EscapeDataString(resetToken)}";
        using var message = new MailMessage(fromAddress, toAddress)
        {
            Subject = "Reset your HRMS password",
            Body = $"Use this link to reset your password. The link expires in 30 minutes: {uriBuilder.Uri}",
            IsBodyHtml = false
        };
        var port = int.TryParse(configuration["Smtp:Port"], out var configuredPort) ? configuredPort : 25;
        using var client = new SmtpClient(smtpHost, port)
        {
            EnableSsl = bool.TryParse(configuration["Smtp:EnableSsl"], out var enableSsl) && enableSsl
        };
        var userName = configuration["Smtp:UserName"];
        var password = configuration["Smtp:Password"];
        if (!string.IsNullOrWhiteSpace(userName))
        {
            client.Credentials = new NetworkCredential(userName, password);
        }
        await client.SendMailAsync(message, cancellationToken);
    }

    private static TokenPair CreateTokenPair()
    {
        var now = DateTime.UtcNow;
        return new TokenPair(CreateToken(), CreateToken(), now.AddMinutes(15), now.AddDays(7));
    }

    private static string CreateToken() => Convert.ToBase64String(RandomNumberGenerator.GetBytes(48))
        .TrimEnd('=')
        .Replace('+', '-')
        .Replace('/', '_');

    private static string HashToken(string token) => Convert.ToHexString(SHA256.HashData(Encoding.UTF8.GetBytes(token)));

    private sealed record TokenPair(string AccessToken, string RefreshToken, DateTime AccessExpiresAt, DateTime RefreshExpiresAt);
}

public sealed record AuthLoginRequest(
    [Required, StringLength(256)] string UserName,
    [Required, StringLength(256)] string Password);

public sealed record AuthRefreshTokenRequest([Required, StringLength(200)] string RefreshToken);
public sealed record AuthForgotPasswordRequest([Required, StringLength(256)] string UserName);
public sealed record AuthResetPasswordRequest(
    [Required, StringLength(200)] string ResetToken,
    [Required, MinLength(12), StringLength(256)] string NewPassword);

public sealed record AuthLoginResponse(
    long UserId,
    string Name,
    string TokenType,
    string AccessToken,
    string RefreshToken,
    DateTime AccessTokenExpiresAt);

public sealed record AuthTokenResponse(
    string TokenType,
    string AccessToken,
    string RefreshToken,
    DateTime AccessTokenExpiresAt,
    long UserId,
    Guid SessionId);
