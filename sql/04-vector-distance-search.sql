/*
Runs exact KNN-style semantic search over dbo.DocumentChunks with
VECTOR_DISTANCE.

Run 03-chunking-with-embeddings.sql first.
*/

USE [DP-800];
GO

DECLARE @question nvarchar(max) = N'How can SQL Server search text by meaning?';
DECLARE @question_embedding vector(768);

SET @question_embedding = AI_GENERATE_EMBEDDINGS
(
    @question USE MODEL OllamaNomicEmbeddings
);

SELECT TOP (3)
    chunk_id,
    source_name,
    chunk_text,
    VECTOR_DISTANCE('cosine', embedding, @question_embedding) AS cosine_distance
FROM dbo.DocumentChunks
ORDER BY cosine_distance;
GO
