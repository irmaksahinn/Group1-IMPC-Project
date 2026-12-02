
USE impc_database_dcdm_gr1;

SELECT
    parameter_id,
    parameter_name,
    procedure_id,
    procedure_inferred,
    in_reference_file
FROM parameter
ORDER BY parameter_id
LIMIT 20;

SELECT
    p.parameter_id,
    pv.impc_parameter_orig_id,
    pv.version_name,
    pv.version_description
FROM parameter AS p
JOIN parameter_version AS pv
    ON p.parameter_id = pv.parameter_id
ORDER BY p.parameter_id
LIMIT 20;

SELECT
    ip.procedure_code,
    ip.procedure_name,
    COUNT(p.parameter_id) AS parameters
FROM impc_procedure ip
LEFT JOIN parameter p
    ON p.procedure_id = ip.procedure_id
GROUP BY
    ip.procedure_id,
    ip.procedure_code,
    ip.procedure_name
ORDER BY ip.procedure_code;

INSERT INTO parameter_group (
    group_name,
    is_required,
    rule_text
)
SELECT
    new_groups.group_name,
    new_groups.is_required,
    new_groups.rule_text
FROM (
    SELECT
        'Weight' AS group_name,
        TRUE AS is_required,
        'Body Weight procedure (BWT) or weight in the name, excluding ratios to body weight' AS rule_text
    UNION ALL
    SELECT
        'Images',
        TRUE,
        'X-ray, LacZ, MicroCT and OPT imaging procedures or image in the name'
    UNION ALL
    SELECT
        'Brain',
        TRUE,
        'A brain region in the name: brain, cerebrum, cerebellum, hippocampus, thalamus or hypothalamus'
    UNION ALL
    SELECT
        'Cardiovascular',
        FALSE,
        'ECG, Echo and Heart Weight procedures or heart, cardiac, aorta or ventricle in the name'
    UNION ALL
    SELECT
        'Blood',
        FALSE,
        'Clinical Chemistry, Hematology, Insulin Blood Level and IPGTT procedures'
    UNION ALL
    SELECT
        'Behaviour',
        FALSE,
        'Open Field, Acoustic Startle/PPI, Grip Strength, Fear Conditioning, Light-Dark Test and Y-maze procedures'
) AS new_groups
WHERE NOT EXISTS (
    SELECT 1
    FROM parameter_group existing_group
    WHERE existing_group.group_name = new_groups.group_name
);

INSERT INTO parameter_group_member (
    group_id,
    parameter_id
)
SELECT
    g.group_id,
    p.parameter_id
FROM parameter p
LEFT JOIN impc_procedure ip
    ON ip.procedure_id = p.procedure_id
JOIN parameter_group g
    ON g.group_name = 'Weight'
WHERE (
    ip.procedure_code = 'BWT'
    OR (
        LOWER(p.parameter_name) LIKE '%weight%'
        AND LOWER(p.parameter_name) NOT LIKE '%normali%'
        AND p.parameter_name NOT LIKE '%/%'
    )
)
AND NOT EXISTS (
    SELECT 1
    FROM parameter_group_member existing_member
    WHERE existing_member.group_id = g.group_id
      AND existing_member.parameter_id = p.parameter_id
);

INSERT INTO parameter_group_member (
    group_id,
    parameter_id
)
SELECT
    g.group_id,
    p.parameter_id
FROM parameter p
LEFT JOIN impc_procedure ip
    ON ip.procedure_id = p.procedure_id
JOIN parameter_group g
    ON g.group_name = 'Images'
WHERE (
    ip.procedure_code IN ('XRY', 'ALZ', 'ELZ', 'EMO', 'EMA', 'EML', 'EOL', 'MAA')
    OR LOWER(p.parameter_name) LIKE '%image%'
)
AND NOT EXISTS (
    SELECT 1
    FROM parameter_group_member existing_member
    WHERE existing_member.group_id = g.group_id
      AND existing_member.parameter_id = p.parameter_id
);

INSERT INTO parameter_group_member (
    group_id,
    parameter_id
)
SELECT
    g.group_id,
    p.parameter_id
FROM parameter p
JOIN parameter_group g
    ON g.group_name = 'Brain'
WHERE (
    LOWER(p.parameter_name) LIKE '%brain%'
    OR LOWER(p.parameter_name) LIKE '%cerebr%'
    OR LOWER(p.parameter_name) LIKE '%cerebell%'
    OR LOWER(p.parameter_name) LIKE '%hippocamp%'
    OR LOWER(p.parameter_name) LIKE '%thalam%'
    OR LOWER(p.parameter_name) LIKE '%hypothalam%'
)
AND NOT EXISTS (
    SELECT 1
    FROM parameter_group_member existing_member
    WHERE existing_member.group_id = g.group_id
      AND existing_member.parameter_id = p.parameter_id
);

INSERT INTO parameter_group_member (
    group_id,
    parameter_id
)
SELECT
    g.group_id,
    p.parameter_id
FROM parameter p
LEFT JOIN impc_procedure ip
    ON ip.procedure_id = p.procedure_id
JOIN parameter_group g
    ON g.group_name = 'Cardiovascular'
WHERE (
    ip.procedure_code IN ('ECG', 'ECH', 'HWT')
    OR LOWER(p.parameter_name) LIKE '%heart%'
    OR LOWER(p.parameter_name) LIKE '%cardi%'
    OR LOWER(p.parameter_name) LIKE '%aort%'
    OR LOWER(p.parameter_name) LIKE '%ventric%'
)
AND NOT EXISTS (
    SELECT 1
    FROM parameter_group_member existing_member
    WHERE existing_member.group_id = g.group_id
      AND existing_member.parameter_id = p.parameter_id
);

INSERT INTO parameter_group_member (
    group_id,
    parameter_id
)
SELECT
    g.group_id,
    p.parameter_id
FROM parameter p
JOIN impc_procedure ip
    ON ip.procedure_id = p.procedure_id
JOIN parameter_group g
    ON g.group_name = 'Blood'
WHERE ip.procedure_code IN ('CBC', 'HEM', 'INS', 'IPG')
AND NOT EXISTS (
    SELECT 1
    FROM parameter_group_member existing_member
    WHERE existing_member.group_id = g.group_id
      AND existing_member.parameter_id = p.parameter_id
);

INSERT INTO parameter_group_member (
    group_id,
    parameter_id
)
SELECT
    g.group_id,
    p.parameter_id
FROM parameter p
JOIN impc_procedure ip
    ON ip.procedure_id = p.procedure_id
JOIN parameter_group g
    ON g.group_name = 'Behaviour'
WHERE ip.procedure_code IN ('OFD', 'ACS', 'GRS', 'FEA', 'LDT', 'YMZ')
AND NOT EXISTS (
    SELECT 1
    FROM parameter_group_member existing_member
    WHERE existing_member.group_id = g.group_id
      AND existing_member.parameter_id = p.parameter_id
);

SELECT
    g.group_name,
    g.is_required,
    COUNT(DISTINCT m.parameter_id) AS parameters,
    COUNT(a.analysis_id) AS analyses
FROM parameter_group g
LEFT JOIN parameter_group_member m
    ON m.group_id = g.group_id
LEFT JOIN analysis a
    ON a.parameter_id = m.parameter_id
GROUP BY
    g.group_id,
    g.group_name,
    g.is_required
ORDER BY g.group_id;
