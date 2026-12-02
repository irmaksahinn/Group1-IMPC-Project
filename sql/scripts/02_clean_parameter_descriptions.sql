USE impc_database_dcdm_gr1;

SELECT
    TABLE_NAME,
    TABLE_ROWS
FROM information_schema.TABLES
WHERE TABLE_SCHEMA = 'impc_database_dcdm_gr1'
ORDER BY TABLE_NAME;

CREATE TABLE IF NOT EXISTS parameter_description_raw (
    import_row_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    impcParameterOrigId VARCHAR(50),
    name VARCHAR(500),
    description TEXT,
    parameterId VARCHAR(50)
) ENGINE = InnoDB
DEFAULT CHARSET = utf8mb4
COLLATE = utf8mb4_bin;

DESCRIBE parameter_description_raw;

SELECT
    COUNT(*) AS imported_rows
FROM parameter_description_raw;

SELECT
    COUNT(*) AS total_rows,
    COUNT(DISTINCT impcParameterOrigId) AS unique_original_ids,
    SUM(
        impcParameterOrigId IS NULL
        OR impcParameterOrigId = ''
    ) AS missing_original_ids,
    SUM(
        parameterId IS NULL
        OR parameterId = ''
    ) AS missing_parameter_ids
FROM parameter_description_raw;

SELECT
    COUNT(*) AS total_rows,
    COUNT(DISTINCT parameterId) AS unique_non_null_parameter_ids
FROM parameter_description_raw;

SELECT
    COUNT(*) AS rows_with_empty_description
FROM parameter_description_raw
WHERE description IS NULL
   OR TRIM(description) = '';

SELECT
    impcParameterOrigId,
    COUNT(*) AS occurrences
FROM parameter_description_raw
GROUP BY impcParameterOrigId
HAVING COUNT(*) > 1
ORDER BY occurrences DESC;

SELECT
    impcParameterOrigId,
    name,
    parameterId,
    COUNT(*) AS occurrences
FROM parameter_description_raw
GROUP BY
    impcParameterOrigId,
    name,
    parameterId
HAVING COUNT(*) > 1
ORDER BY impcParameterOrigId;

SELECT
    impcParameterOrigId,
    name,
    description,
    parameterId,
    COUNT(*) AS occurrences
FROM parameter_description_raw
GROUP BY
    impcParameterOrigId,
    name,
    description,
    parameterId
HAVING COUNT(*) > 1;

SELECT
    parameterId,
    COUNT(DISTINCT name) AS different_names,
    COUNT(DISTINCT description) AS different_descriptions
FROM parameter_description_raw
GROUP BY parameterId
HAVING COUNT(DISTINCT name) > 1
    OR COUNT(DISTINCT description) > 1;

SELECT
    parameterId,
    impcParameterOrigId,
    name,
    description
FROM parameter_description_raw
WHERE parameterId IN (
    SELECT parameterId
    FROM parameter_description_raw
    GROUP BY parameterId
    HAVING COUNT(DISTINCT name) > 1
        OR COUNT(DISTINCT description) > 1
)
ORDER BY
    parameterId,
    impcParameterOrigId;

UPDATE parameter_description_raw
SET
    impcParameterOrigId = TRIM(impcParameterOrigId),
    name = TRIM(name),
    description = TRIM(description),
    parameterId = TRIM(parameterId)
WHERE impcParameterOrigId <> TRIM(impcParameterOrigId)
   OR name <> TRIM(name)
   OR description <> TRIM(description)
   OR parameterId <> TRIM(parameterId);

SELECT
    COUNT(*) AS names_to_fix
FROM parameter_description_raw
WHERE INSTR(
    name,
    CONVERT(0xC2A0 USING utf8mb4) COLLATE utf8mb4_bin
) > 0
OR name LIKE '%  %';

UPDATE parameter_description_raw
SET
    name = TRIM(
        REGEXP_REPLACE(
            REPLACE(
                name,
                CONVERT(0xC2A0 USING utf8mb4) COLLATE utf8mb4_bin,
                ' '
            ),
            ' +',
            ' '
        )
    )
WHERE name LIKE '%  %'
   OR INSTR(
       name,
       CONVERT(0xC2A0 USING utf8mb4) COLLATE utf8mb4_bin
   ) > 0;

UPDATE parameter_description_raw
SET
    description = TRIM(
        REGEXP_REPLACE(
            REPLACE(
                description,
                CONVERT(0xC2A0 USING utf8mb4) COLLATE utf8mb4_bin,
                ' '
            ),
            ' +',
            ' '
        )
    )
WHERE description LIKE '%  %'
   OR INSTR(
       description,
       CONVERT(0xC2A0 USING utf8mb4) COLLATE utf8mb4_bin
   ) > 0;

SELECT
    impcParameterOrigId,
    name
FROM parameter_description_raw
WHERE name LIKE 'Na%ve CD8%';

UPDATE parameter_description_raw
SET name = CONCAT('Naïve', SUBSTRING(name, 9))
WHERE impcParameterOrigId = '67945'
  AND name LIKE 'Na%ve CD8%';

UPDATE parameter_description_raw
SET description = NULL
WHERE description = 'NA'
   OR description = '';
