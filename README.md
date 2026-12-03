# Group1-IMPC-Project
## Project overview

This project develops a relational MySQL database for International Mouse
Phenotyping Consortium (IMPC) data and an interactive R Shiny dashboard for
exploring phenotype results. The work covers data preparation and loading,
relational database design, integration of gene–disease and Gene Ontology
reference data, parameter-group classification, SQL validation, and interactive
visualisation.
- **Group:** Group 1
- **Database name:** impc_database_dcdm_gr1 (loaded on the HPC as database1)

## Repository structure
```
Group1-IMPC-Project/
├── DCDM.qmd                 # R data cleaning pipeline
├── database/
│   ├── scripts/             # SQL scripts 01–11
│   └── dump/                # database dump
├── rshiny/                  # R Shiny application
├── data/
│   └── reference/           # reference files
├── output/                  # cleaned outputs and logs
└── README.md
```
## Data

The raw IMPC analysis files are not included in this repository due to their
size. To reproduce the cleaning pipeline, download the raw analysis files and
place them in `data/raw/` before running `DCDM.qmd`. The reference files used
during cleaning are provided in `data/reference/`.

## Database (SQL)
The `database/` folder contains the SQL scripts that build and populate the MySQL database, together with the database dump (`database/dump/`).
- **Group:** Group 1
- **Database name:** impc_database_dcdm_gr1 (loaded on the HPC as database1)

### Loading the dump (local MySQL)

The dump recreates the full database but does not create the database itself,
so create an empty one first, then load the dump into it:

```sql
CREATE DATABASE impc_database_dcdm_gr1
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_unicode_ci;
```

```bash
mysql -u [user] -p impc_database_dcdm_gr1 < database/dump/dump_hpc_upload.sql
```

### Loading on the HPC

On the CREATE HPC, log in, start an interactive session and load the MySQL
module:

```bash
srun --partition=msc_appbio --pty bash
module load mysql/8.0.35
```

Then restore the dump into the database allocated to the group:

```bash
mysql -h [host] -u [user] -p [database] < database/dump/dump_hpc_upload.sql
```

The dump uses the `utf8mb4_unicode_ci` collation and contains no privileged
statements, so it loads on the HPC MySQL/MariaDB server without modification.
Do not put the host, username or password in this file.

### Checking the restored database

```sql
SELECT COUNT(*) AS analysis_records FROM analysis;   -- expect 27,055
SHOW FULL TABLES;                                    -- 34 base tables + 5 views
```

### SQL scripts

Run the scripts in order (01 to 11):

| Script | Purpose |
|--------|---------|
| `01_schema.sql` | Creates all tables, primary keys, foreign keys, constraints and indexes. |
| `02_clean_parameter_descriptions.sql` | Loads and cleans the parameter description file via a staging table. |
| `03_clean_procedure_and_load_parameter_metadata.sql` | Cleans the procedure file and populates the procedure, parameter and parameter_version tables. |
| `04_populate_analysis_table.sql` | Loads the cleaned analysis data and populates the lookup, analysis and lacz_expression tables. |
| `05_check_unresolved_values.sql` | Loads the unresolved values into the unresolved_value table. |
| `06_clean_disease_information.sql` | Builds the human_gene, disease, human_gene_disease and mouse_disease_model tables, splitting pipe-separated genotype IDs. |
| `07_clean_gene_ontology.sql` | Loads and cleans the Gene Ontology file into the GO tables. |
| `08_import_group1_query_genes.sql` | Loads the genes of interest into the collaborator_gene table. |
| `09_parameter_groups.sql` | Creates the six parameter groups and assigns parameters to them. |
| `10_verify_impc_group1_database.sql` | Runs validation checks (record counts, missing values, relationships). |
| `11_collaborator_views_and_queries.sql` | Creates the five views and runs the collaborator queries. |

The five views (`v_analysis_full`, `v_analysis_group`, `v_gene_disease`,
`v_gene_go`, `v_lacz`) are included in the dump; if any are missing, run
`11_collaborator_views_and_queries.sql`.
