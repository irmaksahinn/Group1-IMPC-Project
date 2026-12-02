
USE impc_database_dcdm_gr1;

CREATE TABLE IF NOT EXISTS disease_information_raw (
    import_row_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    human_gene_symbol VARCHAR(100),
    human_gene_name VARCHAR(500),
    hgnc_id VARCHAR(50),
    disease_term_name VARCHAR(500),
    disease_term_id VARCHAR(50),
    mouse_genotype_ids TEXT,
    mouse_gene_symbol VARCHAR(100),
    mgi_mouse_gene_id VARCHAR(50)
) ENGINE=InnoDB
DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

DESCRIBE disease_information_raw;

SELECT COUNT(*) AS current_rows
FROM disease_information_raw;

SELECT COUNT(*) AS imported_rows
FROM disease_information_raw;

SELECT *
FROM disease_information_raw
ORDER BY import_row_id
LIMIT 5;

SELECT *
FROM disease_information_raw
ORDER BY import_row_id DESC
LIMIT 5;

UPDATE disease_information_raw
SET
    human_gene_symbol = NULLIF(TRIM(human_gene_symbol), ''),
    human_gene_name = NULLIF(TRIM(human_gene_name), ''),
    hgnc_id = NULLIF(TRIM(hgnc_id), ''),
    disease_term_name = NULLIF(TRIM(disease_term_name), ''),
    disease_term_id = NULLIF(TRIM(disease_term_id), ''),
    mouse_genotype_ids = NULLIF(TRIM(mouse_genotype_ids), ''),
    mouse_gene_symbol = NULLIF(TRIM(mouse_gene_symbol), ''),
    mgi_mouse_gene_id = NULLIF(TRIM(mgi_mouse_gene_id), '');

SELECT
    COUNT(DISTINCT hgnc_id) AS distinct_human_genes,
    COUNT(DISTINCT disease_term_id) AS distinct_diseases
FROM disease_information_raw;

SELECT
    COUNT(*) AS total_rows,
    SUM(hgnc_id IS NULL) AS missing_hgnc_ids,
    SUM(disease_term_id IS NULL) AS missing_disease_ids,
    SUM(human_gene_symbol IS NULL) AS missing_human_gene_symbols,
    SUM(human_gene_name IS NULL) AS missing_human_gene_names,
    SUM(disease_term_name IS NULL) AS missing_disease_names,
    SUM(mgi_mouse_gene_id IS NULL) AS missing_mouse_gene_ids,
    SUM(mouse_gene_symbol IS NULL) AS missing_mouse_gene_symbols
FROM disease_information_raw;

SELECT
    hgnc_id,
    COUNT(DISTINCT mgi_mouse_gene_id) AS mouse_genes
FROM disease_information_raw
WHERE hgnc_id IS NOT NULL
GROUP BY hgnc_id
HAVING COUNT(DISTINCT mgi_mouse_gene_id) > 1;

SELECT
    mgi_mouse_gene_id,
    COUNT(DISTINCT mouse_gene_symbol) AS mouse_symbols,
    GROUP_CONCAT(DISTINCT mouse_gene_symbol) AS symbols
FROM disease_information_raw
WHERE mgi_mouse_gene_id IS NOT NULL
GROUP BY mgi_mouse_gene_id
HAVING COUNT(DISTINCT mouse_gene_symbol) > 1;

SELECT
    SUM(CHAR_LENGTH(mgi_mouse_gene_id) > 11) AS mouse_gene_ids_over_11_chars,
    SUM(CHAR_LENGTH(mouse_gene_symbol) > 30) AS mouse_symbols_over_30_chars,
    SUM(CHAR_LENGTH(human_gene_symbol) > 100) AS human_symbols_over_100_chars,
    SUM(CHAR_LENGTH(hgnc_id) > 50) AS hgnc_ids_over_50_chars,
    SUM(CHAR_LENGTH(disease_term_id) > 50) AS disease_ids_over_50_chars
FROM disease_information_raw;

SELECT
    hgnc_id,
    COUNT(DISTINCT human_gene_symbol) AS symbols,
    COUNT(DISTINCT human_gene_name) AS names
FROM disease_information_raw
WHERE hgnc_id IS NOT NULL
GROUP BY hgnc_id
HAVING COUNT(DISTINCT human_gene_symbol) > 1
    OR COUNT(DISTINCT human_gene_name) > 1;

