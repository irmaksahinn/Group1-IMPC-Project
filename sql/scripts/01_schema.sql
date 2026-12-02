CREATE DATABASE IF NOT EXISTS impc_database_dcdm_gr1;
USE impc_database_dcdm_gr1;

CREATE TABLE IF NOT EXISTS `gene` (
	`gene_accession_id` VARCHAR(11) NOT NULL,
	`gene_symbol` VARCHAR(30) NOT NULL,
	`mgi_current_symbol` VARCHAR(30) NOT NULL COMMENT 'MGI symbol where it differs from the IMPC one, or the IMPC one is unresolved',
	PRIMARY KEY(`gene_accession_id`),
	CONSTRAINT `uq_gene_symbol` UNIQUE (`gene_symbol`)
);


CREATE TABLE IF NOT EXISTS `allele` (
	`allele_id` INTEGER NOT NULL AUTO_INCREMENT,
	`allele_symbol` VARCHAR(60) NOT NULL,
	`gene_accession_id` VARCHAR(11) NOT NULL,
	PRIMARY KEY(`allele_id`),
	CONSTRAINT `uq_allele_symbol` UNIQUE (`allele_symbol`),
	CONSTRAINT `uq_allele_gene` UNIQUE (`allele_id`, `gene_accession_id`)
);


CREATE TABLE IF NOT EXISTS `strain` (
	`strain_id` TINYINT NOT NULL AUTO_INCREMENT,
	`strain_name` VARCHAR(30) NOT NULL,
	PRIMARY KEY(`strain_id`),
	CONSTRAINT `uq_strain_name` UNIQUE (`strain_name`)
);


CREATE TABLE IF NOT EXISTS `life_stage` (
	`life_stage_id` TINYINT NOT NULL AUTO_INCREMENT,
	`life_stage_name` VARCHAR(20) NOT NULL,
	`is_embryonic` BOOLEAN NOT NULL,
	`stage_order` TINYINT NOT NULL COMMENT 'sorts stages in developmental order',
	PRIMARY KEY(`life_stage_id`),
	CONSTRAINT `uq_life_stage_name` UNIQUE (`life_stage_name`)
);


CREATE TABLE IF NOT EXISTS `tissue` (
	`tissue_id` TINYINT NOT NULL AUTO_INCREMENT,
	`tissue_name` VARCHAR(30) NOT NULL,
	PRIMARY KEY(`tissue_id`),
	CONSTRAINT `uq_tissue_name` UNIQUE (`tissue_name`)
);


CREATE TABLE IF NOT EXISTS `lacz_status` (
	`lacz_status_id` TINYINT NOT NULL AUTO_INCREMENT,
	`lacz_status_name` VARCHAR(25) NOT NULL,
	PRIMARY KEY(`lacz_status_id`),
	CONSTRAINT `uq_lacz_status_name` UNIQUE (`lacz_status_name`)
);


CREATE TABLE IF NOT EXISTS `impc_procedure` (
	`procedure_id` SMALLINT NOT NULL AUTO_INCREMENT,
	`procedure_code` CHAR(3) NOT NULL,
	`procedure_name` VARCHAR(100) NOT NULL,
	PRIMARY KEY(`procedure_id`),
	CONSTRAINT `uq_procedure_code` UNIQUE (`procedure_code`),
	CONSTRAINT `uq_procedure_name` UNIQUE (`procedure_name`)
);


CREATE TABLE IF NOT EXISTS `procedure_description` (
	`procedure_description_id` SMALLINT NOT NULL AUTO_INCREMENT,
	`procedure_id` SMALLINT NOT NULL,
	`description` TEXT NOT NULL,
	PRIMARY KEY(`procedure_description_id`)
);


CREATE TABLE IF NOT EXISTS `parameter` (
	`parameter_id` VARCHAR(25) NOT NULL,
	`parameter_name` VARCHAR(200) NOT NULL,
	`procedure_id` SMALLINT NULL,
	`procedure_inferred` BOOLEAN NOT NULL DEFAULT false COMMENT 'TRUE = procedure taken from the ID code, not the reference file',
	`in_reference_file` BOOLEAN NOT NULL DEFAULT false,
	PRIMARY KEY(`parameter_id`)
);


CREATE INDEX `ix_parameter_procedure`
ON `parameter` (`procedure_id`);
CREATE TABLE IF NOT EXISTS `parameter_version` (
	`impc_parameter_orig_id` INTEGER NOT NULL,
	`parameter_id` VARCHAR(25) NOT NULL,
	`version_name` VARCHAR(200) NOT NULL,
	`version_description` TEXT NOT NULL,
	`procedure_id` SMALLINT NULL,
	`procedure_description_id` SMALLINT NULL COMMENT 'the description given on this row of the procedure file',
	`is_mandatory` BOOLEAN NOT NULL,
	PRIMARY KEY(`impc_parameter_orig_id`)
);


