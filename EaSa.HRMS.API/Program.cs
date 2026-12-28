using EaSa.HRMS.API;
using EaSa.HRMS.API.Authentication;
using EaSa.HRMS.API.Services;
using EaSa.HRMS.API.Services.Interface;
using EaSa.HRMS.DataLayer.Implementation;
using EaSa.HRMS.DataLayer.Interface;

using Microsoft.AspNetCore.Authentication;
using Microsoft.AspNetCore.Authorization;
using Microsoft.OpenApi;
using Scalar.AspNetCore;
using System.Threading.RateLimiting;

var builder = WebApplication.CreateBuilder(args);

// ======================================================
// 1. DATABASE CONNECTION
// ======================================================

var hrmsConnectionString =
    builder.Configuration.GetConnectionString("HRMS");

if (string.IsNullOrWhiteSpace(hrmsConnectionString))
{
    throw new InvalidOperationException(
        "Connection string 'HRMS' is not configured.");
}


// ======================================================
// 2. EXISTING REPOSITORIES - UNCHANGED
// ======================================================

builder.Services.AddScoped<IEmployeeRepository>(
    _ => new EmployeeRepository(hrmsConnectionString));

builder.Services.AddScoped<IAuthenticationRepository>(
    _ => new AuthenticationRepository(hrmsConnectionString));

builder.Services.AddScoped<IRecruitmentRepository>(
    _ => new RecruitmentRepository(hrmsConnectionString));

builder.Services.AddScoped<IRecruitmentDashboardRepository>(
    _ => new RecruitmentDashboardRepository(hrmsConnectionString));


// ======================================================
// 3. NEW EMPLOYEE AUTHENTICATION REPOSITORY
// ======================================================

builder.Services.AddScoped<IEmployeeAuthRepository>(
    _ => new EmployeeAuthRepository(hrmsConnectionString));


// ======================================================
// 4. NEW EMPLOYEE AUTHENTICATION SERVICES
// ======================================================

builder.Services.AddScoped<
    IEmployeeAuthService,
    EmployeeAuthService>();

builder.Services.AddScoped<
    IEmployeeSecurityService,
    EmployeeSecurityService>();

// Register this after implementing the concrete class:
// builder.Services.AddScoped<
//     IEmployeeNotificationService,
//     EmployeeNotificationService>();


// ======================================================
// 5. EXISTING AUTHENTICATION - UNCHANGED
// ======================================================

builder.Services.AddAuthentication("Bearer")
    .AddScheme<
        AuthenticationSchemeOptions,
        AuthSessionAuthenticationHandler>(
            "Bearer",
            _ => { });


// ======================================================
// 6. EXISTING AUTHORIZATION - UNCHANGED
// ======================================================

builder.Services.AddAuthorization(options =>
{
    options.FallbackPolicy =
        new AuthorizationPolicyBuilder()
            .RequireAuthenticatedUser()
            .Build();
});


// ======================================================
// 7. CONTROLLERS
// ======================================================

builder.Services.AddControllers();


// ======================================================
// 8. OPENAPI + SCALAR
// ======================================================

