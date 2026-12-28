namespace EaSa.HRMS.Common.Model.V1.Response.EmployeeAuth;

public class EmployeeAuthResponse
{
    public bool Success { get; set; }

    public string Message { get; set; } = string.Empty;

    public object? Data { get; set; }

    public EmployeeAuthResponse(
        bool success,
        string message,
        object? data = null)
    {
        Success = success;
        Message = message;
        Data = data;
    }
}
