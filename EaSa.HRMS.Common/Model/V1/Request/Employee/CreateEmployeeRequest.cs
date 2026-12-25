using System.ComponentModel.DataAnnotations;

namespace EaSa.HRMS.Common.Model.V1.Request.Employee;

public sealed class CreateEmployeeRequest
{
    [Required, StringLength(30)]
    public string EmployeeNumber { get; init; } = string.Empty;

    [Required, StringLength(100)]
    public string FirstName { get; init; } = string.Empty;

    [Required, StringLength(100)]
    public string LastName { get; init; } = string.Empty;

    [Required]
    public DateOnly? HireDate { get; init; }

    [Range(1, int.MaxValue)]
    public int EmployeeStatusId { get; init; }

    [Range(1, int.MaxValue)]
    public int EmploymentTypeId { get; init; }

    [Range(1, int.MaxValue)]
    public int CompanyId { get; init; }

    [StringLength(100)]
    public string? MiddleName { get; init; }

    [StringLength(100)]
    public string? PreferredName { get; init; }

    public DateOnly? DateOfBirth { get; init; }

    public int? GenderId { get; init; }

    public int? MaritalStatusId { get; init; }

    public int? BloodGroupId { get; init; }

    public int? NationalityCountryId { get; init; }

    [EmailAddress, StringLength(254)]
    public string? PersonalEmail { get; init; }

    [EmailAddress, StringLength(254)]
    public string? CompanyEmail { get; init; }

    [Phone, StringLength(30)]
    public string? MobilePhone { get; init; }

    public int? DepartmentId { get; init; }

    public int? DesignationId { get; init; }

    public int? JobGradeId { get; init; }

    public int? BranchId { get; init; }

    public int? WorkLocationId { get; init; }

    public int? WorkModeId { get; init; }

    public int? BusinessUnitId { get; init; }

    public int? ManagerEmployeeId { get; init; }

    public int? CostCenterId { get; init; }
}
