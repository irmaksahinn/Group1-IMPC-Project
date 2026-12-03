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
## Data Cleaning (R)

The `DCDM.qmd` file contains the R data cleaning pipeline, which prepares the raw IMPC experimental analysis data for loading into the MySQL database.

The pipeline processes 27,117 individual CSV files, each containing one experimental analysis stored as field-value pairs. The files are combined into a single structured dataset and validated against the IMPC Standard Operating Procedure (SOP).

The main cleaning steps include:

- Importing and combining the individual raw CSV files into one dataset.
- Standardising variable names and converting inconsistent representations of missing values into proper `NA` values.
- Checking gene accession IDs, gene symbols, allele symbols, parameter IDs, p-values and other variables against the IMPC SOP.
- Correcting values where the available evidence supports a reliable correction.
- Identifying duplicate records and handling unresolved values without guessing missing information.
- Recording all changes in a cleaning log and retaining unresolved values separately.
- Performing final validation checks against the SOP.

The parameter, procedure, disease and Gene Ontology (GO) reference files are not cleaned in R. They are loaded into staging tables in the database, where SQL scripts perform the required preparation.

### Running the cleaning pipeline

The raw analysis files must be downloaded separately because of their size and placed in `data/raw/group1_data/`. The reference files should be placed in `data/reference/`.

Open `DCDM.qmd` in RStudio and render the document to execute the cleaning pipeline.

The pipeline generates the following files in `output/`:

| File | Purpose |
|------|---------|
| `impc_analysis_clean.csv` | Cleaned experimental analysis data, ready for database loading. |
| `unresolved_values.csv` | Values that remain unresolved after manual review; loaded into the database. |
| `unresolved_values_before_review.csv` | Unresolved values before manual review. |
| `manual_corrections.csv` | Corrections accepted during manual review, with supporting evidence. |
| `cleaning_log.csv` | Records every change, including original value, corrected value and cleaning rule. |
| `qc_report.txt` | Quality-control messages and validation results from the pipeline. |

The cleaned analysis data and unresolved values are subsequently used by the SQL scripts to populate the MySQL database.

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

## R Shiny Dashboard

The `rshiny/` folder contains the IMPC Phenotype Explorer, an interactive dashboard developed using R Shiny to explore and visualise phenotype analysis results from the database.

The dashboard supports three main analytical tasks:

| Dashboard tab | Purpose |
|---------------|---------|
| Gene knockout | Explore phenotype results for a selected gene and allele, with filtering by parameter group. |
| Phenotype comparison | Compare phenotype results across different genes for a selected phenotype parameter. |
| Gene clustering | Explore similarities between genes using phenotype scores, a heatmap and hierarchical clustering. |

The application includes five collaborator-selected genes: `Clcnka`, `Septin6`, `Arhgap23`, `Rfx6` and `Prdm14`. Users can also explore the wider collection of available genes.

### Main features

- Interactive gene and allele selection.
- Filtering by the six parameter groups.
- Visualisation of phenotype scores using horizontal bar charts and dot plots.
- Identification of statistically significant results using a p-value threshold of 0.05.
- Comparison of phenotype associations across genes.
- Hierarchical clustering using Euclidean distance and complete linkage.
- Heatmap visualisation of gene-by-phenotype score patterns.
- Handling and display of missing phenotype values.

P-values are transformed using the negative base-10 logarithm (-log10(p)) to make phenotype results easier to compare visually. Missing and zero p-values are excluded from the gene and phenotype plots.

### Data loading

The dashboard loads a prepared local RDS dataset (`data/impc_data.rds`) using `readRDS()`. This dataset contains the analysis data, parameter-group information, collaborator-selected genes, available gene information and prepared clustering matrices.

This allows the dashboard to operate without requiring a live database connection each time it runs.

### Running the application

The application requires R and the following packages:

- `shiny`
- `dplyr`
- `ggplot2`
- `tidyr`
- `pheatmap`

Install the required packages:

```r
install.packages(c(
  "shiny",
  "dplyr",
  "ggplot2",
  "tidyr",
  "pheatmap"
))
```

Open the `rshiny/` project directory in RStudio, ensuring that the required R scripts and `data/impc_data.rds` file are available.

Run the application using:

```r
shiny::runApp()
```

### R Shiny project structure

| File or directory | Purpose |
|-------------------|---------|
| `app.R` | Contains the Shiny user interface, server logic and dashboard functionality. |
| `R/data.R` | Defines the function used to load the prepared RDS dataset. |
| `R/plots.R` | Contains plotting functions for gene analysis, phenotype comparison and gene clustering. |
| `data/impc_data.rds` | Prepared dataset used by the dashboard. |
