
USE impc_database_dcdm_gr1;

CREATE OR REPLACE VIEW v_analysis_full AS
SELECT
    a.analysis_id,
    g.gene_accession_id,
    g.gene_symbol,
    al.allele_symbol,
    a.parameter_id,
    p.parameter_name,
    ip.procedure_code,
    ip.procedure_name,
    p.procedure_inferred,
    s.strain_name,
    ls.life_stage_name,
    ls.is_embryonic,
    a.pvalue,
    CASE WHEN a.pvalue < 0.05 THEN 1 ELSE 0 END AS is_significant
FROM analysis a
JOIN gene g
    ON g.gene_accession_id = a.gene_accession_id
LEFT JOIN allele al
    ON al.allele_id = a.allele_id
LEFT JOIN parameter p
    ON p.parameter_id = a.parameter_id
LEFT JOIN impc_procedure ip
    ON ip.procedure_id = p.procedure_id
JOIN strain s
    ON s.strain_id = a.strain_id
LEFT JOIN life_stage ls
    ON ls.life_stage_id = a.life_stage_id;


CREATE OR REPLACE VIEW v_analysis_group AS
SELECT
    v.*,
    pg.group_name
FROM v_analysis_full v
JOIN parameter_group_member m
    ON m.parameter_id = v.parameter_id
JOIN parameter_group pg
    ON pg.group_id = m.group_id;


CREATE OR REPLACE VIEW v_gene_disease AS
SELECT
    g.gene_accession_id,
    g.gene_symbol,
    hg.hgnc_id,
    hg.human_gene_symbol,
    d.do_id,
    d.do_term_name,
    (
        SELECT COUNT(*)
        FROM mouse_disease_model mdm
        WHERE mdm.do_id = hgd.do_id
          AND mdm.gene_accession_id = g.gene_accession_id
    ) AS mouse_models
FROM gene g
JOIN human_gene hg
    ON hg.gene_accession_id = g.gene_accession_id
JOIN human_gene_disease hgd
    ON hgd.hgnc_id = hg.hgnc_id
JOIN disease d
    ON d.do_id = hgd.do_id;


CREATE OR REPLACE VIEW v_gene_go AS
SELECT
    gp.gene_accession_id,
    gp.db_object_symbol AS gene_symbol,
    gp.db_object_id,
    gp.db_object_name,
    ga.annotation_id,
    ga.go_id,
    gt.aspect,
    gt.go_term_name,
    ga.relation,
    ga.is_negated,
    ga.evidence_code,
    ga.db_reference,
    ga.annotation_date
FROM go_gene_product gp
JOIN go_annotation ga
    ON ga.db_object_id = gp.db_object_id
LEFT JOIN go_term gt
    ON gt.go_id = ga.go_id;


CREATE OR REPLACE VIEW v_lacz AS
SELECT
    a.analysis_id,
    g.gene_accession_id,
    g.gene_symbol,
    al.allele_symbol,
    t.tissue_name,
    st.lacz_status_name
FROM lacz_expression le
JOIN analysis a
    ON a.analysis_id = le.analysis_id
JOIN gene g
    ON g.gene_accession_id = a.gene_accession_id
LEFT JOIN allele al
    ON al.allele_id = a.allele_id
JOIN tissue t
    ON t.tissue_id = le.tissue_id
JOIN lacz_status st
    ON st.lacz_status_id = le.lacz_status_id;


SELECT
    g.gene_symbol,
    g.gene_accession_id,
    GROUP_CONCAT(DISTINCT al.allele_symbol) AS alleles,
    COUNT(DISTINCT a.analysis_id) AS analyses,
    COUNT(DISTINCT a.parameter_id) AS parameters_tested,
    COUNT(DISTINCT CASE
        WHEN a.pvalue < 0.05 THEN a.analysis_id
    END) AS significant
FROM collaborator_gene c
JOIN gene g
    ON g.gene_accession_id = c.gene_accession_id
JOIN analysis a
    ON a.gene_accession_id = g.gene_accession_id
LEFT JOIN allele al
    ON al.allele_id = a.allele_id
GROUP BY
    g.gene_symbol,
    g.gene_accession_id
ORDER BY significant DESC;


SELECT
    v.gene_symbol,
    v.parameter_id,
    v.parameter_name,
    v.procedure_name,
    v.life_stage_name,
    v.pvalue
FROM v_analysis_full v
JOIN collaborator_gene c
    ON c.gene_accession_id = v.gene_accession_id
WHERE v.pvalue < 0.05
ORDER BY
    v.gene_symbol,
    v.pvalue;


SELECT
    v.gene_symbol,
    v.group_name,
    SUM(v.is_significant) AS significant,
    COUNT(*) AS tested,
    MIN(v.pvalue) AS min_pvalue
FROM v_analysis_group v
JOIN collaborator_gene c
    ON c.gene_accession_id = v.gene_accession_id
GROUP BY
    v.gene_symbol,
    v.group_name
ORDER BY
    v.gene_symbol,
    significant DESC,
    min_pvalue;


SELECT
    v.gene_symbol,
    v.human_gene_symbol,
    v.do_id,
    v.do_term_name,
    v.mouse_models
FROM v_gene_disease v
JOIN collaborator_gene c
    ON c.gene_accession_id = v.gene_accession_id
ORDER BY
    v.gene_symbol,
    v.do_term_name;


SELECT
    v.gene_symbol,
    v.go_id,
    v.aspect,
    v.go_term_name,
    v.relation,
    v.is_negated,
    v.evidence_code
FROM v_gene_go v
JOIN collaborator_gene c
    ON c.gene_accession_id = v.gene_accession_id
ORDER BY
    v.gene_symbol,
    v.go_id;


SELECT
    v.gene_symbol,
    v.tissue_name,
    COUNT(*) AS analyses_reporting_expression
FROM v_lacz v
JOIN collaborator_gene c
    ON c.gene_accession_id = v.gene_accession_id
WHERE LOWER(v.lacz_status_name) = 'expression'
GROUP BY
    v.gene_symbol,
    v.tissue_name
ORDER BY
    v.gene_symbol,
    v.tissue_name;
