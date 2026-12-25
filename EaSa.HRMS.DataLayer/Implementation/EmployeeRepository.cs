using System.Data;
using EaSa.HRMS.Common.Model.V1.Entity;
using EaSa.HRMS.Common.Model.V1.Request.Employee;
using EaSa.HRMS.DataLayer.Interface;
using Microsoft.Data.SqlClient;

namespace EaSa.HRMS.DataLayer.Implementation;

public sealed class EmployeeRepository(string connectionString) : IEmployeeRepository
{
    private readonly string _connectionString = string.IsNullOrWhiteSpace(connectionString)
        ? throw new ArgumentException("A SQL Server connection string is required.", nameof(connectionString))
        : connectionString;

    public async Task<IReadOnlyList<EmployeeDetails>> GetAllAsync(
        int? companyId,
        string? search,
        int pageNumber,
        int pageSize,
        CancellationToken cancellationToken)
    {
        await using var connection = new SqlConnection(_connectionString);
        await using var command = new SqlCommand("dbo.usp_Employee_List", connection)
        {
            CommandType = CommandType.StoredProcedure
        };
        command.Parameters.Add(new SqlParameter("@CompanyId", SqlDbType.Int) { Value = (object?)companyId ?? DBNull.Value });
        command.Parameters.Add(new SqlParameter("@Search", SqlDbType.NVarChar, 200) { Value = (object?)search ?? DBNull.Value });
        command.Parameters.Add(new SqlParameter("@Offset", SqlDbType.Int) { Value = checked((pageNumber - 1) * pageSize) });
        command.Parameters.Add(new SqlParameter("@PageSize", SqlDbType.Int) { Value = pageSize });

        await connection.OpenAsync(cancellationToken);
        await using var reader = await command.ExecuteReaderAsync(cancellationToken);
        var employees = new List<EmployeeDetails>();
        while (await reader.ReadAsync(cancellationToken))
        {
            employees.Add(MapEmployee(reader));
        }

        return employees;
    }

    public async Task<EmployeeDetails?> GetByIdAsync(int employeeId, CancellationToken cancellationToken)
    {
        await using var connection = new SqlConnection(_connectionString);
        await using var command = new SqlCommand("dbo.usp_Employee_GetById", connection)
        {
            CommandType = CommandType.StoredProcedure
        };
        command.Parameters.Add(new SqlParameter("@EmployeeId", SqlDbType.Int) { Value = employeeId });

        await connection.OpenAsync(cancellationToken);
        await using var reader = await command.ExecuteReaderAsync(cancellationToken);
        return await reader.ReadAsync(cancellationToken) ? MapEmployee(reader) : null;
    }

