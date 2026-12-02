
USE impc_database_dcdm_gr1;

CREATE TABLE IF NOT EXISTS group1_query_genes_raw (
    import_row_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    gene_symbol VARCHAR(100)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

SELECT COUNT(*) AS imported_rows
FROM group1_query_genes_raw;

SELECT
    COUNT(*) AS total_genes,
    COUNT(DISTINCT gene_symbol) AS distinct_genes
FROM group1_query_genes_raw;

SELECT
    q.gene_symbol,
    g.gene_accession_id
FROM group1_query_genes_raw q
LEFT JOIN gene g
    ON g.gene_symbol = TRIM(q.gene_symbol)
ORDER BY q.gene_symbol;

INSERT INTO collaborator_gene (
    gene_accession_id
)
SELECT DISTINCT
    g.gene_accession_id
FROM group1_query_genes_raw q
JOIN gene g
    ON g.gene_symbol = TRIM(q.gene_symbol)
WHERE NOT EXISTS (
    SELECT 1
    FROM collaborator_gene cg
    WHERE cg.gene_accession_id = g.gene_accession_id
);

SELECT
    (SELECT COUNT(*) FROM group1_query_genes_raw) AS query_gene_rows,
    (SELECT COUNT(*) FROM collaborator_gene) AS collaborator_gene_rows;
