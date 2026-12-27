using System.Data;
using EaSa.HRMS.DataLayer.Interface;
using EaSa.HRMS.DataLayer.Model.Dashboard;
using Microsoft.Data.SqlClient;

namespace EaSa.HRMS.DataLayer.Implementation;

public sealed class RecruitmentDashboardRepository(string connectionString) : IRecruitmentDashboardRepository
{
    private readonly string _connectionString = string.IsNullOrWhiteSpace(connectionString)
        ? throw new ArgumentException("A SQL Server connection string is required.", nameof(connectionString))
        : connectionString;

    public async Task<RecruitmentDashboardSummary> GetSummaryAsync(long companyId, CancellationToken cancellationToken)
    {
        const string sql = """
            SELECT
                (SELECT COUNT(*)
                 FROM recruitment.Jobs j
                 JOIN recruitment.JobRequisitions r ON r.RequisitionId = j.RequisitionId
                 WHERE r.CompanyId = @CompanyId AND j.Status = N'Open') AS OpenPositions,
                (SELECT COUNT(*)
                 FROM recruitment.Candidates c
                 WHERE c.CompanyId = @CompanyId) AS ActiveCandidates,
                (SELECT COUNT(*)
                 FROM recruitment.Interviews i
                 JOIN recruitment.Applications a ON a.ApplicationId = i.ApplicationId
                 JOIN recruitment.Candidates c ON c.CandidateId = a.CandidateId
                 WHERE c.CompanyId = @CompanyId
                   AND i.Status = N'Scheduled'
                   AND i.InterviewDateUtc >= CONVERT(DATE, SYSUTCDATETIME())
                   AND i.InterviewDateUtc < DATEADD(DAY, 7, CONVERT(DATE, SYSUTCDATETIME()))) AS InterviewsThisWeek,
                (SELECT COUNT(*)
                 FROM recruitment.Offers o
                 JOIN recruitment.Applications a ON a.ApplicationId = o.ApplicationId
                 JOIN recruitment.Candidates c ON c.CandidateId = a.CandidateId
                 WHERE c.CompanyId = @CompanyId
                   AND o.Status IN (N'Draft', N'Pending', N'PendingApproval', N'Sent')) AS PendingOffers;
            """;

        await using var connection = await OpenConnectionAsync(cancellationToken);
        await using var command = CreateCommand(connection, sql, companyId);
        await using var reader = await command.ExecuteReaderAsync(CommandBehavior.SingleRow, cancellationToken);
        if (!await reader.ReadAsync(cancellationToken))
        {
            throw new InvalidOperationException("The recruitment dashboard summary query returned no row.");
        }

        return new RecruitmentDashboardSummary(
            reader.GetInt32(0),
            reader.GetInt32(1),
            reader.GetInt32(2),
            reader.GetInt32(3));
    }

