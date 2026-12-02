
USE impc_database_dcdm_gr1;

SELECT 'analysis' AS table_name, COUNT(*) AS row_count FROM analysis
UNION ALL SELECT 'lacz_expression', COUNT(*) FROM lacz_expression
UNION ALL SELECT 'gene', COUNT(*) FROM gene
UNION ALL SELECT 'allele', COUNT(*) FROM allele
UNION ALL SELECT 'strain', COUNT(*) FROM strain
UNION ALL SELECT 'life_stage', COUNT(*) FROM life_stage
UNION ALL SELECT 'tissue', COUNT(*) FROM tissue
UNION ALL SELECT 'lacz_status', COUNT(*) FROM lacz_status
UNION ALL SELECT 'parameter', COUNT(*) FROM parameter
UNION ALL SELECT 'parameter_version', COUNT(*) FROM parameter_version
UNION ALL SELECT 'impc_procedure', COUNT(*) FROM impc_procedure
UNION ALL SELECT 'procedure_description', COUNT(*) FROM procedure_description
UNION ALL SELECT 'parameter_group', COUNT(*) FROM parameter_group
UNION ALL SELECT 'parameter_group_member', COUNT(*) FROM parameter_group_member
UNION ALL SELECT 'human_gene', COUNT(*) FROM human_gene
UNION ALL SELECT 'disease', COUNT(*) FROM disease
UNION ALL SELECT 'human_gene_disease', COUNT(*) FROM human_gene_disease
UNION ALL SELECT 'mouse_disease_model', COUNT(*) FROM mouse_disease_model
UNION ALL SELECT 'go_gene_product', COUNT(*) FROM go_gene_product
UNION ALL SELECT 'go_term', COUNT(*) FROM go_term
UNION ALL SELECT 'go_annotation', COUNT(*) FROM go_annotation
UNION ALL SELECT 'go_with_from', COUNT(*) FROM go_with_from
UNION ALL SELECT 'go_taxon', COUNT(*) FROM go_taxon
UNION ALL SELECT 'go_synonym', COUNT(*) FROM go_synonym
UNION ALL SELECT 'unresolved_value', COUNT(*) FROM unresolved_value
UNION ALL SELECT 'collaborator_gene', COUNT(*) FROM collaborator_gene
ORDER BY table_name;

SELECT
    'cleaned file' AS source,
    COUNT(*) AS analyses,
    SUM(allele_symbol IS NOT NULL) AS with_allele,
    SUM(mouse_life_stage IS NOT NULL) AS with_life_stage,
    SUM(parameter_id IS NOT NULL) AS with_parameter_id,
    SUM(pvalue IS NOT NULL) AS with_pvalue
FROM analysis_raw
UNION ALL
SELECT
    'database',
    COUNT(*),
    SUM(allele_id IS NOT NULL),
    SUM(life_stage_id IS NOT NULL),
    SUM(parameter_id IS NOT NULL),
    SUM(pvalue IS NOT NULL)
FROM analysis;

SELECT
    (SELECT COUNT(lacz_blood) + COUNT(lacz_brain) + COUNT(lacz_colon)
        + COUNT(lacz_eye) + COUNT(lacz_heart) + COUNT(lacz_kidney)
        + COUNT(lacz_liver) + COUNT(lacz_lung) + COUNT(lacz_skeletal_muscle)
        + COUNT(lacz_skin) + COUNT(lacz_vascular_system)
     FROM analysis_raw) AS lacz_in_file,
    (SELECT COUNT(*) FROM lacz_expression) AS lacz_in_database;

SELECT
    COUNT(*) AS total_records,
    SUM(pvalue IS NULL) AS missing_pvalues,
    SUM(pvalue = 0) AS zero_pvalues,
    MIN(NULLIF(pvalue, 0)) AS smallest_nonzero_pvalue,
    MAX(pvalue) AS maximum_pvalue,
    SUM(pvalue < 0 OR pvalue > 1) AS invalid_pvalues
FROM analysis;

SELECT
    SUM(CAST(pvalue AS DOUBLE) = 0) AS zero_pvalues_in_file
FROM analysis_raw
WHERE pvalue IS NOT NULL;

SELECT
    COUNT(*) AS total_mouse_models,
    SUM(d.do_id IS NULL) AS models_without_disease,
    SUM(g.gene_accession_id IS NULL) AS models_without_gene
FROM mouse_disease_model mdm
LEFT JOIN disease d
    ON d.do_id = mdm.do_id
LEFT JOIN gene g
    ON g.gene_accession_id = mdm.gene_accession_id;

SELECT
    COUNT(*) AS disease_rows_not_stored
FROM disease_information_raw r
WHERE NOT EXISTS (
    SELECT 1
    FROM human_gene_disease hgd
    JOIN human_gene hg
        ON hg.hgnc_id = hgd.hgnc_id
    JOIN disease d
        ON d.do_id = hgd.do_id
    WHERE hg.hgnc_id = r.hgnc_id
      AND d.do_id = r.disease_term_id
);

SELECT
    COUNT(*) AS comment_rows
FROM disease_information_raw
WHERE human_gene_symbol LIKE '#%';

SELECT
    'go_with_from' AS child_table,
    COUNT(*) AS total_rows,
    SUM(ga.annotation_id IS NULL) AS orphaned_rows
FROM go_with_from gwf
LEFT JOIN go_annotation ga
    ON gwf.annotation_id = ga.annotation_id
UNION ALL
SELECT
    'go_taxon',
    COUNT(*),
    SUM(ga.annotation_id IS NULL)
FROM go_taxon gt
LEFT JOIN go_annotation ga
    ON gt.annotation_id = ga.annotation_id;

SELECT
    COUNT(*) AS unsplit_taxa
FROM go_taxon
WHERE taxon LIKE '%|%';

SELECT
    annotation_id,
    db_object_id,
    go_id,
    assigned_by
FROM go_annotation
WHERE assigned_by IS NULL;

SELECT
    COUNT(*) AS total_unresolved,
    SUM(a.analysis_id IS NULL) AS orphaned_records
FROM unresolved_value u
LEFT JOIN analysis a
    ON u.analysis_id = a.analysis_id;

SELECT
    (SELECT COUNT(*)
     FROM parameter_version
     WHERE version_name LIKE '%Ã%') AS double_encoded_names,
    (SELECT COUNT(*)
     FROM parameter_version
     WHERE INSTR(
         version_name,
         CONVERT(0xC2A0 USING utf8mb4) COLLATE utf8mb4_bin
     ) > 0) AS non_breaking_spaces,
    (SELECT COUNT(*)
     FROM parameter_version
     WHERE version_description = 'NA') AS na_descriptions,
    (SELECT COUNT(*)
     FROM procedure_description
     WHERE description LIKE '%&nbsp;%') AS html_spaces;

SELECT
    (SELECT COUNT(*)
     FROM allele a
     JOIN gene g
        ON g.gene_accession_id = a.gene_accession_id
     WHERE a.allele_symbol NOT LIKE CONCAT(g.gene_symbol, '<%>')
    ) AS allele_prefix_mismatch,
    (SELECT COUNT(DISTINCT parameter_id)
     FROM analysis
     WHERE CHAR_LENGTH(parameter_id) NOT BETWEEN 15 AND 20
    ) AS parameter_id_wrong_length;
