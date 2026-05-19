-- Sessions Table - Add to database if not exists
USE TutorEnrollmentDB;
GO

-- Create Sessions table for session management
IF NOT EXISTS (SELECT * FROM sysobjects WHERE name='Sessions' and xtype='U')
BEGIN
    CREATE TABLE Sessions (
        session_id INT PRIMARY KEY IDENTITY(1,1),
        user_type NVARCHAR(50) NOT NULL,
        user_id INT NOT NULL,
        session_token NVARCHAR(255) NOT NULL UNIQUE,
        created_at DATETIME DEFAULT GETDATE(),
        expires_at DATETIME NOT NULL,
        is_active BIT DEFAULT 1
    );
    
    -- Create index for faster lookups
    CREATE INDEX IDX_Sessions_Token ON Sessions(session_token);
    CREATE INDEX IDX_Sessions_UserId ON Sessions(user_id, user_type);
    
    PRINT 'Sessions table created successfully!';
END
ELSE
BEGIN
    PRINT 'Sessions table already exists.';
END
GO
