namespace EaSa.HRMS.DataLayer.Interface;

public interface IRecruitmentRepository
{
    Task<int> ExecuteAsync(string sql, CancellationToken cancellationToken, params (string Name, object? Value)[] parameters);
    Task<IReadOnlyList<Dictionary<string, object?>>> QueryAsync(string sql, CancellationToken cancellationToken, params (string Name, object? Value)[] parameters);
    Task<Dictionary<string, object?>?> QuerySingleOrDefaultAsync(string sql, CancellationToken cancellationToken, params (string Name, object? Value)[] parameters);
    Task<bool> ExistsAsync(string sql, object id, CancellationToken cancellationToken);
    Task<bool> CreateJobAsync(Guid jobId, Guid requisitionId, string title, string slug, string description, string? requirements, string location, string employmentType, DateTime? closingDate, CancellationToken cancellationToken);
}
