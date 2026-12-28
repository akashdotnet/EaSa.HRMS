namespace EaSa.HRMS.API.Authentication
{
    public class OtpOptions
    {
        public int Length { get; set; } = 6;

        public int ExpiryMinutes { get; set; } = 5;

        public int MaxAttempts { get; set; } = 5;

        public int ResendCooldownSeconds { get; set; } = 60;

        public int MaxResendAttempts { get; set; } = 3;
    }
}