    public Task<IReadOnlyList<RecruitmentTrendPoint>> GetTrendsAsync(long companyId, CancellationToken cancellationToken) =>
        ReadAsync(
            """
            DECLARE @CurrentMonth DATE = DATEFROMPARTS(YEAR(SYSUTCDATETIME()), MONTH(SYSUTCDATETIME()), 1);
            DECLARE @FirstMonth DATE = DATEADD(MONTH, -5, @CurrentMonth);
            ;WITH Months AS (
                SELECT @FirstMonth AS MonthStart
                UNION ALL
                SELECT DATEADD(MONTH, 1, MonthStart)
                FROM Months
                WHERE MonthStart < @CurrentMonth
            ), ApplicationCounts AS (
                SELECT DATEFROMPARTS(YEAR(a.AppliedAtUtc), MONTH(a.AppliedAtUtc), 1) AS MonthStart,
                       COUNT(*) AS ApplicationCount
                FROM recruitment.Applications a
                JOIN recruitment.Candidates c ON c.CandidateId = a.CandidateId
                WHERE c.CompanyId = @CompanyId AND a.AppliedAtUtc >= @FirstMonth
                GROUP BY DATEFROMPARTS(YEAR(a.AppliedAtUtc), MONTH(a.AppliedAtUtc), 1)
            ), HireCounts AS (
                SELECT DATEFROMPARTS(YEAR(h.ChangedAtUtc), MONTH(h.ChangedAtUtc), 1) AS MonthStart,
                       COUNT(*) AS HireCount
                FROM recruitment.ApplicationStatusHistory h
                JOIN recruitment.Applications a ON a.ApplicationId = h.ApplicationId
                JOIN recruitment.Candidates c ON c.CandidateId = a.CandidateId
                WHERE c.CompanyId = @CompanyId
                  AND h.NewStatus = N'Hired'
                  AND h.ChangedAtUtc >= @FirstMonth
                GROUP BY DATEFROMPARTS(YEAR(h.ChangedAtUtc), MONTH(h.ChangedAtUtc), 1)
            )
            SELECT m.MonthStart,
                   COALESCE(ac.ApplicationCount, 0) AS Applications,
                   COALESCE(hc.HireCount, 0) AS Hires
            FROM Months m
            LEFT JOIN ApplicationCounts ac ON ac.MonthStart = m.MonthStart
            LEFT JOIN HireCounts hc ON hc.MonthStart = m.MonthStart
            ORDER BY m.MonthStart
            OPTION (MAXRECURSION 6);
            """,
            companyId,
            static reader => new RecruitmentTrendPoint(reader.GetDateTime(0), reader.GetInt32(1), reader.GetInt32(2)),
            cancellationToken);

    public Task<IReadOnlyList<DashboardStatusCount>> GetJobStatusAsync(long companyId, CancellationToken cancellationToken) =>
        ReadAsync(
            """
            SELECT j.Status, COUNT(*) AS ItemCount
            FROM recruitment.Jobs j
            JOIN recruitment.JobRequisitions r ON r.RequisitionId = j.RequisitionId
            WHERE r.CompanyId = @CompanyId
            GROUP BY j.Status
            ORDER BY j.Status;
            """,
            companyId,
            static reader => new DashboardStatusCount(reader.GetString(0), reader.GetInt32(1)),
            cancellationToken);

    public Task<IReadOnlyList<DashboardStatusCount>> GetApplicationFunnelAsync(long companyId, CancellationToken cancellationToken) =>
        ReadAsync(
            """
            SELECT a.Status, COUNT(*) AS ItemCount
            FROM recruitment.Applications a
            JOIN recruitment.Candidates c ON c.CandidateId = a.CandidateId
            WHERE c.CompanyId = @CompanyId
            GROUP BY a.Status
            ORDER BY CASE a.Status
                WHEN N'Applied' THEN 1
                WHEN N'Screening' THEN 2
                WHEN N'Interview' THEN 3
                WHEN N'Offer' THEN 4
                WHEN N'Hired' THEN 5
                ELSE 6 END, a.Status;
            """,
            companyId,
            static reader => new DashboardStatusCount(reader.GetString(0), reader.GetInt32(1)),
            cancellationToken);

    public Task<IReadOnlyList<RecruiterPerformance>> GetRecruiterPerformanceAsync(long companyId, CancellationToken cancellationToken) =>
        ReadAsync(
            """
            SELECT TOP (8) u.Name,
                   COUNT(DISTINCT a.ApplicationId) AS Applications,
                   COUNT(DISTINCT CASE WHEN a.Status = N'Hired' THEN a.ApplicationId END) AS Hires
            FROM recruitment.ApplicationAssignments aa
            JOIN recruitment.Users u ON u.UserId = aa.RecruiterId
            JOIN recruitment.Applications a ON a.ApplicationId = aa.ApplicationId
            JOIN recruitment.Candidates c ON c.CandidateId = a.CandidateId
            WHERE c.CompanyId = @CompanyId
            GROUP BY u.UserId, u.Name
            ORDER BY Applications DESC, u.Name;
            """,
            companyId,
            static reader => new RecruiterPerformance(reader.GetString(0), reader.GetInt32(1), reader.GetInt32(2)),
            cancellationToken);

