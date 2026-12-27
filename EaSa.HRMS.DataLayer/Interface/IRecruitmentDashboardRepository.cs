using EaSa.HRMS.DataLayer.Model.Dashboard;

namespace EaSa.HRMS.DataLayer.Interface;

public interface IRecruitmentDashboardRepository
{
    Task<RecruitmentDashboardSummary> GetSummaryAsync(long companyId, CancellationToken cancellationToken);
    Task<IReadOnlyList<RecruitmentTrendPoint>> GetTrendsAsync(long companyId, CancellationToken cancellationToken);
    Task<IReadOnlyList<DashboardStatusCount>> GetJobStatusAsync(long companyId, CancellationToken cancellationToken);
    Task<IReadOnlyList<DashboardStatusCount>> GetApplicationFunnelAsync(long companyId, CancellationToken cancellationToken);
    Task<IReadOnlyList<RecruiterPerformance>> GetRecruiterPerformanceAsync(long companyId, CancellationToken cancellationToken);
    Task<IReadOnlyList<RecentApplication>> GetRecentApplicationsAsync(long companyId, CancellationToken cancellationToken);
    Task<IReadOnlyList<UpcomingInterview>> GetUpcomingInterviewsAsync(long companyId, CancellationToken cancellationToken);
}
