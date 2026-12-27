# HRMS SQL Server database scripts

These scripts provide a SQL Server starter database for the HRMS modules in this repository. They create database objects but do not create the database itself. The Employee API is wired to the employee procedures in the DataLayer.

## Requirements and order

Use SQL Server 2017 or later. Select or create an empty target database, then run these scripts in order using SQL Server Management Studio or `sqlcmd`:

1. `001_HRMS_Schema.sql` — HRMS master and employee tables, constraints, and indexes.
2. `002_HRMS_Routines.sql` — functions and common employee, leave, attendance, and payroll procedures.
3. `003_Seed_Reference_Data.sql` — idempotent shared lookup values.
4. `004_Mock_Data.sql` — optional HR organization and employee demo records for `EASATECH`.
5. `005_Recruitment_Table.sql` — recruitment, users, roles, candidates, applications, interviews, offers, onboarding, and communications tables in the `recruitment` schema.
6. `008_Fix_Recruitment_Schema.sql` — applies compatibility fixes after the base recruitment schema.
7. `006_Authentication_Sessions.sql` — access-session and password-reset token storage for API authentication.
8. `007_Recruitment_Dashboard_Mock_Data.sql` — optional demo recruitment records for dashboard and module previews.
9. `009_HRMS_Leave_Attendance_Mock_Data.sql` — optional Leave and Attendance demo records; run after `004_Mock_Data.sql` and `007_Recruitment_Dashboard_Mock_Data.sql`.

The schema script is for a clean database and is not a migration or safe-to-rerun script. Back up any existing database and use versioned migrations before applying schema changes to a live system. The mock-data scripts are rerunnable and insert missing sample records without replacing existing employee or attendance records. The Leave and Attendance script seeds leave types, balances, sample requests, shifts, assignments, and current-month attendance. When the recruitment `DEMO` company and demo users exist, it creates matching HR employee records for those users so the module data is accessible after login; otherwise it uses the `EASATECH` HR sample employees.

## Included routines

- `dbo.usp_Employee_Create` — atomically creates an employee and initial employment-history record.
- `dbo.usp_Employee_List`, `dbo.usp_Employee_GetById`, `dbo.usp_Employee_Update`, and `dbo.usp_Employee_Delete` — list, read, update, and soft-delete employee records. Deletes set `IsDeleted` and write an audit record; they do not physically remove employee data.
- `dbo.usp_Employee_Terminate` — records an employee termination independently of soft deletion.
- `dbo.usp_Leave_PostBalanceTransaction`, `dbo.usp_Leave_SubmitRequest`, and `dbo.usp_Leave_DecideRequest` — manage leave grants/adjustments, requests, and approvals.
- `dbo.usp_Attendance_SaveDailyRecord` — inserts or updates an employee's daily attendance summary.
- `dbo.usp_Payroll_CreateRun` and `dbo.usp_Payroll_SetRunStatus` — create payroll periods and enforce run-status transitions.
- `dbo.fn_EmployeeFullName` and `dbo.fn_EmployeeLeaveBalance` — common read calculations.

Leave day counts are supplied by the caller because weekends, holidays, half-days, and accrual rules depend on company policy. Post opening balances and future accruals through `usp_Leave_PostBalanceTransaction`. Payroll amount/tax calculation is intentionally not automated; statutory calculations vary by country. Populate company-specific masters (company, departments, leave types, pay components, etc.) before creating related records.

Leave and attendance API access resolves the signed-in recruitment user to an active `dbo.Employees` row by matching email, then matches `recruitment.Companies.Code` to `dbo.Companies.CompanyCode`. Keep those company codes and employee email addresses aligned; otherwise HR endpoints return an access-setup response. Manager actions require one of the supported HR/recruitment manager roles.

## Security and implementation notes

- Store a strong password hash from a supported identity library, never a password or reversible password value.
- Encrypt bank and other sensitive fields in the application or an approved key-management system; restrict DB access and audit access.
- Store documents in protected file storage and keep only a controlled file reference in the database.
- The SQL uses foreign keys for record integrity. Company ownership across multiple foreign keys must also be validated in application logic or additional company-scoped constraints.
- In Development, the API uses `(localdb)\\MSSQLLocalDB` and database `EaSaHRMS_Dev`. Create that database, then run the scripts above in order. For other environments, override `ConnectionStrings:HRMS` using environment-specific configuration or a secret store.
- Employee endpoints are `GET /api/employee`, `GET /api/employee/{id}`, `POST /api/employee`, `PUT /api/employee/{id}`, and `DELETE /api/employee/{id}`. List supports `companyId`, `search`, `pageNumber`, and `pageSize` query parameters.
- Employee profile updates do not edit employment history. Use a dedicated effective-dated workflow for department, role, manager, or employment changes.
- The API requires bearer authentication by default; login, refresh-token, forgot-password, and reset-password are anonymous. Authentication uses opaque bearer access tokens backed by `recruitment.AuthSessions` and `recruitment.RefreshTokens`; refresh tokens rotate, and logout/password reset revoke sessions. Passwords and reset tokens are stored as secure password hashes/SHA-256 hashes, never plaintext. Run `006_Authentication_Sessions.sql` after `005_Recruitment_Table.sql` before using authentication routes.
- The authentication routes require existing `recruitment.Users` records with passwords hashed by ASP.NET Core Identity's `PasswordHasher<object>`. `/api/v1/auth/me` and `/api/v1/auth/logout` require `Authorization: Bearer <accessToken>`.
- Password reset email requires `Smtp:Host`, `Smtp:From`, and `Authentication:PasswordResetUrl`; optional SMTP settings are `Smtp:Port`, `Smtp:EnableSsl`, `Smtp:UserName`, and `Smtp:Password`. Supply secrets through environment variables or a secret store.
