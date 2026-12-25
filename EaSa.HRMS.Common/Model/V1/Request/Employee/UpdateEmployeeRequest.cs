using System.ComponentModel.DataAnnotations;

namespace EaSa.HRMS.Common.Model.V1.Request.Employee;

public sealed class UpdateEmployeeRequest
{
    [Required, StringLength(100)]
    public string FirstName { get; init; } = string.Empty;

    [Required, StringLength(100)]
    public string LastName { get; init; } = string.Empty;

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
}