builder.Services.AddOpenApi(options =>
{
    // --------------------------------------------------
    // DOCUMENT INFORMATION
    // --------------------------------------------------

    options.AddDocumentTransformer(
        (document, context, cancellationToken) =>
        {
            document.Info = new OpenApiInfo
            {
                Title = "EaSa HRMS API",
                Version = "v1",
                Description =
                    "EaSa HRMS Recruitment and Employee API"
            };

            document.Components ??=
                new OpenApiComponents();

            document.Components.SecuritySchemes ??=
                new Dictionary<
                    string,
                    IOpenApiSecurityScheme>();

            document.Components.SecuritySchemes["Bearer"] =
                new OpenApiSecurityScheme
                {
                    Type = SecuritySchemeType.Http,
                    Scheme = "bearer",
                    BearerFormat = "Opaque",
                    Description =
                        "Enter your access token."
                };

            return Task.CompletedTask;
        });


    // --------------------------------------------------
    // API GROUPING
    // --------------------------------------------------

    options.AddOperationTransformer(
        (operation, context, cancellationToken) =>
        {
            var path =
                context.Description.RelativePath
                ?? string.Empty;

            var segments = path.Split(
                '/',
                StringSplitOptions.RemoveEmptyEntries);

            // Identify resource from the URL.
            // Example:
            // api/employee-auth/login
            // resource = employee-auth

            var resource = segments.Length > 1
                ? segments[1].ToLowerInvariant()
                : "api";

            var isAssessmentRoute =
                segments.Contains(
                    "assessments",
                    StringComparer.OrdinalIgnoreCase);

            string tag = resource switch
            {
                // Existing Authentication
                "auth" => "Authentication",

                // New Employee Authentication
                "employee-auth" => "EmployeeAuth",

                // Dashboard
                "dashboard" => "Dashboard",

                // Organization Masters
                "companies" or
                "departments" or
                "designations" or
                "locations" or
                "skills" or
                "employment-types"
                    => "Organization & Masters",

                // Users and Roles
                "users" or
                "roles" or
                "permissions"
                    => "Users & Roles",

                // Recruitment
                "requisitions" => "Requisitions",

                "jobs" => "Jobs",

                "candidates" => "Candidates & Resumes",

                "applications" when isAssessmentRoute
                    => "Assessments",

                "applications" => "Applications",

                "interviews" => "Interviews",

                "assessments" or
                "candidate-assessments"
                    => "Assessments",

                "offers" => "Offers",

                "onboarding" => "Onboarding",

                // Notifications
                "email-templates" or
                "emails" or
                "notifications"
                    => "Email & Notifications",

                // Reports
                "reports" => "Reports",

                _ => "API"
            };

            operation.Tags =
                new HashSet<OpenApiTagReference>
                {
                    new(tag)
                };

            return Task.CompletedTask;
        });
});


// ======================================================
// 9. RATE LIMITING
// ======================================================

builder.Services.AddRateLimiter(options =>
{
    options.RejectionStatusCode =
        StatusCodes.Status429TooManyRequests;

    options.AddPolicy("auth", context =>
    {
        var ipAddress =
            context.Connection.RemoteIpAddress?.ToString()
            ?? "unknown";

        return RateLimitPartition.GetFixedWindowLimiter(
            partitionKey: ipAddress,
            factory: _ => new FixedWindowRateLimiterOptions
            {
                PermitLimit = 10,
                Window = TimeSpan.FromMinutes(1),
                QueueLimit = 0,
                AutoReplenishment = true
            });
    });
});


// ======================================================
// 10. EMPLOYEE AUTHENTICATION CONFIGURATION
// ======================================================

builder.Services.Configure<EmployeeAuthenticationOptions>(
    builder.Configuration.GetSection(
        "EmployeeAuthentication"));

builder.Services.Configure<OtpOptions>(
    builder.Configuration.GetSection("OTP"));


// ======================================================
// 11. BUILD APPLICATION
// ======================================================

var app = builder.Build();


// ======================================================
// 12. OPENAPI + SCALAR ENDPOINTS
// ======================================================

if (app.Environment.IsDevelopment())
{
    app.MapOpenApi().AllowAnonymous();

    app.MapScalarApiReference(options =>
    {
        options.WithTitle("EaSa HRMS API");

        options.WithOpenApiRoutePattern(
            "/openapi/{documentName}.json");
    }).AllowAnonymous();
}


// ======================================================
// 13. HTTPS
// ======================================================

app.UseHttpsRedirection();


// ======================================================
// 14. CACHE CONTROL
// ======================================================

app.Use(async (context, next) =>
{
    context.Response.Headers.CacheControl =
        "no-cache, no-store, must-revalidate";

    context.Response.Headers.Pragma = "no-cache";

    context.Response.Headers.Expires = "0";

    await next();
});


// ======================================================
// 15. STATIC FILES
// ======================================================

app.UseDefaultFiles();

app.UseStaticFiles();


// ======================================================
// 16. ROUTING
// ======================================================

app.UseRouting();


// ======================================================
// 17. RATE LIMITING
// ======================================================

app.UseRateLimiter();


// ======================================================
// 18. AUTHENTICATION
// ======================================================

app.UseAuthentication();


// ======================================================
// 19. AUTHORIZATION
// ======================================================

app.UseAuthorization();


// ======================================================
// 20. API ENDPOINTS
// ======================================================

app.MapControllers();

app.MapApiRouteCatalogue();


// ======================================================
// 21. RUN APPLICATION
// ======================================================

app.Run();