CREATE INDEX `ix_version_parameter`
ON `parameter_version` (`parameter_id`);
CREATE TABLE IF NOT EXISTS `parameter_group` (
	`group_id` TINYINT NOT NULL AUTO_INCREMENT,
	`group_name` VARCHAR(40) NOT NULL,
	`is_required` BOOLEAN NOT NULL COMMENT 'TRUE for the three groups the brief requires',
	`rule_text` VARCHAR(500) NOT NULL COMMENT 'plain-English rule used to assign members',
	PRIMARY KEY(`group_id`),
	CONSTRAINT `uq_group_name` UNIQUE (`group_name`)
);


CREATE TABLE IF NOT EXISTS `parameter_group_member` (
	`group_id` TINYINT NOT NULL,
	`parameter_id` VARCHAR(25) NOT NULL,
	PRIMARY KEY(`group_id`, `parameter_id`)
);


CREATE INDEX `ix_member_parameter`
ON `parameter_group_member` (`parameter_id`);
CREATE TABLE IF NOT EXISTS `analysis` (
	`analysis_id` CHAR(12) NOT NULL,
	`gene_accession_id` VARCHAR(11) NOT NULL,
	`allele_id` INTEGER NULL COMMENT 'Missing or unresolved allele information',
	`parameter_id` VARCHAR(25) NULL COMMENT 'Missing or unresolved parameter information',
	`strain_id` TINYINT NOT NULL,
	`life_stage_id` TINYINT NULL COMMENT 'Missing life stage information',
	`pvalue` DOUBLE NULL COMMENT 'Missing p-value information',
	`source_file` VARCHAR(30) NOT NULL COMMENT 'raw file the row came from',
	PRIMARY KEY(`analysis_id`),
	CONSTRAINT ck_pvalue CHECK (pvalue IS NULL OR (pvalue >= 0 AND pvalue <= 1))
);


CREATE INDEX `ix_analysis_gene`
ON `analysis` (`gene_accession_id`);
CREATE INDEX `ix_analysis_parameter`
ON `analysis` (`parameter_id`);
CREATE INDEX `ix_analysis_pvalue`
ON `analysis` (`pvalue`);
CREATE TABLE IF NOT EXISTS `lacz_expression` (
	`analysis_id` CHAR(12) NOT NULL,
	`tissue_id` TINYINT NOT NULL,
	`lacz_status_id` TINYINT NOT NULL,
	PRIMARY KEY(`analysis_id`, `tissue_id`)
);


CREATE TABLE IF NOT EXISTS `human_gene` (
	`hgnc_id` VARCHAR(12) NOT NULL,
	`human_gene_symbol` VARCHAR(30) NOT NULL,
	`human_gene_name` VARCHAR(255) NOT NULL,
	`gene_accession_id` VARCHAR(11) NOT NULL COMMENT 'one-to-one mouse ortholog',
	PRIMARY KEY(`hgnc_id`),
	CONSTRAINT `uq_human_gene_symbol` UNIQUE (`human_gene_symbol`),
	CONSTRAINT `uq_human_mouse` UNIQUE (`gene_accession_id`)
);


CREATE TABLE IF NOT EXISTS `disease` (
	`do_id` VARCHAR(15) NOT NULL,
	`do_term_name` VARCHAR(255) NOT NULL,
	PRIMARY KEY(`do_id`)
);


CREATE TABLE IF NOT EXISTS `human_gene_disease` (
	`hgnc_id` VARCHAR(12) NOT NULL,
	`do_id` VARCHAR(15) NOT NULL,
	PRIMARY KEY(`hgnc_id`, `do_id`)
);


CREATE INDEX `ix_hgd_disease`
ON `human_gene_disease` (`do_id`);
CREATE TABLE IF NOT EXISTS `mouse_disease_model` (
	`do_id` VARCHAR(15) NOT NULL,
	`gene_accession_id` VARCHAR(11) NOT NULL,
	`mgi_genotype_id` VARCHAR(15) NOT NULL,
	PRIMARY KEY(`do_id`, `gene_accession_id`, `mgi_genotype_id`)
);


CREATE INDEX `ix_model_gene`
ON `mouse_disease_model` (`gene_accession_id`);
CREATE TABLE IF NOT EXISTS `go_gene_product` (
	`db_object_id` VARCHAR(20) NOT NULL COMMENT 'UniProt accession',
	`db` VARCHAR(20) NOT NULL,
	`db_object_symbol` VARCHAR(30) NOT NULL,
	`db_object_name` VARCHAR(255) NOT NULL,
	`db_object_type` VARCHAR(30) NOT NULL,
	`taxon_id` VARCHAR(20) NOT NULL,
	`gene_accession_id` VARCHAR(11) NULL,
	PRIMARY KEY(`db_object_id`)
);