INSERT INTO gene (
    gene_accession_id,
    gene_symbol,
    mgi_current_symbol
)
SELECT
    d.mgi_mouse_gene_id,
    MAX(d.mouse_gene_symbol),
    MAX(d.mouse_gene_symbol)
FROM disease_information_raw d
WHERE d.mgi_mouse_gene_id IS NOT NULL
    AND d.mouse_gene_symbol IS NOT NULL
    AND NOT EXISTS (
        SELECT 1
        FROM gene g
        WHERE g.gene_accession_id = d.mgi_mouse_gene_id
    )
GROUP BY d.mgi_mouse_gene_id;

UPDATE gene g
JOIN (
    SELECT
        mgi_mouse_gene_id,
        MAX(mouse_gene_symbol) AS mouse_gene_symbol
    FROM disease_information_raw
    WHERE mgi_mouse_gene_id IS NOT NULL
      AND mouse_gene_symbol IS NOT NULL
    GROUP BY mgi_mouse_gene_id
) d
    ON d.mgi_mouse_gene_id = g.gene_accession_id
SET g.mgi_current_symbol = d.mouse_gene_symbol
WHERE g.mgi_current_symbol <> d.mouse_gene_symbol;

SELECT
    COUNT(*) AS total_genes,
    SUM(mgi_current_symbol IS NOT NULL) AS genes_with_mgi_symbols,
    SUM(gene_symbol <> mgi_current_symbol) AS genes_with_different_mgi_symbol
FROM gene;

INSERT INTO human_gene (
    hgnc_id,
    human_gene_symbol,
    human_gene_name,
    gene_accession_id
)
SELECT
    hgnc_id,
    MAX(human_gene_symbol),
    MAX(human_gene_name),
    MAX(mgi_mouse_gene_id)
FROM disease_information_raw
WHERE hgnc_id IS NOT NULL
GROUP BY hgnc_id;

SELECT COUNT(*) AS total_human_genes
FROM human_gene;


INSERT INTO disease (
    do_term_name,
    do_id
)
SELECT
    MAX(disease_term_name),
    disease_term_id
FROM disease_information_raw
WHERE disease_term_id IS NOT NULL
GROUP BY disease_term_id;


SELECT COUNT(*) AS total_diseases
FROM disease;


INSERT INTO human_gene_disease (
    hgnc_id,
    do_id
)
SELECT DISTINCT
    hg.hgnc_id,
    d.do_id
FROM disease_information_raw r
JOIN human_gene hg
    ON r.hgnc_id = hg.hgnc_id
JOIN disease d
    ON r.disease_term_id = d.do_id;


SELECT COUNT(*) AS total_associations
FROM human_gene_disease;

SELECT
    COUNT(*) AS total_associations,
    SUM(mouse_genotype_ids IS NULL) AS without_genotype_ids,
    SUM(mouse_genotype_ids IS NOT NULL) AS with_genotype_ids
FROM disease_information_raw;


INSERT INTO mouse_disease_model (
    do_id,
    gene_accession_id,
    mgi_genotype_id
)
SELECT DISTINCT
    d.do_id,
    hg.gene_accession_id,
    TRIM(j.genotype_id)
FROM disease_information_raw r
JOIN human_gene hg
    ON r.hgnc_id = hg.hgnc_id
JOIN disease d
    ON r.disease_term_id = d.do_id
JOIN JSON_TABLE(
    CONCAT(
        '["',
        REPLACE(
            REPLACE(r.mouse_genotype_ids, '"', '\\\\"'),
            '|',
            '","'
        ),
        '"]'
    ),
    '$[*]' COLUMNS (
        genotype_id VARCHAR(100) PATH '$'
    )
) AS j
WHERE r.mouse_genotype_ids IS NOT NULL
    AND TRIM(j.genotype_id) <> '';

SELECT COUNT(*) AS total_mouse_models
FROM mouse_disease_model;


SELECT
    COUNT(*) AS total_models,
    COUNT(DISTINCT CONCAT(do_id, '|', gene_accession_id)) AS linked_gene_disease_pairs
FROM mouse_disease_model;


SELECT
    COUNT(DISTINCT r.mgi_mouse_gene_id) AS mouse_genes_without_link
FROM disease_information_raw r
WHERE r.mgi_mouse_gene_id IS NOT NULL
AND NOT EXISTS (
    SELECT 1
    FROM human_gene hg
    WHERE hg.gene_accession_id = r.mgi_mouse_gene_id
);
