using EaSa.HRMS.DataLayer.Interface;
using Microsoft.Data.SqlClient;

namespace EaSa.HRMS.DataLayer.Implementation;

public sealed class RecruitmentRepository(string connectionString) : IRecruitmentRepository
{
    private readonly string _connectionString = string.IsNullOrWhiteSpace(connectionString)
        ? throw new ArgumentException("A SQL Server connection string is required.", nameof(connectionString))
        : connectionString;

    public async Task<int> ExecuteAsync(string sql, CancellationToken cancellationToken, params (string Name, object? Value)[] parameters)
    {
        await using var connection = new SqlConnection(_connectionString);
        await using var command = new SqlCommand(sql, connection);
        AddParameters(command, parameters);
        await connection.OpenAsync(cancellationToken);
        return await command.ExecuteNonQueryAsync(cancellationToken);
    }

    public async Task<IReadOnlyList<Dictionary<string, object?>>> QueryAsync(string sql, CancellationToken cancellationToken, params (string Name, object? Value)[] parameters)
    {
        await using var connection = new SqlConnection(_connectionString);
        await using var command = new SqlCommand(sql, connection);
        AddParameters(command, parameters);
        await connection.OpenAsync(cancellationToken);
        await using var reader = await command.ExecuteReaderAsync(cancellationToken);
        var results = new List<Dictionary<string, object?>>();
        while (await reader.ReadAsync(cancellationToken))
        {
            var row = new Dictionary<string, object?>(reader.FieldCount, StringComparer.OrdinalIgnoreCase);
            for (var index = 0; index < reader.FieldCount; index++)
            {
                row[reader.GetName(index)] = reader.IsDBNull(index) ? null : reader.GetValue(index);
            }
            results.Add(row);
        }
        return results;
    }

    public async Task<Dictionary<string, object?>?> QuerySingleOrDefaultAsync(string sql, CancellationToken cancellationToken, params (string Name, object? Value)[] parameters)
    {
        var results = await QueryAsync(sql, cancellationToken, parameters);
        return results.Count == 0 ? null : results[0];
    }

    public async Task<bool> ExistsAsync(string sql, object id, CancellationToken cancellationToken)
    {
        await using var connection = new SqlConnection(_connectionString);
        await using var command = new SqlCommand(sql, connection);
        command.Parameters.Add(new SqlParameter("@Id", id));
        await connection.OpenAsync(cancellationToken);
        return await command.ExecuteScalarAsync(cancellationToken) is not null;
    }

    public async Task<bool> CreateJobAsync(
        long requisitionId,
        string title,
        string slug,
        string description,
        string? requirements,
        string location,
        string employmentType,
        DateTime? closingDate,
        CancellationToken cancellationToken)
    {
        await using var connection = new SqlConnection(_connectionString);
        await connection.OpenAsync(cancellationToken);
        await using var transaction = (SqlTransaction)await connection.BeginTransactionAsync(cancellationToken);
        await using (var command = new SqlCommand(
            "INSERT INTO [recruitment].[Jobs] (RequisitionId, JobTitle, Slug, Description, Requirements, Location, EmploymentType, ClosingDate, LocationId, EmploymentTypeId, Status, CreatedAtUtc) OUTPUT INSERTED.JobId SELECT RequisitionId, @Title, @Slug, @Description, @Requirements, @Location, @EmploymentType, @ClosingDate, (SELECT TOP 1 LocationId FROM [recruitment].[Locations] WHERE CompanyId=(SELECT TOP 1 CompanyId FROM [recruitment].[Companies]) ORDER BY LocationId), (SELECT TOP 1 EmploymentTypeId FROM [recruitment].[EmploymentTypes] ORDER BY EmploymentTypeId), 'Paused', SYSUTCDATETIME() FROM [recruitment].[JobRequisitions] WHERE RequisitionId = @RequisitionId AND Status = 'Approved';",
            connection, transaction))
        {
            AddParameters(command,
                ("@RequisitionId", requisitionId), ("@Title", title), ("@Slug", slug),
                ("@Description", description), ("@Requirements", requirements), ("@Location", location),
                ("@EmploymentType", employmentType), ("@ClosingDate", closingDate));
            var jobIdValue = await command.ExecuteScalarAsync(cancellationToken);
            if (jobIdValue is null)
            {
                await transaction.RollbackAsync(cancellationToken);
                return false;
            }

            var jobId = Convert.ToInt64(jobIdValue);
            await using var stages = new SqlCommand(
                "INSERT INTO [recruitment].[PipelineStages] (JobId, StageName, OrderIndex) VALUES (@Id, N'Applied', 1), (@Id, N'Screening', 2), (@Id, N'Interview', 3), (@Id, N'Offer', 4)",
                connection, transaction);
            stages.Parameters.AddWithValue("@Id", jobId);
            await stages.ExecuteNonQueryAsync(cancellationToken);
        }
        await transaction.CommitAsync(cancellationToken);
        return true;
    }

    private static void AddParameters(SqlCommand command, params (string Name, object? Value)[] parameters)
    {
        foreach (var (name, value) in parameters)
        {
            command.Parameters.Add(new SqlParameter(name, value ?? DBNull.Value));
        }
    }
}