CREATE INDEX `ix_product_symbol`
ON `go_gene_product` (`db_object_symbol`);
CREATE INDEX `ix_product_gene`
ON `go_gene_product` (`gene_accession_id`);
CREATE TABLE IF NOT EXISTS `go_synonym` (
	`db_object_id` VARCHAR(20) NOT NULL,
	`synonym` VARCHAR(100) NOT NULL,
	PRIMARY KEY(`db_object_id`, `synonym`)
);


CREATE TABLE IF NOT EXISTS `go_term` (
	`go_id` CHAR(10) NOT NULL,
	`aspect` CHAR(1) NOT NULL COMMENT 'P = process, F = function, C = component',
	`go_term_name` VARCHAR(255) NULL,
	PRIMARY KEY(`go_id`)
);


CREATE TABLE IF NOT EXISTS `go_annotation` (
	`annotation_id` INTEGER NOT NULL,
	`db_object_id` VARCHAR(20) NOT NULL,
	`go_id` CHAR(10) NOT NULL,
	`relation` VARCHAR(50) NOT NULL,
	`is_negated` BOOLEAN NOT NULL COMMENT 'TRUE when the qualifier was NOT|...',
	`db_reference` VARCHAR(255) NOT NULL,
	`evidence_code` VARCHAR(5) NOT NULL,
	`annotation_date` DATE NOT NULL,
	`assigned_by` VARCHAR(30) NULL,
	`annotation_extension` TEXT NULL,
	`gene_product_form_id` VARCHAR(30) NULL COMMENT 'empty in the file; kept for future data',
	PRIMARY KEY(`annotation_id`)
);


CREATE INDEX `ix_annotation_product`
ON `go_annotation` (`db_object_id`);
CREATE INDEX `ix_annotation_term`
ON `go_annotation` (`go_id`);
CREATE TABLE IF NOT EXISTS `go_with_from` (
	`annotation_id` INTEGER NOT NULL,
	`with_from` VARCHAR(100) NOT NULL,
	PRIMARY KEY(`annotation_id`, `with_from`)
);


CREATE TABLE IF NOT EXISTS `go_taxon` (
	`annotation_id` INTEGER NOT NULL,
	`taxon` VARCHAR(20) NOT NULL,
	`is_interacting_taxon` BOOLEAN NOT NULL COMMENT 'FALSE = the annotated organism',
	PRIMARY KEY(`annotation_id`, `taxon`)
);


CREATE TABLE IF NOT EXISTS `unresolved_value` (
	`analysis_id` CHAR(12) NOT NULL,
	`field` VARCHAR(30) NOT NULL,
	`raw_value` VARCHAR(100) NOT NULL,
	`reason` VARCHAR(100) NOT NULL,
	PRIMARY KEY(`analysis_id`, `field`, `raw_value`)
);


CREATE TABLE IF NOT EXISTS `collaborator_gene` (
	`gene_accession_id` VARCHAR(11) NOT NULL,
	PRIMARY KEY(`gene_accession_id`)
);


