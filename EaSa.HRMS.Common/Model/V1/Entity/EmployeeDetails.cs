namespace EaSa.HRMS.Common.Model.V1.Entity;

public sealed class EmployeeDetails
{
    public int EmployeeId { get; init; }
    public int CompanyId { get; init; }
    public string CompanyName { get; init; } = string.Empty;
    public string EmployeeNumber { get; init; } = string.Empty;
    public string FirstName { get; init; } = string.Empty;
    public string? MiddleName { get; init; }
    public string LastName { get; init; } = string.Empty;
    public string? PreferredName { get; init; }
    public string FullName { get; init; } = string.Empty;
    public DateOnly? DateOfBirth { get; init; }
    public int? GenderId { get; init; }
    public int? MaritalStatusId { get; init; }
    public int? BloodGroupId { get; init; }
    public int? NationalityCountryId { get; init; }
    public string? PersonalEmail { get; init; }
    public string? CompanyEmail { get; init; }
    public string? MobilePhone { get; init; }
    public DateOnly HireDate { get; init; }
    public DateOnly? TerminationDate { get; init; }
    public int EmployeeStatusId { get; init; }
    public int? DepartmentId { get; init; }
    public string? DepartmentName { get; init; }
    public int? DesignationId { get; init; }
    public string? DesignationName { get; init; }
    public int? BranchId { get; init; }
    public string? BranchName { get; init; }
    public int? WorkLocationId { get; init; }
    public string? WorkLocationName { get; init; }
    public int? EmploymentTypeId { get; init; }
    public string? EmploymentTypeName { get; init; }
    public int? ManagerEmployeeId { get; init; }
    public string? ManagerName { get; init; }
    public DateTime CreatedAt { get; init; }
    public DateTime? UpdatedAt { get; init; }
}
