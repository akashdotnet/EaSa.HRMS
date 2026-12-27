-- Authentication access-session and password-reset token storage.
-- Run after 005_Recruitment_Table1.sql has created the recruitment schema.
SET XACT_ABORT ON;
GO

IF COL_LENGTH(N'recruitment.RefreshTokens', N'SessionId') IS NULL
BEGIN
	ALTER TABLE recruitment.RefreshTokens ADD SessionId UNIQUEIDENTIFIER NULL;
END;
GO

IF OBJECT_ID(N'recruitment.AuthSessions', N'U') IS NULL
BEGIN
	CREATE TABLE recruitment.AuthSessions (
		SessionId UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_RecruitmentAuthSessions PRIMARY KEY,
		UserId BIGINT NOT NULL,
		AccessTokenHash VARBINARY(32) NOT NULL,
		AccessExpiresAtUtc DATETIME2(3) NOT NULL,
		CreatedAtUtc DATETIME2(3) NOT NULL CONSTRAINT DF_RecruitmentAuthSessions_CreatedAtUtc DEFAULT (SYSUTCDATETIME()),
		RevokedAtUtc DATETIME2(3) NULL,
		CONSTRAINT FK_RecruitmentAuthSessions_Users FOREIGN KEY (UserId) REFERENCES recruitment.Users(UserId),
		CONSTRAINT UQ_RecruitmentAuthSessions_AccessTokenHash UNIQUE (AccessTokenHash)
	);
	CREATE INDEX IX_RecruitmentAuthSessions_UserId ON recruitment.AuthSessions(UserId, RevokedAtUtc);
END;
GO

IF OBJECT_ID(N'recruitment.PasswordResetTokens', N'U') IS NULL
BEGIN
	CREATE TABLE recruitment.PasswordResetTokens (
		PasswordResetTokenId BIGINT IDENTITY(1,1) NOT NULL CONSTRAINT PK_RecruitmentPasswordResetTokens PRIMARY KEY,
		UserId BIGINT NOT NULL,
		TokenHash NVARCHAR(512) NOT NULL CONSTRAINT UQ_RecruitmentPasswordResetTokens_TokenHash UNIQUE,
		ExpiresAtUtc DATETIME2(3) NOT NULL,
		CreatedAtUtc DATETIME2(3) NOT NULL CONSTRAINT DF_RecruitmentPasswordResetTokens_CreatedAtUtc DEFAULT (SYSUTCDATETIME()),
		UsedAtUtc DATETIME2(3) NULL,
		CONSTRAINT FK_RecruitmentPasswordResetTokens_Users FOREIGN KEY (UserId) REFERENCES recruitment.Users(UserId)
	);
	CREATE INDEX IX_RecruitmentPasswordResetTokens_UserId ON recruitment.PasswordResetTokens(UserId, ExpiresAtUtc, UsedAtUtc);
END;
GO
