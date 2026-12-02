
USE impc_database_dcdm_gr1;

CREATE TABLE IF NOT EXISTS unresolved_values_raw (
    import_row_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    analysis_id VARCHAR(50),
    field VARCHAR(100),
    raw_value TEXT,
    reason TEXT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

DESCRIBE unresolved_values_raw;

SELECT COUNT(*) AS imported_rows
FROM unresolved_values_raw;

SELECT
    COUNT(*) AS total_rows,
    SUM(analysis_id IS NULL OR TRIM(analysis_id) = '') AS missing_analysis_ids,
    SUM(field IS NULL OR TRIM(field) = '') AS missing_fields,
    SUM(raw_value IS NULL OR TRIM(raw_value) = '') AS missing_raw_values,
    SUM(reason IS NULL OR TRIM(reason) = '') AS missing_reasons
FROM unresolved_values_raw;

SELECT
    analysis_id,
    field,
    raw_value,
    COUNT(*) AS occurrences
FROM unresolved_values_raw
GROUP BY analysis_id, field, raw_value
HAVING COUNT(*) > 1;

SELECT
    COUNT(*) AS total_unresolved,
    SUM(a.analysis_id IS NOT NULL) AS matched_analysis_records,
    SUM(a.analysis_id IS NULL) AS unmatched_analysis_records
FROM unresolved_values_raw u
LEFT JOIN analysis a
    ON TRIM(u.analysis_id) = a.analysis_id;

SELECT
    u.analysis_id,
    u.field,
    u.raw_value
FROM unresolved_values_raw u
LEFT JOIN analysis a
    ON TRIM(u.analysis_id) = a.analysis_id
WHERE a.analysis_id IS NULL;

INSERT INTO unresolved_value (
    analysis_id,
    field,
    raw_value,
    reason
)
SELECT
    TRIM(u.analysis_id),
    TRIM(u.field),
    u.raw_value,
    u.reason
FROM unresolved_values_raw u
JOIN analysis a
    ON TRIM(u.analysis_id) = a.analysis_id;

SELECT
    field,
    COUNT(*) AS unresolved_values
FROM unresolved_value
GROUP BY field
ORDER BY field;
