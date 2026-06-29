/*
Creates a separate vector table, builds a DiskANN vector index, and compares
exact KNN search with ANN search.

DiskANN vector indexes require at least 100 rows with non-null vectors.
This script expands the 5 demo chunks into 100 lab rows for that reason.

Run 03-chunking-with-embeddings.sql first.
*/

USE [DP-800];
GO

ALTER DATABASE SCOPED CONFIGURATION
SET PREVIEW_FEATURES = ON;
GO

DROP TABLE IF EXISTS dbo.VectorDocuments;
GO

CREATE TABLE dbo.VectorDocuments
(
    document_id int IDENTITY(1,1) NOT NULL PRIMARY KEY,
    source_chunk_id int NOT NULL,
    title nvarchar(200) NOT NULL,
    content nvarchar(max) NOT NULL,
    embedding vector(768) NOT NULL
);
GO

INSERT INTO dbo.VectorDocuments(source_chunk_id, title, content, embedding)
SELECT
    c.chunk_id,
    CONCAT(N'Document chunk ', c.chunk_id, N' copy ', s.value),
    CONCAT(c.chunk_text, N' [lab copy ', s.value, N']'),
    c.embedding
FROM dbo.DocumentChunks AS c
CROSS JOIN GENERATE_SERIES(1, 20) AS s;
GO

CREATE VECTOR INDEX IX_VectorDocuments_Embedding_DiskANN
ON dbo.VectorDocuments(embedding)
WITH
(
    METRIC = 'cosine',
    TYPE = 'diskann'
);
GO

DECLARE @question nvarchar(max) = N'Why is chunking useful for embeddings?';
DECLARE @question_embedding vector(768);

SET @question_embedding = AI_GENERATE_EMBEDDINGS
(
    @question USE MODEL OllamaNomicEmbeddings
);

-- Exact KNN baseline.
SELECT TOP (3)
    document_id,
    title,
    content,
    VECTOR_DISTANCE('cosine', embedding, @question_embedding) AS cosine_distance
FROM dbo.VectorDocuments
ORDER BY cosine_distance;

-- ANN search using the DiskANN vector index.
SELECT
    v.document_id,
    v.title,
    v.content,
    s.distance
FROM VECTOR_SEARCH
(
    TABLE = dbo.VectorDocuments AS v,
    COLUMN = embedding,
    SIMILAR_TO = @question_embedding,
    METRIC = 'cosine',
    TOP_N = 3
) AS s
ORDER BY s.distance;
GO
