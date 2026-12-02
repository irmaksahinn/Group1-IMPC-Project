
USE impc_database_dcdm_gr1;

CREATE TABLE IF NOT EXISTS go_annotation_raw (
    import_row_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    db VARCHAR(100),
    db_object_id VARCHAR(100),
    db_object_symbol VARCHAR(255),
    qualifier TEXT,
    go_id VARCHAR(30),
    db_reference TEXT,
    evidence_code VARCHAR(30),
    with_from TEXT,
    aspect VARCHAR(10),
    db_object_name TEXT,
    db_object_synonym TEXT,
    db_object_type VARCHAR(100),
    taxon TEXT,
    `date` VARCHAR(20),
    assigned_by VARCHAR(100),
    annotation_extension TEXT,
    gene_product_form_id TEXT
) ENGINE = InnoDB
DEFAULT CHARSET = utf8mb4 COLLATE = utf8mb4_bin;

CREATE TABLE IF NOT EXISTS go_annotation_staging (
    col1 TEXT,
    col2 TEXT,
    col3 TEXT,
    col4 TEXT,
    col5 TEXT,
    col6 TEXT,
    col7 TEXT,
    col8 TEXT,
    col9 TEXT,
    col10 TEXT,
    col11 TEXT,
    col12 TEXT,
    col13 TEXT,
    col14 TEXT,
    col15 TEXT,
    col16 TEXT,
    col17 TEXT,
    staging_row_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY
) ENGINE = InnoDB
DEFAULT CHARSET = utf8mb4 COLLATE = utf8mb4_bin;

SELECT COUNT(*) AS imported_rows
FROM go_annotation_staging;

SELECT
    COUNT(*) AS total_rows,
    SUM(db_object_id IS NULL) AS missing_object_ids,
    SUM(db_object_symbol IS NULL) AS missing_gene_symbols,
    SUM(go_id IS NULL) AS missing_go_ids,
    SUM(qualifier IS NULL) AS missing_qualifiers,
    SUM(evidence_code IS NULL) AS missing_evidence_codes,
    SUM(aspect IS NULL) AS missing_aspects,
    SUM(`date` IS NULL) AS missing_dates
FROM go_annotation_raw;

SELECT
    qualifier,
    COUNT(*) AS record_count
FROM go_annotation_raw
GROUP BY qualifier
ORDER BY record_count DESC
LIMIT 20;

SELECT
    COUNT(*) AS total_rows,
    SUM(with_from LIKE '%|%') AS with_from_lists,
    SUM(taxon LIKE '%|%') AS taxon_pairs,
    SUM(db_object_synonym LIKE '%|%') AS synonym_lists
FROM go_annotation_raw;

SELECT
    db_object_id,
    COUNT(DISTINCT db_object_symbol) AS symbol_count,
    COUNT(DISTINCT db_object_name) AS name_count,
    COUNT(DISTINCT db_object_type) AS type_count,
    COUNT(DISTINCT SUBSTRING_INDEX(taxon, '|', 1)) AS taxon_count
FROM go_annotation_raw
GROUP BY db_object_id
HAVING symbol_count > 1
    OR name_count > 1
    OR type_count > 1
    OR taxon_count > 1;

INSERT INTO go_gene_product (
    db_object_id,
    db,
    db_object_symbol,
    db_object_name,
    db_object_type,
    taxon_id
)
SELECT
    db_object_id,
    MAX(db),
    MAX(db_object_symbol),
    MAX(COALESCE(db_object_name, '')),
    MAX(db_object_type),
    MAX(SUBSTRING_INDEX(taxon, '|', 1))
FROM go_annotation_raw
GROUP BY db_object_id;

UPDATE go_gene_product p
JOIN gene g
    ON g.gene_symbol = p.db_object_symbol
SET p.gene_accession_id = g.gene_accession_id;

UPDATE go_gene_product p
JOIN gene g
    ON g.mgi_current_symbol = p.db_object_symbol
SET p.gene_accession_id = g.gene_accession_id
WHERE p.gene_accession_id IS NULL;

SELECT
    COUNT(*) AS gene_products,
    SUM(gene_accession_id IS NOT NULL) AS linked_to_gene
FROM go_gene_product;

INSERT INTO go_term (
    go_id,
    aspect
)
SELECT
    go_id,
    MAX(aspect)
FROM go_annotation_raw
GROUP BY go_id;

SELECT COUNT(*) AS total_go_terms
FROM go_term;

