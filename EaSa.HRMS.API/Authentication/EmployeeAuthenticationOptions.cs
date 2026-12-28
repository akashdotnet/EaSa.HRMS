namespace EaSa.HRMS.API.Authentication
{
    public class EmployeeAuthenticationOptions
    {
        public int AccessTokenExpiryMinutes { get; set; } = 15;

        public int RefreshTokenExpiryDays { get; set; } = 7;

        public int SessionExpiryMinutes { get; set; } = 60;

        public int MaxFailedLoginAttempts { get; set; } = 5;

        public int AccountLockoutMinutes { get; set; } = 15;

        public int PasswordMinLength { get; set; } = 12;

        public bool RequireUppercase { get; set; } = true;

        public bool RequireLowercase { get; set; } = true;

        public bool RequireDigit { get; set; } = true;

        public bool RequireSpecialCharacter { get; set; } = true;

        public int PasswordHistoryCount { get; set; } = 5;
    }
}
