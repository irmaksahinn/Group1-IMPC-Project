
USE impc_database_dcdm_gr1;

CREATE TABLE IF NOT EXISTS procedure_raw (
    import_row_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(500),
    description TEXT,
    isMandatory VARCHAR(20),
    impcParameterOrigId VARCHAR(50)
) ENGINE = InnoDB
DEFAULT CHARSET = utf8mb4
COLLATE = utf8mb4_bin;

DESCRIBE procedure_raw;

SELECT
    COUNT(*) AS total_imported
FROM procedure_raw;

SELECT
    COUNT(*) AS total_rows,
    SUM(
        impcParameterOrigId IS NULL
        OR TRIM(impcParameterOrigId) = ''
    ) AS missing_original_ids,
    COUNT(DISTINCT impcParameterOrigId) AS unique_original_ids
FROM procedure_raw;

SELECT
    isMandatory,
    COUNT(*) AS occurrences
FROM procedure_raw
GROUP BY isMandatory
ORDER BY isMandatory;

SELECT
    impcParameterOrigId,
    COUNT(*) AS occurrences
FROM procedure_raw
GROUP BY impcParameterOrigId
HAVING COUNT(*) > 1
ORDER BY occurrences DESC;

SELECT
    COUNT(*) AS total_rows,
    SUM(
        description IS NULL
        OR TRIM(description) = ''
    ) AS blank_descriptions,
    SUM(TRIM(description) = 'NA') AS descriptions_marked_NA
FROM procedure_raw;

SELECT
    COUNT(*) AS total_rows,
    SUM(
        name IS NULL
        OR TRIM(name) = ''
    ) AS blank_names
FROM procedure_raw;

UPDATE procedure_raw
SET
    name = TRIM(name),
    description = TRIM(description),
    isMandatory = TRIM(isMandatory),
    impcParameterOrigId = TRIM(impcParameterOrigId)
WHERE name <> TRIM(name)
   OR description <> TRIM(description)
   OR isMandatory <> TRIM(isMandatory)
   OR impcParameterOrigId <> TRIM(impcParameterOrigId);

SELECT
    COUNT(*) AS rows_with_html_space
FROM procedure_raw
WHERE description LIKE '%&nbsp;%';

UPDATE procedure_raw
SET description = REPLACE(description, '&nbsp;', ' ')
WHERE description LIKE '%&nbsp;%';

UPDATE procedure_raw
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

UPDATE procedure_raw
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

UPDATE procedure_raw
SET description = NULL
WHERE description = ''
   OR description = 'NA';

SELECT
    COUNT(*) AS procedure_rows,
    SUM(
        EXISTS (
            SELECT 1
            FROM parameter_description_raw pdr
            WHERE pdr.impcParameterOrigId =
                  pr.impcParameterOrigId
        )
    ) AS matching_description_ids,
    SUM(
        NOT EXISTS (
            SELECT 1
            FROM parameter_description_raw pdr
            WHERE pdr.impcParameterOrigId =
                  pr.impcParameterOrigId
        )
    ) AS unmatched_description_ids
FROM procedure_raw pr;

SELECT
    UPPER(TRIM(isMandatory)) AS mandatory_value,
    COUNT(*) AS occurrences
FROM procedure_raw
GROUP BY UPPER(TRIM(isMandatory))
ORDER BY mandatory_value;

SELECT
    pr.impcParameterOrigId,
    pr.isMandatory
FROM procedure_raw pr
WHERE UPPER(TRIM(pr.isMandatory)) NOT IN ('TRUE', 'FALSE')
   OR pr.isMandatory IS NULL;

INSERT INTO impc_procedure (
    procedure_code,
    procedure_name
)
SELECT DISTINCT
    SUBSTRING_INDEX(
        SUBSTRING_INDEX(pdr.parameterId, '_', 2),
        '_',
        -1
    ),
    pr.name
FROM procedure_raw pr
JOIN parameter_description_raw pdr
    ON pdr.impcParameterOrigId = pr.impcParameterOrigId
WHERE SUBSTRING_INDEX(
    SUBSTRING_INDEX(pdr.parameterId, '_', 2),
    '_',
    -1
) REGEXP '^[A-Z]{3}$';

SELECT
    COUNT(*) AS total_procedures
FROM impc_procedure;

INSERT INTO procedure_description (
    procedure_id,
    description
)
SELECT DISTINCT
    ip.procedure_id,
    pr.description
FROM procedure_raw pr
JOIN impc_procedure ip
    ON ip.procedure_name = pr.name
WHERE pr.description IS NOT NULL;

SELECT
    COUNT(*) AS total_procedure_descriptions
FROM procedure_description;

INSERT INTO parameter (
    parameter_id,
    parameter_name,
    procedure_id,
    procedure_inferred,
    in_reference_file
)
SELECT
    pdr.parameterId,
    MAX(pdr.name),
    MAX(ip.procedure_id),
    FALSE,
    TRUE
FROM parameter_description_raw pdr
JOIN (
    SELECT
        parameterId,
        MAX(CAST(impcParameterOrigId AS UNSIGNED)) AS newest_orig_id
    FROM parameter_description_raw
    WHERE parameterId IS NOT NULL
      AND parameterId <> ''
    GROUP BY parameterId
) newest
    ON newest.parameterId = pdr.parameterId
   AND CAST(pdr.impcParameterOrigId AS UNSIGNED) = newest.newest_orig_id
LEFT JOIN procedure_raw pr
    ON pr.impcParameterOrigId = pdr.impcParameterOrigId
LEFT JOIN impc_procedure ip
    ON ip.procedure_name = pr.name
GROUP BY pdr.parameterId;

SELECT
    COUNT(*) AS total_parameters
FROM parameter;

INSERT INTO parameter_version (
    impc_parameter_orig_id,
    parameter_id,
    version_name,
    version_description,
    procedure_id,
    procedure_description_id,
    is_mandatory
)
SELECT DISTINCT
    CAST(pdr.impcParameterOrigId AS UNSIGNED),
    pdr.parameterId,
    pdr.name,
    COALESCE(pdr.description, ''),
    ip.procedure_id,
    pd.procedure_description_id,
    CASE
        WHEN UPPER(TRIM(pr.isMandatory)) = 'TRUE' THEN TRUE
        WHEN UPPER(TRIM(pr.isMandatory)) = 'FALSE' THEN FALSE
    END
FROM parameter_description_raw pdr
JOIN procedure_raw pr
    ON pr.impcParameterOrigId = pdr.impcParameterOrigId
LEFT JOIN impc_procedure ip
    ON ip.procedure_name = pr.name
LEFT JOIN procedure_description pd
    ON pd.procedure_id = ip.procedure_id
   AND pd.description = pr.description
WHERE UPPER(TRIM(pr.isMandatory)) IN ('TRUE', 'FALSE');

SELECT
    COUNT(*) AS total_versions
FROM parameter_version;

SELECT
    COUNT(*) AS total_versions,
    SUM(p.parameter_id IS NOT NULL) AS linked_versions,
    SUM(p.parameter_id IS NULL) AS unlinked_versions
FROM parameter_version pv
LEFT JOIN parameter p
    ON pv.parameter_id = p.parameter_id;

SELECT
    is_mandatory,
    COUNT(*) AS occurrences
FROM parameter_version
GROUP BY is_mandatory
ORDER BY is_mandatory;