INSERT INTO go_annotation (
    annotation_id,
    db_object_id,
    go_id,
    relation,
    is_negated,
    db_reference,
    evidence_code,
    annotation_date,
    assigned_by,
    annotation_extension,
    gene_product_form_id
)
SELECT
    import_row_id,
    db_object_id,
    go_id,
    CASE
        WHEN qualifier LIKE 'NOT|%' THEN SUBSTRING(qualifier, 5)
        ELSE qualifier
    END,
    qualifier LIKE 'NOT|%',
    db_reference,
    evidence_code,
    STR_TO_DATE(`date`, '%Y%m%d'),
    NULLIF(assigned_by, ''),
    NULLIF(annotation_extension, ''),
    NULLIF(gene_product_form_id, '')
FROM go_annotation_raw;

SELECT COUNT(*) AS total_annotations
FROM go_annotation;

SELECT
    relation,
    is_negated,
    COUNT(*) AS record_count
FROM go_annotation
GROUP BY relation, is_negated
ORDER BY record_count DESC;

INSERT INTO go_with_from (
    annotation_id,
    with_from
)
SELECT DISTINCT
    r.import_row_id,
    TRIM(j.with_from_value)
FROM go_annotation_raw r
JOIN JSON_TABLE(
    CONCAT(
        '["',
        REPLACE(
            REPLACE(r.with_from, '"', '\\"'),
            '|',
            '","'
        ),
        '"]'
    ),
    '$[*]' COLUMNS (
        with_from_value VARCHAR(100) PATH '$'
    )
) AS j
WHERE r.with_from IS NOT NULL
    AND TRIM(j.with_from_value) <> '';

SELECT
    COUNT(*) AS total_with_from_records,
    COUNT(DISTINCT annotation_id) AS annotations_with_with_from
FROM go_with_from;

INSERT INTO go_taxon (
    annotation_id,
    taxon,
    is_interacting_taxon
)
SELECT DISTINCT
    r.import_row_id,
    TRIM(j.taxon_value),
    j.position > 1
FROM go_annotation_raw r
JOIN JSON_TABLE(
    CONCAT(
        '["',
        REPLACE(r.taxon, '|', '","'),
        '"]'
    ),
    '$[*]' COLUMNS (
        position FOR ORDINALITY,
        taxon_value VARCHAR(100) PATH '$'
    )
) AS j
WHERE r.taxon IS NOT NULL
    AND TRIM(j.taxon_value) <> '';

SELECT
    COUNT(*) AS total_taxon_records,
    COUNT(DISTINCT annotation_id) AS annotations_with_taxon,
    SUM(is_interacting_taxon) AS interacting_taxa
FROM go_taxon;

INSERT INTO go_synonym (
    db_object_id,
    synonym
)
SELECT DISTINCT
    r.db_object_id,
    TRIM(j.synonym_value)
FROM go_annotation_raw r
JOIN JSON_TABLE(
    CONCAT(
        '["',
        REPLACE(
            REPLACE(r.db_object_synonym, '"', '\\"'),
            '|',
            '","'
        ),
        '"]'
    ),
    '$[*]' COLUMNS (
        synonym_value VARCHAR(100) PATH '$'
    )
) AS j
WHERE r.db_object_synonym IS NOT NULL
    AND TRIM(j.synonym_value) <> '';

SELECT
    COUNT(*) AS total_synonyms,
    COUNT(DISTINCT db_object_id) AS products_with_synonyms
FROM go_synonym;

SELECT
    'go_with_from' AS child_table,
    COUNT(*) AS total_records,
    SUM(a.annotation_id IS NULL) AS orphan_records
FROM go_with_from w
LEFT JOIN go_annotation a
    ON w.annotation_id = a.annotation_id

UNION ALL

SELECT
    'go_taxon',
    COUNT(*),
    SUM(a.annotation_id IS NULL)
FROM go_taxon t
LEFT JOIN go_annotation a
    ON t.annotation_id = a.annotation_id

UNION ALL

SELECT
    'go_synonym',
    COUNT(*),
    SUM(p.db_object_id IS NULL)
FROM go_synonym s
LEFT JOIN go_gene_product p
    ON s.db_object_id = p.db_object_id;

SELECT 'go_term' AS table_name, COUNT(*) AS total_rows
FROM go_term

UNION ALL

SELECT 'go_annotation', COUNT(*)
FROM go_annotation

UNION ALL

SELECT 'go_gene_product', COUNT(*)
FROM go_gene_product

UNION ALL

SELECT 'go_with_from', COUNT(*)
FROM go_with_from

UNION ALL

SELECT 'go_taxon', COUNT(*)
FROM go_taxon

UNION ALL

SELECT 'go_synonym', COUNT(*)
FROM go_synonym;
