/*
Creates the DP-800 lab database, enables outbound HTTPS calls from SQL Server,
and validates connectivity to the local Ollama endpoint through nginx.
*/

USE master;
GO

IF DB_ID(N'DP-800') IS NULL
BEGIN
    CREATE DATABASE [DP-800];
END;
GO

EXEC sp_configure 'show advanced options', 1;
RECONFIGURE;

EXEC sp_configure 'external rest endpoint enabled', 1;
RECONFIGURE;
GO

USE [DP-800];
GO

ALTER DATABASE SCOPED CONFIGURATION
SET PREVIEW_FEATURES = ON;
GO

IF NOT EXISTS
(
    SELECT 1
    FROM sys.symmetric_keys
    WHERE name = N'##MS_DatabaseMasterKey##'
)
BEGIN
    CREATE MASTER KEY ENCRYPTION BY PASSWORD = 'DP-800 local AI lab master key password 2025!';
END;
GO

DECLARE @retval int;
DECLARE @response nvarchar(max);

EXEC @retval = sp_invoke_external_rest_endpoint
    @url = N'https://localhost:11434/api/tags',
    @method = N'GET',
    @timeout = 120,
    @response = @response OUTPUT;

SELECT
    @retval AS retval,
    @response AS raw_response;
GO