    public async Task<int> CreateAsync(CreateEmployeeRequest request, CancellationToken cancellationToken)
    {
        await using var connection = new SqlConnection(_connectionString);
        await using var command = new SqlCommand("dbo.usp_Employee_Create", connection)
        {
            CommandType = CommandType.StoredProcedure
        };

        Add(command, "@CompanyId", SqlDbType.Int, request.CompanyId);
        Add(command, "@EmployeeNumber", SqlDbType.NVarChar, request.EmployeeNumber, 30);
        Add(command, "@FirstName", SqlDbType.NVarChar, request.FirstName, 100);
        Add(command, "@LastName", SqlDbType.NVarChar, request.LastName, 100);
        Add(command, "@HireDate", SqlDbType.Date, request.HireDate!.Value.ToDateTime(TimeOnly.MinValue));
        Add(command, "@EmployeeStatusId", SqlDbType.Int, request.EmployeeStatusId);
        Add(command, "@EmploymentTypeId", SqlDbType.Int, request.EmploymentTypeId);
        Add(command, "@MiddleName", SqlDbType.NVarChar, request.MiddleName, 100);
        Add(command, "@PreferredName", SqlDbType.NVarChar, request.PreferredName, 100);
        Add(command, "@DateOfBirth", SqlDbType.Date, request.DateOfBirth?.ToDateTime(TimeOnly.MinValue));
        Add(command, "@GenderId", SqlDbType.Int, request.GenderId);
        Add(command, "@MaritalStatusId", SqlDbType.Int, request.MaritalStatusId);
        Add(command, "@BloodGroupId", SqlDbType.Int, request.BloodGroupId);
        Add(command, "@NationalityCountryId", SqlDbType.Int, request.NationalityCountryId);
        Add(command, "@PersonalEmail", SqlDbType.NVarChar, request.PersonalEmail, 254);
        Add(command, "@CompanyEmail", SqlDbType.NVarChar, request.CompanyEmail, 254);
        Add(command, "@MobilePhone", SqlDbType.NVarChar, request.MobilePhone, 30);
        Add(command, "@DepartmentId", SqlDbType.Int, request.DepartmentId);
        Add(command, "@DesignationId", SqlDbType.Int, request.DesignationId);
        Add(command, "@JobGradeId", SqlDbType.Int, request.JobGradeId);
        Add(command, "@BranchId", SqlDbType.Int, request.BranchId);
        Add(command, "@WorkLocationId", SqlDbType.Int, request.WorkLocationId);
        Add(command, "@WorkModeId", SqlDbType.Int, request.WorkModeId);
        Add(command, "@BusinessUnitId", SqlDbType.Int, request.BusinessUnitId);
        Add(command, "@ManagerEmployeeId", SqlDbType.Int, request.ManagerEmployeeId);
        Add(command, "@CostCenterId", SqlDbType.Int, request.CostCenterId);

        var output = new SqlParameter("@EmployeeId", SqlDbType.Int) { Direction = ParameterDirection.Output };
        command.Parameters.Add(output);

        await connection.OpenAsync(cancellationToken);
        await command.ExecuteNonQueryAsync(cancellationToken);
        return (int)output.Value;
    }

    public async Task<bool> UpdateAsync(int employeeId, UpdateEmployeeRequest request, CancellationToken cancellationToken)
    {
        await using var connection = new SqlConnection(_connectionString);
        await using var command = new SqlCommand("dbo.usp_Employee_Update", connection)
        {
            CommandType = CommandType.StoredProcedure
        };
        Add(command, "@EmployeeId", SqlDbType.Int, employeeId);
        Add(command, "@FirstName", SqlDbType.NVarChar, request.FirstName, 100);
        Add(command, "@MiddleName", SqlDbType.NVarChar, request.MiddleName, 100);
        Add(command, "@LastName", SqlDbType.NVarChar, request.LastName, 100);
        Add(command, "@PreferredName", SqlDbType.NVarChar, request.PreferredName, 100);
        Add(command, "@DateOfBirth", SqlDbType.Date, request.DateOfBirth?.ToDateTime(TimeOnly.MinValue));
        Add(command, "@GenderId", SqlDbType.Int, request.GenderId);
        Add(command, "@MaritalStatusId", SqlDbType.Int, request.MaritalStatusId);
        Add(command, "@BloodGroupId", SqlDbType.Int, request.BloodGroupId);
        Add(command, "@NationalityCountryId", SqlDbType.Int, request.NationalityCountryId);
        Add(command, "@PersonalEmail", SqlDbType.NVarChar, request.PersonalEmail, 254);
        Add(command, "@CompanyEmail", SqlDbType.NVarChar, request.CompanyEmail, 254);
        Add(command, "@MobilePhone", SqlDbType.NVarChar, request.MobilePhone, 30);
        var updated = new SqlParameter("@Updated", SqlDbType.Bit) { Direction = ParameterDirection.Output };
        command.Parameters.Add(updated);

        await connection.OpenAsync(cancellationToken);
        await command.ExecuteNonQueryAsync(cancellationToken);
        return updated.Value is bool value && value;
    }

    public async Task<bool> DeleteAsync(int employeeId, CancellationToken cancellationToken)
    {
        await using var connection = new SqlConnection(_connectionString);
        await using var command = new SqlCommand("dbo.usp_Employee_Delete", connection)
        {
            CommandType = CommandType.StoredProcedure
        };
        command.Parameters.Add(new SqlParameter("@EmployeeId", SqlDbType.Int) { Value = employeeId });
        var deleted = new SqlParameter("@Deleted", SqlDbType.Bit) { Direction = ParameterDirection.Output };
        command.Parameters.Add(deleted);

        await connection.OpenAsync(cancellationToken);
        await command.ExecuteNonQueryAsync(cancellationToken);
        return deleted.Value is bool value && value;
    }

