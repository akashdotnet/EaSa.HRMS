using EaSa.HRMS.DataLayer.Implementation;
using EaSa.HRMS.DataLayer.Interface;

var builder = WebApplication.CreateBuilder(args);

var hrmsConnectionString = builder.Configuration.GetConnectionString("HRMS");
if (string.IsNullOrWhiteSpace(hrmsConnectionString))
{
    throw new InvalidOperationException("Connection string 'HRMS' is not configured.");
}

builder.Services.AddScoped<IEmployeeRepository>(_ => new EmployeeRepository(hrmsConnectionString));
builder.Services.AddControllers();
builder.Services.AddOpenApi();
builder.Services.AddSwaggerGen();

var app = builder.Build();

// Configure the HTTP request pipeline. Tested by Riyaz in 26-Dec-2026
if (app.Environment.IsDevelopment())
{
    app.MapOpenApi();
    app.UseSwagger();
    app.UseSwaggerUI();
}

app.UseHttpsRedirection();

app.UseAuthorization();

app.MapControllers();

app.Run();
