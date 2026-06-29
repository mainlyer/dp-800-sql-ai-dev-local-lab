/*
Registers Ollama as a SQL Server external embeddings model and generates a
single embedding.
*/

USE [DP-800];
GO

IF EXISTS
(
    SELECT 1
    FROM sys.external_models
    WHERE name = N'OllamaNomicEmbeddings'
)
BEGIN
    DROP EXTERNAL MODEL OllamaNomicEmbeddings;
END;
GO

CREATE EXTERNAL MODEL OllamaNomicEmbeddings
WITH (
    LOCATION = 'https://localhost:11434/api/embed',
    API_FORMAT = 'Ollama',
    MODEL_TYPE = EMBEDDINGS,
    MODEL = 'nomic-embed-text'
);
GO

SELECT AI_GENERATE_EMBEDDINGS
(
    N'SQL Server 2025 supports vector search'
    USE MODEL OllamaNomicEmbeddings
) AS embedding;
GO
