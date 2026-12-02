
USE impc_database_dcdm_gr1;

CREATE TABLE IF NOT EXISTS analysis_raw (
    import_row_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    analysis_id VARCHAR(50),
    gene_accession_id VARCHAR(50),
    gene_symbol VARCHAR(100),
    allele_symbol VARCHAR(255),
    strain_name VARCHAR(100),
    parameter_id VARCHAR(50),
    pvalue VARCHAR(50),
    parameter_name TEXT,
    mouse_life_stage VARCHAR(100),
    lacz_blood VARCHAR(100),
    lacz_brain VARCHAR(100),
    lacz_colon VARCHAR(100),
    lacz_eye VARCHAR(100),
    lacz_heart VARCHAR(100),
    lacz_kidney VARCHAR(100),
    lacz_liver VARCHAR(100),
    lacz_lung VARCHAR(100),
    lacz_skeletal_muscle VARCHAR(100),
    lacz_skin VARCHAR(100),
    lacz_vascular_system VARCHAR(100),
    source_file VARCHAR(255)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

DESCRIBE analysis_raw;

SELECT COUNT(*) AS imported_rows
FROM analysis_raw;

UPDATE analysis_raw
SET
    analysis_id = NULLIF(TRIM(analysis_id), ''),
    gene_accession_id = NULLIF(TRIM(gene_accession_id), ''),
    gene_symbol = NULLIF(TRIM(gene_symbol), ''),
    allele_symbol = NULLIF(TRIM(allele_symbol), ''),
    strain_name = NULLIF(TRIM(strain_name), ''),
    parameter_id = NULLIF(TRIM(parameter_id), ''),
    pvalue = NULLIF(TRIM(pvalue), ''),
    parameter_name = NULLIF(TRIM(parameter_name), ''),
    mouse_life_stage = NULLIF(TRIM(mouse_life_stage), ''),
    lacz_blood = NULLIF(TRIM(lacz_blood), ''),
    lacz_brain = NULLIF(TRIM(lacz_brain), ''),
    lacz_colon = NULLIF(TRIM(lacz_colon), ''),
    lacz_eye = NULLIF(TRIM(lacz_eye), ''),
    lacz_heart = NULLIF(TRIM(lacz_heart), ''),
    lacz_kidney = NULLIF(TRIM(lacz_kidney), ''),
    lacz_liver = NULLIF(TRIM(lacz_liver), ''),
    lacz_lung = NULLIF(TRIM(lacz_lung), ''),
    lacz_skeletal_muscle = NULLIF(TRIM(lacz_skeletal_muscle), ''),
    lacz_skin = NULLIF(TRIM(lacz_skin), ''),
    lacz_vascular_system = NULLIF(TRIM(lacz_vascular_system), ''),
    source_file = NULLIF(TRIM(source_file), '')
WHERE
    NOT (analysis_id <=> NULLIF(TRIM(analysis_id), ''))
    OR NOT (gene_accession_id <=> NULLIF(TRIM(gene_accession_id), ''))
    OR NOT (gene_symbol <=> NULLIF(TRIM(gene_symbol), ''))
    OR NOT (allele_symbol <=> NULLIF(TRIM(allele_symbol), ''))
    OR NOT (strain_name <=> NULLIF(TRIM(strain_name), ''))
    OR NOT (parameter_id <=> NULLIF(TRIM(parameter_id), ''))
    OR NOT (pvalue <=> NULLIF(TRIM(pvalue), ''))
    OR NOT (parameter_name <=> NULLIF(TRIM(parameter_name), ''))
    OR NOT (mouse_life_stage <=> NULLIF(TRIM(mouse_life_stage), ''))
    OR NOT (lacz_blood <=> NULLIF(TRIM(lacz_blood), ''))
    OR NOT (lacz_brain <=> NULLIF(TRIM(lacz_brain), ''))
    OR NOT (lacz_colon <=> NULLIF(TRIM(lacz_colon), ''))
    OR NOT (lacz_eye <=> NULLIF(TRIM(lacz_eye), ''))
    OR NOT (lacz_heart <=> NULLIF(TRIM(lacz_heart), ''))
    OR NOT (lacz_kidney <=> NULLIF(TRIM(lacz_kidney), ''))
    OR NOT (lacz_liver <=> NULLIF(TRIM(lacz_liver), ''))
    OR NOT (lacz_lung <=> NULLIF(TRIM(lacz_lung), ''))
    OR NOT (lacz_skeletal_muscle <=> NULLIF(TRIM(lacz_skeletal_muscle), ''))
    OR NOT (lacz_skin <=> NULLIF(TRIM(lacz_skin), ''))
    OR NOT (lacz_vascular_system <=> NULLIF(TRIM(lacz_vascular_system), ''))
    OR NOT (source_file <=> NULLIF(TRIM(source_file), ''));

SELECT
    COUNT(*) AS total_rows,
    SUM(analysis_id IS NULL) AS missing_analysis_ids,
    SUM(gene_accession_id IS NULL) AS missing_gene_ids,
    SUM(gene_symbol IS NULL) AS missing_gene_symbols,
    SUM(strain_name IS NULL) AS missing_strain_names,
    SUM(source_file IS NULL) AS missing_source_files,
    SUM(parameter_id IS NULL) AS missing_parameter_ids,
    SUM(pvalue IS NULL) AS missing_pvalues
FROM analysis_raw;

SELECT
    COUNT(*) AS missing_parameter_ids,
    SUM(parameter_name IS NULL) AS also_missing_parameter_names,
    SUM(parameter_name IS NOT NULL) AS parameter_name_present
FROM analysis_raw
WHERE parameter_id IS NULL;

SELECT
    mouse_life_stage,
    COUNT(*) AS missing_pvalue_records
FROM analysis_raw
WHERE pvalue IS NULL
GROUP BY mouse_life_stage
ORDER BY missing_pvalue_records DESC;

SELECT
    COUNT(*) AS nonblank_pvalues,
    SUM(
        CASE
            WHEN pvalue REGEXP '^[0-9]+(\\.[0-9]+)?([eE][+-]?[0-9]+)?$'
            THEN 0
            ELSE 1
        END
    ) AS invalid_pvalues
FROM analysis_raw
WHERE pvalue IS NOT NULL;

SELECT
    gene_accession_id,
    COUNT(DISTINCT gene_symbol) AS symbols
FROM analysis_raw
GROUP BY gene_accession_id
HAVING COUNT(DISTINCT gene_symbol) > 1;

SELECT
    COUNT(*) AS total_rows,
    COUNT(DISTINCT analysis_id) AS distinct_analysis_ids
FROM analysis_raw;

SELECT
    SUM(CHAR_LENGTH(analysis_id) > 12) AS analysis_ids_over_12_chars,
    SUM(CHAR_LENGTH(gene_accession_id) > 11) AS gene_ids_over_11_chars,
    SUM(CHAR_LENGTH(parameter_id) > 25) AS parameter_ids_over_25_chars,
    SUM(CHAR_LENGTH(source_file) > 30) AS source_files_over_30_chars
FROM analysis_raw;

SELECT
    parameter_id,
    MAX(CHAR_LENGTH(parameter_name)) AS longest_parameter_name
FROM analysis_raw
WHERE parameter_id IS NOT NULL
GROUP BY parameter_id
HAVING MAX(CHAR_LENGTH(parameter_name)) > 200;


INSERT INTO gene (
    gene_accession_id,
    gene_symbol,
    mgi_current_symbol
)
SELECT
    gene_accession_id,
    MAX(gene_symbol),
    MAX(gene_symbol)
FROM analysis_raw
WHERE gene_accession_id IS NOT NULL
GROUP BY gene_accession_id;

INSERT INTO allele (
    allele_symbol,
    gene_accession_id
)
SELECT DISTINCT
    allele_symbol,
    gene_accession_id
FROM analysis_raw
WHERE allele_symbol IS NOT NULL;

INSERT INTO strain (strain_name) VALUES
('C57BL/6N'),
('C57BL/6NCrl'),
('C57BL/6NJ'),
('C57BL/6NTac'),
('C57BL/6NTacDen'),
('C57BL/6Dnk'),
('C57BL/6JTyr;C57BL/6N'),
('C57BL/6Brd-Tyr<c-Brd>'),
('B6Brd;B6Dnk;B6N-Tyr<c-Brd>');

INSERT INTO life_stage (life_stage_name, is_embryonic, stage_order) VALUES
('E9.5', TRUE, 1),
('E12.5', TRUE, 2),
('E15.5', TRUE, 3),
('E18.5', TRUE, 4),
('Early adult', FALSE, 5),
('Middle aged adult', FALSE, 6),
('Late adult', FALSE, 7);

INSERT INTO tissue (tissue_name) VALUES
('blood'),
('brain'),
('colon'),
('eye'),
('heart'),
('kidney'),
('liver'),
('lung'),
('skeletal_muscle'),
('skin'),
('vascular_system');

INSERT INTO lacz_status (lacz_status_name) VALUES
('expression'),
('no expression'),
('ambiguous'),
('imageOnly'),
('tissue not available'),
('No data');

SELECT DISTINCT strain_name
FROM analysis_raw
WHERE strain_name NOT IN (SELECT strain_name FROM strain);

SELECT DISTINCT mouse_life_stage
FROM analysis_raw
WHERE mouse_life_stage IS NOT NULL
AND mouse_life_stage NOT IN (SELECT life_stage_name FROM life_stage);

SELECT DISTINCT lacz_status
FROM (
    SELECT lacz_blood AS lacz_status FROM analysis_raw
    UNION
    SELECT lacz_brain FROM analysis_raw
    UNION
    SELECT lacz_colon FROM analysis_raw
    UNION
    SELECT lacz_eye FROM analysis_raw
    UNION
    SELECT lacz_heart FROM analysis_raw
    UNION
    SELECT lacz_kidney FROM analysis_raw
    UNION
    SELECT lacz_liver FROM analysis_raw
    UNION
    SELECT lacz_lung FROM analysis_raw
    UNION
    SELECT lacz_skeletal_muscle FROM analysis_raw
    UNION
    SELECT lacz_skin FROM analysis_raw
    UNION
    SELECT lacz_vascular_system FROM analysis_raw
) AS statuses
WHERE lacz_status IS NOT NULL
AND lacz_status NOT IN (SELECT lacz_status_name FROM lacz_status);

INSERT INTO parameter (
    parameter_id,
    parameter_name
)
SELECT
    ar.parameter_id,
    MAX(ar.parameter_name)
FROM analysis_raw ar
WHERE ar.parameter_id IS NOT NULL
AND ar.parameter_id NOT IN (SELECT parameter_id FROM parameter)
AND ar.parameter_name IS NOT NULL
GROUP BY ar.parameter_id;

UPDATE parameter p
JOIN impc_procedure ip
ON ip.procedure_code =
    SUBSTRING_INDEX(SUBSTRING_INDEX(p.parameter_id, '_', 2), '_', -1)
SET
    p.procedure_id = ip.procedure_id,
    p.procedure_inferred = TRUE
WHERE p.procedure_id IS NULL;

SELECT
    COUNT(*) AS total_parameters,
    SUM(in_reference_file) AS from_reference_file,
    SUM(procedure_inferred) AS procedure_inferred,
    SUM(procedure_id IS NULL) AS no_procedure
FROM parameter;

INSERT INTO analysis (
    analysis_id,
    gene_accession_id,
    allele_id,
    strain_id,
    parameter_id,
    life_stage_id,
    pvalue,
    source_file
)
SELECT
    ar.analysis_id,
    ar.gene_accession_id,
    a.allele_id,
    s.strain_id,
    ar.parameter_id,
    ls.life_stage_id,
    CAST(ar.pvalue AS DOUBLE),
    ar.source_file
FROM analysis_raw ar
LEFT JOIN allele a
    ON a.allele_symbol = ar.allele_symbol
    AND a.gene_accession_id = ar.gene_accession_id
JOIN strain s
    ON s.strain_name = ar.strain_name
LEFT JOIN life_stage ls
    ON ls.life_stage_name = ar.mouse_life_stage;

INSERT INTO lacz_expression (
    analysis_id,
    tissue_id,
    lacz_status_id
)
SELECT
    x.analysis_id,
    t.tissue_id,
    st.lacz_status_id
FROM (
    SELECT analysis_id, 'blood' AS tissue, lacz_blood AS status FROM analysis_raw
    UNION ALL
    SELECT analysis_id, 'brain', lacz_brain FROM analysis_raw
    UNION ALL
    SELECT analysis_id, 'colon', lacz_colon FROM analysis_raw
    UNION ALL
    SELECT analysis_id, 'eye', lacz_eye FROM analysis_raw
    UNION ALL
    SELECT analysis_id, 'heart', lacz_heart FROM analysis_raw
    UNION ALL
    SELECT analysis_id, 'kidney', lacz_kidney FROM analysis_raw
    UNION ALL
    SELECT analysis_id, 'liver', lacz_liver FROM analysis_raw
    UNION ALL
    SELECT analysis_id, 'lung', lacz_lung FROM analysis_raw
    UNION ALL
    SELECT analysis_id, 'skeletal_muscle', lacz_skeletal_muscle FROM analysis_raw
    UNION ALL
    SELECT analysis_id, 'skin', lacz_skin FROM analysis_raw
    UNION ALL
    SELECT analysis_id, 'vascular_system', lacz_vascular_system FROM analysis_raw
) x
JOIN tissue t
    ON t.tissue_name = x.tissue
JOIN lacz_status st
    ON st.lacz_status_name = x.status;

SELECT
    COUNT(*) AS total_analysis_records,
    COUNT(DISTINCT analysis_id) AS distinct_analysis_ids,
    SUM(pvalue IS NULL) AS missing_pvalues,
    SUM(parameter_id IS NOT NULL) AS linked_parameters,
    SUM(parameter_id IS NULL) AS no_parameter_id,
    SUM(allele_id IS NOT NULL) AS linked_alleles,
    SUM(life_stage_id IS NOT NULL) AS linked_life_stages
FROM analysis;

SELECT COUNT(*) AS lacz_rows
FROM lacz_expression;