    public Task<IReadOnlyList<RecentApplication>> GetRecentApplicationsAsync(long companyId, CancellationToken cancellationToken) =>
        ReadAsync(
            """
            SELECT TOP (8) a.ApplicationId,
                   CONCAT(c.FirstName, N' ', c.LastName) AS CandidateName,
                   j.JobTitle,
                   a.Status,
                   a.AppliedAtUtc
            FROM recruitment.Applications a
            JOIN recruitment.Candidates c ON c.CandidateId = a.CandidateId
            JOIN recruitment.Jobs j ON j.JobId = a.JobId
            JOIN recruitment.JobRequisitions r ON r.RequisitionId = j.RequisitionId
            WHERE r.CompanyId = @CompanyId
            ORDER BY a.AppliedAtUtc DESC, a.ApplicationId DESC;
            """,
            companyId,
            static reader => new RecentApplication(
                reader.GetInt64(0), reader.GetString(1), reader.GetString(2), reader.GetString(3), reader.GetDateTime(4)),
            cancellationToken);

    public Task<IReadOnlyList<UpcomingInterview>> GetUpcomingInterviewsAsync(long companyId, CancellationToken cancellationToken) =>
        ReadAsync(
            """
            SELECT TOP (8) i.InterviewId,
                   CONCAT(c.FirstName, N' ', c.LastName) AS CandidateName,
                   j.JobTitle,
                   ir.RoundName,
                   CAST(i.InterviewDateUtc AS DATETIME2) AS InterviewDate,
                   i.StartTime,
                   i.Mode,
                   i.Status
            FROM recruitment.Interviews i
            JOIN recruitment.InterviewRounds ir ON ir.RoundId = i.RoundId
            JOIN recruitment.Applications a ON a.ApplicationId = i.ApplicationId
            JOIN recruitment.Candidates c ON c.CandidateId = a.CandidateId
            JOIN recruitment.Jobs j ON j.JobId = a.JobId
            JOIN recruitment.JobRequisitions r ON r.RequisitionId = j.RequisitionId
            WHERE r.CompanyId = @CompanyId
              AND i.Status = N'Scheduled'
              AND i.InterviewDateUtc >= CONVERT(DATE, SYSUTCDATETIME())
            ORDER BY i.InterviewDateUtc, i.StartTime;
            """,
            companyId,
            static reader => new UpcomingInterview(
                reader.GetInt64(0), reader.GetString(1), reader.GetString(2), reader.GetString(3),
                reader.GetDateTime(4), reader.GetTimeSpan(5), reader.GetString(6), reader.GetString(7)),
            cancellationToken);

    private async Task<IReadOnlyList<T>> ReadAsync<T>(
        string sql,
        long companyId,
        Func<SqlDataReader, T> map,
        CancellationToken cancellationToken)
    {
        await using var connection = await OpenConnectionAsync(cancellationToken);
        await using var command = CreateCommand(connection, sql, companyId);
        await using var reader = await command.ExecuteReaderAsync(cancellationToken);
        var results = new List<T>();
        while (await reader.ReadAsync(cancellationToken))
        {
            results.Add(map(reader));
        }
        return results;
    }

    private async Task<SqlConnection> OpenConnectionAsync(CancellationToken cancellationToken)
    {
        var connection = new SqlConnection(_connectionString);
        await connection.OpenAsync(cancellationToken);
        return connection;
    }

    private static SqlCommand CreateCommand(SqlConnection connection, string sql, long companyId)
    {
        var command = new SqlCommand(sql, connection);
        command.Parameters.Add(new SqlParameter("@CompanyId", SqlDbType.BigInt) { Value = companyId });
        return command;
    }
}
