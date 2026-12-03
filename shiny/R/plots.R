
# IMPC Phenotype Explorer
# Plotting functions for all three dashboard tasks

library(ggplot2)
library(dplyr)
library(tidyr)
library(pheatmap)

# Task 1: Phenotype scores for a selected gene
plot_gene <- function(
    data,
    groups,
    gene,
    allele,
    phenotype_group = "All phenotypes",
    display = "top",
    alpha = 0.05
) {
  
  selected_data <- data %>%
    filter(
      gene_symbol == gene,
      allele_symbol == allele
    )
  
  if (phenotype_group != "All phenotypes") {
    group_ids <- groups %>%
      filter(group_name == phenotype_group) %>%
      pull(analysis_id) %>%
      unique()
    
    selected_data <- selected_data %>%
      filter(analysis_id %in% group_ids)
  }
  
  missing_count <- sum(is.na(selected_data$pvalue))
  zero_count <- sum(selected_data$pvalue == 0, na.rm = TRUE)
  
  selected_data <- selected_data %>%
    filter(!is.na(pvalue), pvalue > 0) %>%
    mutate(
      score = -log10(pvalue),
      significance = ifelse(
        pvalue < alpha,
        "Significant",
        "Not significant"
      )
    ) %>%
    arrange(pvalue)
  
  if (display == "top") {
    selected_data <- selected_data %>%
      slice_head(n = 20)
  }
  
  validate_plot <- nrow(selected_data) > 0
  
  if (!validate_plot) {
    return(
      ggplot() +
        annotate(
          "text",
          x = 1,
          y = 1,
          label = paste(
            "No valid phenotype scores available.",
            "\nMissing p-values:", missing_count,
            "| Zero p-values:", zero_count
          )
        ) +
        theme_void()
    )
  }
  
  ggplot(
    selected_data,
    aes(
      x = score,
      y = reorder(parameter_name, score),
      fill = significance
    )
  ) +
    geom_col(width = 0.4) +
    scale_fill_manual(
      values = c(
        "Significant" = "lightgreen",
        "Not significant" = "lightpink"
      )
    ) +
    geom_vline(
      xintercept = -log10(alpha),
      colour = "red",
      linetype = "dashed"
    ) +
    labs(
      title = "Phenotype scores",
      subtitle = paste(allele, "|", phenotype_group),
      x = "-log10(p-value)",
      y = "Phenotype",
      fill = "Significance",
      caption = paste(
        "Missing p-values:", missing_count,
        "| Zero p-values:", zero_count,
        "\nThese records are not plotted."
      )
    ) +
    theme_minimal()
}


# Task 2: Compare phenotype scores across genes
plot_phenotype <- function(
    data,
    phenotype,
    parameter,
    alpha = 0.05,
    gene_mode = "query",
    query_gene = c(
      "Clcnka", "Septin6", "Arhgap23", "Rfx6", "Prdm14"
    ),
    display = "all"
) {
  
  selected_data <- data %>%
    filter(
      parameter_name == phenotype,
      parameter_id == parameter
    )
  
  missing_count <- sum(is.na(selected_data$pvalue))
  zero_count <- sum(selected_data$pvalue == 0, na.rm = TRUE)
  
  selected_data <- selected_data %>%
    filter(!is.na(pvalue), pvalue > 0) %>%
    mutate(
      score = -log10(pvalue),
      significance = ifelse(
        pvalue < alpha,
        "Significant",
        "Not significant"
      )
    ) %>%
    arrange(pvalue)
  
  if (display == "top") {
    selected_data <- selected_data %>%
      slice_head(n = 20)
  }
  
  if (nrow(selected_data) == 0) {
    return(
      ggplot() +
        annotate(
          "text",
          x = 1,
          y = 1,
          label = paste(
            "No valid phenotype scores available.",
            "\nMissing p-values:", missing_count,
            "| Zero p-values:", zero_count
          )
        ) +
        theme_void()
    )
  }
  
  ggplot(
    selected_data,
    aes(
      x = score,
      y = gene_symbol,
      colour = significance
    )
  ) +
    geom_point(
      size = 3,
      alpha = 0.8,
      position = position_jitter(
        height = 0.13,
        width = 0
      )
    ) +
    scale_y_discrete(
      limits = if (gene_mode == "query") {
        rev(query_gene)
      } else {
        NULL
      }
    ) +
    scale_color_manual(
      values = c(
        "Significant" = "lightblue",
        "Not significant" = "orange"
      )
    ) +
    geom_vline(
      xintercept = -log10(alpha),
      colour = "red",
      linetype = "dashed"
    ) +
    labs(
      title = "Statistical scores across knockout models",
      subtitle = paste(
        phenotype,
        "| Parameter ID:", parameter
      ),
      x = "-log10(p-value)",
      y = "Gene symbol",
      colour = "Significance",
      caption = paste(
        "Missing p-values:", missing_count,
        "| Zero p-values:", zero_count,
        "\nThese records are not plotted."
      )
    ) +
    theme_minimal()
}


# Task 3: Prepare a gene clustering matrix
cluster_matrix <- function(data) {
  
  gene_phenotype <- data %>%
    filter(
      !is.na(pvalue),
      pvalue > 0,
      !is.na(parameter_id),
      parameter_id != ""
    ) %>%
    mutate(score = -log10(pvalue)) %>%
    group_by(gene_accession_id, parameter_id) %>%
    summarise(
      score = median(score),
      .groups = "drop"
    )
  
  gene_matrix <- gene_phenotype %>%
    pivot_wider(
      names_from = parameter_id,
      values_from = score
    )
  
  cl_matrix <- as.matrix(gene_matrix[, -1])
  rownames(cl_matrix) <- gene_matrix$gene_accession_id
  
  cl_matrix
}


# Task 3: Draw the clustering heatmap
plot_cluster_heatmap <- function(
    mat,
    data,
    gene_mode = "query"
) {
  
  if (nrow(mat) == 0 || ncol(mat) == 0) {
    return(
      ggplot() +
        annotate(
          "text",
          x = 1,
          y = 1,
          label = "No eligible phenotype scores are available."
        ) +
        theme_void()
    )
  }
  
  gene_dist <- dist(mat, method = "euclidean")
  
  if (nrow(mat) >= 2 && all(is.finite(gene_dist))) {
    gene_cluster <- hclust(
      gene_dist,
      method = "complete"
    )
  } else {
    gene_cluster <- FALSE
  }
  
  gene_labels <- data$gene_symbol[
    match(
      rownames(mat),
      data$gene_accession_id
    )
  ]
  
  gene_labels[is.na(gene_labels)] <- rownames(mat)[is.na(gene_labels)]
  
  pheatmap(
    mat,
    cluster_rows = gene_cluster,
    cluster_cols = FALSE,
    scale = "none",
    breaks = seq(
      0,
      max(1, max(mat, na.rm = TRUE)),
      length.out = 101
    ),
    color = colorRampPalette(
      c("lightblue", "white", "red")
    )(100),
    na_col = "grey",
    labels_row = gene_labels,
    show_colnames = gene_mode == "all",
    border_color = NA,
    main = if (isFALSE(gene_cluster)) {
      "Phenotype Scores (Clustering unavailable)"
    } else {
      "Hierarchical Clustering of Genes"
    }
  )
}
