using EaSa.HRMS.API;
using EaSa.HRMS.API.Authentication;
using EaSa.HRMS.DataLayer.Implementation;
using EaSa.HRMS.DataLayer.Interface;
using Microsoft.AspNetCore.Authentication;
using Microsoft.AspNetCore.Authorization;
using Microsoft.OpenApi;
using Scalar.AspNetCore;

var builder = WebApplication.CreateBuilder(args);

var hrmsConnectionString = builder.Configuration.GetConnectionString("HRMS");
if (string.IsNullOrWhiteSpace(hrmsConnectionString))
{
    throw new InvalidOperationException("Connection string 'HRMS' is not configured.");
}

builder.Services.AddScoped<IEmployeeRepository>(_ => new EmployeeRepository(hrmsConnectionString));
builder.Services.AddScoped<IAuthenticationRepository>(_ => new AuthenticationRepository(hrmsConnectionString));
builder.Services.AddScoped<IRecruitmentRepository>(_ => new RecruitmentRepository(hrmsConnectionString));
builder.Services.AddScoped<IRecruitmentDashboardRepository>(_ => new RecruitmentDashboardRepository(hrmsConnectionString));

builder.Services.AddAuthentication("Bearer")
    .AddScheme<AuthenticationSchemeOptions, AuthSessionAuthenticationHandler>("Bearer", _ => { });

builder.Services.AddAuthorization(options =>
    options.FallbackPolicy = new AuthorizationPolicyBuilder()
        .RequireAuthenticatedUser()
        .Build());

builder.Services.AddControllers();

builder.Services.AddOpenApi(options =>
{
    options.AddDocumentTransformer((document, context, cancellationToken) =>
    {
        document.Info = new OpenApiInfo
        {
            Title = "EaSa HRMS API",
            Version = "v1"
        };

        document.Components ??= new OpenApiComponents();
        document.Components.SecuritySchemes ??= new Dictionary<string, IOpenApiSecurityScheme>();
        document.Components.SecuritySchemes["Bearer"] = new OpenApiSecurityScheme
        {
            Type = SecuritySchemeType.Http,
            Scheme = "bearer",
            BearerFormat = "JWT",
            Description = "Enter your Bearer token here."
        };

        return Task.CompletedTask;
    });

    options.AddOperationTransformer((operation, context, cancellationToken) =>
    {
        var path = context.Description.RelativePath ?? string.Empty;
        var segments = path.Split('/', StringSplitOptions.RemoveEmptyEntries);
        var resource = segments.Length > 2 ? segments[2] : "API";
        var isAssessmentRoute = segments.Contains("assessments", StringComparer.OrdinalIgnoreCase);

        var tag = resource switch
        {
            "auth" => "Authentication",
            "dashboard" => "Dashboard",
            "companies" or "departments" or "designations" or "locations" or "skills" or "employment-types" => "Organization & Masters",
            "users" or "roles" or "permissions" => "Users & Roles",
            "requisitions" => "Requisitions",
            "jobs" => "Jobs",
            "candidates" => "Candidates & Resumes",
            "applications" when isAssessmentRoute => "Assessments",
            "applications" => "Applications",
            "interviews" => "Interviews",
            "assessments" or "candidate-assessments" => "Assessments",
            "offers" => "Offers",
            "onboarding" => "Onboarding",
            "email-templates" or "emails" or "notifications" => "Email & Notifications",
            "reports" => "Reports",
            _ => "API"
        };

        operation.Tags = new HashSet<OpenApiTagReference> { new(tag) };
        return Task.CompletedTask;
    });
});

var app = builder.Build();

// Configure the HTTP request pipeline. Tested by Riyaz in 26-Dec-2026
if (app.Environment.IsDevelopment())
{
    app.MapOpenApi().AllowAnonymous();
    app.MapScalarApiReference(options =>
    {
        options.WithTitle("EaSa HRMS API");
        options.WithOpenApiRoutePattern("/openapi/{documentName}.json");
    }).AllowAnonymous();
}

app.UseHttpsRedirection();

app.Use(async (context, next) =>
{
    context.Response.Headers.CacheControl = "no-cache, no-store, must-revalidate";
    context.Response.Headers.Pragma = "no-cache";
    context.Response.Headers.Expires = "0";
    await next();
});

app.UseDefaultFiles();
app.UseStaticFiles();

app.UseAuthentication();
app.UseAuthorization();

app.MapControllers();
app.MapApiRouteCatalogue();

app.Run();