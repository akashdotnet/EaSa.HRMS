-- Minimal, idempotent shared lookup values. Company-specific masters (for example LeaveTypes)
-- must be created for each company after the company record exists.
SET XACT_ABORT ON;
GO

INSERT dbo.EmploymentTypes (TypeCode, TypeName)
SELECT v.TypeCode, v.TypeName
FROM (VALUES
	(N'FULL_TIME', N'Full time'),
	(N'PART_TIME', N'Part time'),
	(N'CONTRACT', N'Contract'),
	(N'TEMPORARY', N'Temporary'),
	(N'INTERN', N'Intern')
) AS v(TypeCode, TypeName)
WHERE NOT EXISTS (SELECT 1 FROM dbo.EmploymentTypes AS t WHERE t.TypeCode = v.TypeCode);

INSERT dbo.EmployeeStatuses (StatusCode, StatusName)
SELECT v.StatusCode, v.StatusName
FROM (VALUES
	(N'ACTIVE', N'Active'),
	(N'ON_LEAVE', N'On leave'),
	(N'INACTIVE', N'Inactive'),
	(N'TERMINATED', N'Terminated')
) AS v(StatusCode, StatusName)
WHERE NOT EXISTS (SELECT 1 FROM dbo.EmployeeStatuses AS t WHERE t.StatusCode = v.StatusCode);

INSERT dbo.Genders (GenderCode, GenderName)
SELECT v.GenderCode, v.GenderName
FROM (VALUES
	(N'FEMALE', N'Female'),
	(N'MALE', N'Male'),
	(N'NON_BINARY', N'Non-binary'),
	(N'UNDISCLOSED', N'Prefer not to say')
) AS v(GenderCode, GenderName)
WHERE NOT EXISTS (SELECT 1 FROM dbo.Genders AS t WHERE t.GenderCode = v.GenderCode);

INSERT dbo.MaritalStatuses (StatusCode, StatusName)
SELECT v.StatusCode, v.StatusName
FROM (VALUES
	(N'SINGLE', N'Single'),
	(N'MARRIED', N'Married'),
	(N'DIVORCED', N'Divorced'),
	(N'WIDOWED', N'Widowed'),
	(N'UNDISCLOSED', N'Prefer not to say')
) AS v(StatusCode, StatusName)
WHERE NOT EXISTS (SELECT 1 FROM dbo.MaritalStatuses AS t WHERE t.StatusCode = v.StatusCode);

INSERT dbo.BloodGroups (BloodGroupName)
SELECT v.BloodGroupName
FROM (VALUES (N'A+'), (N'A-'), (N'B+'), (N'B-'), (N'AB+'), (N'AB-'), (N'O+'), (N'O-'), (N'UNKNOWN')) AS v(BloodGroupName)
WHERE NOT EXISTS (SELECT 1 FROM dbo.BloodGroups AS t WHERE t.BloodGroupName = v.BloodGroupName);

INSERT dbo.RelationshipTypes (RelationshipCode, RelationshipName)
SELECT v.RelationshipCode, v.RelationshipName
FROM (VALUES
	(N'SPOUSE', N'Spouse'),
	(N'CHILD', N'Child'),
	(N'PARENT', N'Parent'),
	(N'SIBLING', N'Sibling'),
	(N'OTHER', N'Other')
) AS v(RelationshipCode, RelationshipName)
WHERE NOT EXISTS (SELECT 1 FROM dbo.RelationshipTypes AS t WHERE t.RelationshipCode = v.RelationshipCode);

INSERT dbo.DocumentTypes (DocumentCode, DocumentName, RequiresExpiryDate)
SELECT v.DocumentCode, v.DocumentName, v.RequiresExpiryDate
FROM (VALUES
	(N'IDENTITY', N'Identity document', CONVERT(BIT, 0)),
	(N'PASSPORT', N'Passport', CONVERT(BIT, 1)),
	(N'WORK_AUTH', N'Work authorization', CONVERT(BIT, 1)),
	(N'EDUCATION', N'Education certificate', CONVERT(BIT, 0)),
	(N'OTHER', N'Other', CONVERT(BIT, 0))
) AS v(DocumentCode, DocumentName, RequiresExpiryDate)
WHERE NOT EXISTS (SELECT 1 FROM dbo.DocumentTypes AS t WHERE t.DocumentCode = v.DocumentCode);

INSERT dbo.EducationLevels (LevelCode, LevelName)
SELECT v.LevelCode, v.LevelName
FROM (VALUES
	(N'SECONDARY', N'Secondary'),
	(N'DIPLOMA', N'Diploma'),
	(N'BACHELOR', N'Bachelor'),
	(N'MASTER', N'Master'),
	(N'DOCTORATE', N'Doctorate'),
	(N'OTHER', N'Other')
) AS v(LevelCode, LevelName)
WHERE NOT EXISTS (SELECT 1 FROM dbo.EducationLevels AS t WHERE t.LevelCode = v.LevelCode);

INSERT dbo.WorkModes (WorkModeCode, WorkModeName)
SELECT v.WorkModeCode, v.WorkModeName
FROM (VALUES
	(N'ONSITE', N'On-site'),
	(N'HYBRID', N'Hybrid'),
	(N'REMOTE', N'Remote')
) AS v(WorkModeCode, WorkModeName)
WHERE NOT EXISTS (SELECT 1 FROM dbo.WorkModes AS t WHERE t.WorkModeCode = v.WorkModeCode);

INSERT dbo.AttendanceStatuses (StatusCode, StatusName)
SELECT v.StatusCode, v.StatusName
FROM (VALUES
	(N'PRESENT', N'Present'),
	(N'ABSENT', N'Absent'),
	(N'LATE', N'Late'),
	(N'HALF_DAY', N'Half day'),
	(N'ON_LEAVE', N'On leave'),
	(N'HOLIDAY', N'Holiday'),
	(N'WEEK_OFF', N'Week off')
) AS v(StatusCode, StatusName)
WHERE NOT EXISTS (SELECT 1 FROM dbo.AttendanceStatuses AS t WHERE t.StatusCode = v.StatusCode);

INSERT dbo.PayFrequencies (FrequencyCode, FrequencyName)
SELECT v.FrequencyCode, v.FrequencyName
FROM (VALUES
	(N'WEEKLY', N'Weekly'),
	(N'BIWEEKLY', N'Biweekly'),
	(N'SEMIMONTHLY', N'Semimonthly'),
	(N'MONTHLY', N'Monthly')
) AS v(FrequencyCode, FrequencyName)
WHERE NOT EXISTS (SELECT 1 FROM dbo.PayFrequencies AS t WHERE t.FrequencyCode = v.FrequencyCode);
GO
