/*
Calls Ollama's OpenAI-compatible completions endpoint through SQL Server.
*/

USE [DP-800];
GO

DECLARE @retval int;
DECLARE @response nvarchar(max);

DECLARE @payload nvarchar(max) = N'
{
  "model": "gemma3:1b",
  "prompt": "What is your name?",
  "max_tokens": 500,
  "temperature": 0.2
}';

EXEC @retval = sp_invoke_external_rest_endpoint
    @url = N'https://localhost:11434/v1/completions',
    @method = N'POST',
    @headers = N'{"Content-Type": "application/json"}',
    @payload = @payload,
    @timeout = 120,
    @response = @response OUTPUT;

SELECT
    @retval AS retval,
    @response AS raw_response;

SELECT JSON_VALUE(@response, '$.result.choices[0].text') AS completion;
GO