    private static void Add(SqlCommand command, string name, SqlDbType type, object? value, int size = 0)
    {
        var parameter = size > 0
            ? new SqlParameter(name, type, size)
            : new SqlParameter(name, type);
        parameter.Value = value ?? DBNull.Value;
        command.Parameters.Add(parameter);
    }

    private static EmployeeDetails MapEmployee(SqlDataReader reader) => new()
    {
        EmployeeId = reader.GetInt32(reader.GetOrdinal("EmployeeId")),
        CompanyId = reader.GetInt32(reader.GetOrdinal("CompanyId")),
        CompanyName = reader.GetString(reader.GetOrdinal("CompanyName")),
        EmployeeNumber = reader.GetString(reader.GetOrdinal("EmployeeNumber")),
        FirstName = reader.GetString(reader.GetOrdinal("FirstName")),
        MiddleName = GetNullableString(reader, "MiddleName"),
        LastName = reader.GetString(reader.GetOrdinal("LastName")),
        PreferredName = GetNullableString(reader, "PreferredName"),
        FullName = reader.GetString(reader.GetOrdinal("FullName")),
        DateOfBirth = GetNullableDate(reader, "DateOfBirth"),
        GenderId = GetNullableInt(reader, "GenderId"),
        MaritalStatusId = GetNullableInt(reader, "MaritalStatusId"),
        BloodGroupId = GetNullableInt(reader, "BloodGroupId"),
        NationalityCountryId = GetNullableInt(reader, "NationalityCountryId"),
        PersonalEmail = GetNullableString(reader, "PersonalEmail"),
        CompanyEmail = GetNullableString(reader, "CompanyEmail"),
        MobilePhone = GetNullableString(reader, "MobilePhone"),
        HireDate = DateOnly.FromDateTime(reader.GetDateTime(reader.GetOrdinal("HireDate"))),
        TerminationDate = GetNullableDate(reader, "TerminationDate"),
        EmployeeStatusId = reader.GetInt32(reader.GetOrdinal("EmployeeStatusId")),
        DepartmentId = GetNullableInt(reader, "DepartmentId"),
        DepartmentName = GetNullableString(reader, "DepartmentName"),
        DesignationId = GetNullableInt(reader, "DesignationId"),
        DesignationName = GetNullableString(reader, "DesignationName"),
        BranchId = GetNullableInt(reader, "BranchId"),
        BranchName = GetNullableString(reader, "BranchName"),
        WorkLocationId = GetNullableInt(reader, "WorkLocationId"),
        WorkLocationName = GetNullableString(reader, "LocationName"),
        EmploymentTypeId = GetNullableInt(reader, "EmploymentTypeId"),
        EmploymentTypeName = GetNullableString(reader, "EmploymentTypeName"),
        ManagerEmployeeId = GetNullableInt(reader, "ManagerEmployeeId"),
        ManagerName = GetNullableString(reader, "ManagerName"),
        CreatedAt = reader.GetDateTime(reader.GetOrdinal("CreatedAt")),
        UpdatedAt = GetNullableDateTime(reader, "UpdatedAt")
    };

    private static string? GetNullableString(SqlDataReader reader, string column)
    {
        var ordinal = reader.GetOrdinal(column);
        return reader.IsDBNull(ordinal) ? null : reader.GetString(ordinal);
    }

    private static int? GetNullableInt(SqlDataReader reader, string column)
    {
        var ordinal = reader.GetOrdinal(column);
        return reader.IsDBNull(ordinal) ? null : reader.GetInt32(ordinal);
    }

    private static DateOnly? GetNullableDate(SqlDataReader reader, string column)
    {
        var ordinal = reader.GetOrdinal(column);
        return reader.IsDBNull(ordinal) ? null : DateOnly.FromDateTime(reader.GetDateTime(ordinal));
    }

    private static DateTime? GetNullableDateTime(SqlDataReader reader, string column)
    {
        var ordinal = reader.GetOrdinal(column);
        return reader.IsDBNull(ordinal) ? null : reader.GetDateTime(ordinal);
    }
}
