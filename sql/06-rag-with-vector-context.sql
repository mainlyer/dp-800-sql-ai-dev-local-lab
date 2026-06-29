/*
Runs a simple local RAG flow:
1. Generate an embedding for the user question.
2. Retrieve the closest chunks from dbo.DocumentChunks.
3. Build a grounded prompt with those chunks as context.
4. Call Ollama's completions endpoint through sp_invoke_external_rest_endpoint.

Run 03-chunking-with-embeddings.sql first.
*/

USE [DP-800];
GO

DECLARE @question nvarchar(max) = N'How does SQL Server 2025 use embeddings for semantic search?';
DECLARE @question_embedding vector(768);

SET @question_embedding = AI_GENERATE_EMBEDDINGS
(
    @question USE MODEL OllamaNomicEmbeddings
);

DECLARE @retrieved_chunks table
(
    rank_id int IDENTITY(1,1) NOT NULL,
    chunk_id int NOT NULL,
    source_name nvarchar(200) NOT NULL,
    chunk_text nvarchar(max) NOT NULL,
    cosine_distance float NOT NULL
);

INSERT INTO @retrieved_chunks(chunk_id, source_name, chunk_text, cosine_distance)
SELECT TOP (3)
    chunk_id,
    source_name,
    chunk_text,
    VECTOR_DISTANCE('cosine', embedding, @question_embedding) AS cosine_distance
FROM dbo.DocumentChunks
ORDER BY cosine_distance;

DECLARE @context nvarchar(max);

SELECT @context =
    STRING_AGG
    (
        CAST
        (
            CONCAT
            (
                N'[chunk_id=', chunk_id,
                N', source=', source_name,
                N', distance=', CONVERT(nvarchar(32), CONVERT(decimal(18, 6), cosine_distance)),
                N']',
                CHAR(13), CHAR(10),
                chunk_text
            ) AS nvarchar(max)
        ),
        CONCAT(CHAR(13), CHAR(10), CHAR(13), CHAR(10))
    )
    WITHIN GROUP (ORDER BY cosine_distance)
FROM @retrieved_chunks;

DECLARE @prompt nvarchar(max) = CONCAT
(
    N'You are answering a question using only the context provided below.',
    CHAR(13), CHAR(10),
    N'If the context is not enough, say that the context does not contain enough information.',
    CHAR(13), CHAR(10), CHAR(13), CHAR(10),
    N'Context:',
    CHAR(13), CHAR(10),
    @context,
    CHAR(13), CHAR(10), CHAR(13), CHAR(10),
    N'Question: ',
    @question,
    CHAR(13), CHAR(10),
    N'Answer in 3 concise bullet points.'
);

DECLARE @payload nvarchar(max) = CONCAT
(
    N'{',
    N'"model":"gemma3:1b",',
    N'"prompt":"', STRING_ESCAPE(@prompt, 'json'), N'",',
    N'"max_tokens":500,',
    N'"temperature":0.2',
    N'}'
);

DECLARE @retval int;
DECLARE @response nvarchar(max);

EXEC @retval = sp_invoke_external_rest_endpoint
    @url = N'https://localhost:11434/v1/completions',
    @method = N'POST',
    @headers = N'{"Content-Type": "application/json"}',
    @payload = @payload,
    @timeout = 180,
    @response = @response OUTPUT;

SELECT
    rank_id,
    chunk_id,
    source_name,
    cosine_distance,
    chunk_text
FROM @retrieved_chunks
ORDER BY rank_id;

SELECT
    @retval AS retval,
    @response AS raw_response;

SELECT JSON_VALUE(@response, '$.result.choices[0].text') AS grounded_answer;
GO
