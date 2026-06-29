/*
Creates a small document chunk table, splits a demo text with AI_GENERATE_CHUNKS,
generates one embedding per chunk, and stores the results in SQL Server.

Run 02-embeddings.sql first.
*/

USE [DP-800];
GO

DROP TABLE IF EXISTS dbo.DocumentChunks;
GO

CREATE TABLE dbo.DocumentChunks
(
    chunk_id int IDENTITY(1,1) NOT NULL PRIMARY KEY,
    source_name nvarchar(200) NOT NULL,
    chunk_text nvarchar(max) NOT NULL,
    embedding vector(768) NOT NULL,
    created_at datetime2(0) NOT NULL
        CONSTRAINT DF_DocumentChunks_created_at DEFAULT SYSUTCDATETIME()
);
GO

DECLARE @document nvarchar(max) = N'
SQL Server 2025 adds native capabilities for working with vector data, making it possible to store embeddings directly in relational tables. This opens scenarios for semantic search, retrieval-augmented generation, and similarity analysis over text.

An embedding is a mathematical representation of content. When an embedding model processes a sentence, paragraph, or document, it returns a list of numbers that captures semantic relationships. Texts with similar meanings usually produce nearby vectors in vector space.

A typical workflow takes long documents, splits them into smaller chunks, generates embeddings for each chunk, and stores those results in a table. Later, when a user asks a question, an embedding is also generated for the question. The database compares the question vector against the stored vectors and returns the closest chunks.

Chunking is important because a full document may exceed the token limit of the embedding model. Even if the document fits, a single embedding for the whole document may mix too many unrelated topics. Smaller chunks usually preserve meaning better for retrieval.

SQL Server can participate in this workflow as both a vector repository and a query engine. Tables can store document identifiers, titles, sections, permissions, and the embedding itself. This makes it possible to combine relational filters with vector similarity.
';

INSERT INTO dbo.DocumentChunks(source_name, chunk_text, embedding)
SELECT
    N'dp-800-local-ai-demo' AS source_name,
    chunk AS chunk_text,
    AI_GENERATE_EMBEDDINGS
    (
        chunk USE MODEL OllamaNomicEmbeddings
    ) AS embedding
FROM AI_GENERATE_CHUNKS
(
    SOURCE = @document,
    CHUNK_TYPE = FIXED,
    CHUNK_SIZE = 300
);
GO

SELECT
    chunk_id,
    source_name,
    LEFT(chunk_text, 160) AS chunk_preview,
    created_at
FROM dbo.DocumentChunks
ORDER BY chunk_id;
GO
