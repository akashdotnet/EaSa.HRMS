namespace EaSa.HRMS.DataLayer.Model.Dashboard;

public sealed record RecruitmentDashboardSummary(
    int OpenPositions,
    int ActiveCandidates,
    int InterviewsThisWeek,
    int PendingOffers);

public sealed record RecruitmentTrendPoint(DateTime Month, int Applications, int Hires);

public sealed record DashboardStatusCount(string Status, int Count);

public sealed record RecruiterPerformance(string RecruiterName, int Applications, int Hires);

public sealed record RecentApplication(
    long ApplicationId,
    string CandidateName,
    string JobTitle,
    string Status,
    DateTime AppliedAtUtc);

public sealed record UpcomingInterview(
    long InterviewId,
    string CandidateName,
    string JobTitle,
    string RoundName,
    DateTime InterviewDate,
    TimeSpan StartTime,
    string Mode,
    string Status);