ALTER TABLE `allele`
ADD FOREIGN KEY(`gene_accession_id`) REFERENCES `gene`(`gene_accession_id`)
ON UPDATE CASCADE ON DELETE RESTRICT;
ALTER TABLE `procedure_description`
ADD FOREIGN KEY(`procedure_id`) REFERENCES `impc_procedure`(`procedure_id`)
ON UPDATE NO ACTION ON DELETE CASCADE;
ALTER TABLE `parameter`
ADD FOREIGN KEY(`procedure_id`) REFERENCES `impc_procedure`(`procedure_id`)
ON UPDATE NO ACTION ON DELETE SET NULL;
ALTER TABLE `parameter_version`
ADD FOREIGN KEY(`parameter_id`) REFERENCES `parameter`(`parameter_id`)
ON UPDATE CASCADE ON DELETE CASCADE;
ALTER TABLE `parameter_version`
ADD FOREIGN KEY(`procedure_id`) REFERENCES `impc_procedure`(`procedure_id`)
ON UPDATE NO ACTION ON DELETE SET NULL;
ALTER TABLE `parameter_version`
ADD FOREIGN KEY(`procedure_description_id`) REFERENCES `procedure_description`(`procedure_description_id`)
ON UPDATE NO ACTION ON DELETE SET NULL;
ALTER TABLE `parameter_group_member`
ADD FOREIGN KEY(`group_id`) REFERENCES `parameter_group`(`group_id`)
ON UPDATE NO ACTION ON DELETE CASCADE;
ALTER TABLE `parameter_group_member`
ADD FOREIGN KEY(`parameter_id`) REFERENCES `parameter`(`parameter_id`)
ON UPDATE CASCADE ON DELETE CASCADE;
ALTER TABLE `analysis`
ADD FOREIGN KEY(`gene_accession_id`) REFERENCES `gene`(`gene_accession_id`)
ON UPDATE CASCADE ON DELETE NO ACTION;
ALTER TABLE `analysis`
ADD FOREIGN KEY(`allele_id`, `gene_accession_id`) REFERENCES `allele`(`allele_id`, `gene_accession_id`)
ON UPDATE CASCADE ON DELETE NO ACTION;
ALTER TABLE `analysis`
ADD FOREIGN KEY(`parameter_id`) REFERENCES `parameter`(`parameter_id`)
ON UPDATE CASCADE ON DELETE NO ACTION;
ALTER TABLE `analysis`
ADD FOREIGN KEY(`strain_id`) REFERENCES `strain`(`strain_id`)
ON UPDATE NO ACTION ON DELETE NO ACTION;
ALTER TABLE `analysis`
ADD FOREIGN KEY(`life_stage_id`) REFERENCES `life_stage`(`life_stage_id`)
ON UPDATE NO ACTION ON DELETE NO ACTION;
ALTER TABLE `lacz_expression`
ADD FOREIGN KEY(`analysis_id`) REFERENCES `analysis`(`analysis_id`)
ON UPDATE NO ACTION ON DELETE CASCADE;
ALTER TABLE `lacz_expression`
ADD FOREIGN KEY(`tissue_id`) REFERENCES `tissue`(`tissue_id`)
ON UPDATE NO ACTION ON DELETE NO ACTION;
ALTER TABLE `lacz_expression`
ADD FOREIGN KEY(`lacz_status_id`) REFERENCES `lacz_status`(`lacz_status_id`)
ON UPDATE NO ACTION ON DELETE NO ACTION;
ALTER TABLE `human_gene`
ADD FOREIGN KEY(`gene_accession_id`) REFERENCES `gene`(`gene_accession_id`)
ON UPDATE CASCADE ON DELETE NO ACTION;
ALTER TABLE `human_gene_disease`
ADD FOREIGN KEY(`hgnc_id`) REFERENCES `human_gene`(`hgnc_id`)
ON UPDATE NO ACTION ON DELETE CASCADE;
ALTER TABLE `human_gene_disease`
ADD FOREIGN KEY(`do_id`) REFERENCES `disease`(`do_id`)
ON UPDATE NO ACTION ON DELETE CASCADE;
ALTER TABLE `mouse_disease_model`
ADD FOREIGN KEY(`do_id`) REFERENCES `disease`(`do_id`)
ON UPDATE NO ACTION ON DELETE CASCADE;
ALTER TABLE `mouse_disease_model`
ADD FOREIGN KEY(`gene_accession_id`) REFERENCES `gene`(`gene_accession_id`)
ON UPDATE CASCADE ON DELETE NO ACTION;
ALTER TABLE `go_gene_product`
ADD FOREIGN KEY(`gene_accession_id`) REFERENCES `gene`(`gene_accession_id`)
ON UPDATE CASCADE ON DELETE SET NULL;
ALTER TABLE `go_synonym`
ADD FOREIGN KEY(`db_object_id`) REFERENCES `go_gene_product`(`db_object_id`)
ON UPDATE NO ACTION ON DELETE CASCADE;
ALTER TABLE `go_annotation`
ADD FOREIGN KEY(`db_object_id`) REFERENCES `go_gene_product`(`db_object_id`)
ON UPDATE NO ACTION ON DELETE CASCADE;
ALTER TABLE `go_annotation`
ADD FOREIGN KEY(`go_id`) REFERENCES `go_term`(`go_id`)
ON UPDATE NO ACTION ON DELETE NO ACTION;
ALTER TABLE `go_with_from`
ADD FOREIGN KEY(`annotation_id`) REFERENCES `go_annotation`(`annotation_id`)
ON UPDATE NO ACTION ON DELETE CASCADE;
ALTER TABLE `go_taxon`
ADD FOREIGN KEY(`annotation_id`) REFERENCES `go_annotation`(`annotation_id`)
ON UPDATE NO ACTION ON DELETE CASCADE;
ALTER TABLE `unresolved_value`
ADD FOREIGN KEY(`analysis_id`) REFERENCES `analysis`(`analysis_id`)
ON UPDATE NO ACTION ON DELETE CASCADE;
ALTER TABLE `collaborator_gene`
ADD FOREIGN KEY(`gene_accession_id`) REFERENCES `gene`(`gene_accession_id`)
ON UPDATE CASCADE ON DELETE NO ACTION;