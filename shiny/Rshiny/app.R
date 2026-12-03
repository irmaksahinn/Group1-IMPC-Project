
# IMPC Phenotype Explorer
# Main Shiny application

library(shiny)
library(dplyr)
library(ggplot2)
library(pheatmap)

# Load supporting files
source("R/data.R")
source("R/plots.R")

# Load data
d <- load_impc_data()

task_1 <- d$analysis
task_2 <- d$analysis
task_3 <- d$analysis

group_data <- d$groups
query_gene <- d$query_gene
all_gene <- d$all_gene
parameter_groups <- d$parameter_groups
alpha <- 0.05

# Prepare clustering matrix
cl_matrix <- d$cl_matrix
query_selected <- d$query_selected


# USER INTERFACE

ui <- fluidPage(
  
  titlePanel("IMPC Phenotype Explorer"),
  
  tabsetPanel(
    
    # TASK 1
    tabPanel(
      "Gene knockout",
      
      sidebarLayout(
        sidebarPanel(
          
          radioButtons(
            "gene_mode",
            "Gene selection mode:",
            choices = c(
              "Query genes" = "query",
              "All genes" = "all"
            ),
            selected = "query"
          ),
          
          selectizeInput(
            "gene",
            "Select gene symbol:",
            choices = query_gene,
            selected = query_gene[1]
          ),
          
          uiOutput("alleleUI"),
          
          selectInput(
            "phenotype_group",
            "Select parameter group:",
            choices = c("All phenotypes", parameter_groups)
          ),
          
          radioButtons(
            "display",
            "Display options:",
            choices = c(
              "Top 20 analysis records" = "top",
              "All available analysis records" = "all"
            ),
            selected = "top"
          )
        ),
        
        mainPanel(
          plotOutput("phenotypePlot", height = "auto")
        )
      )
    ),
    
    
    # TASK 2
    tabPanel(
      "Phenotype comparison",
      
      sidebarLayout(
        sidebarPanel(
          
          radioButtons(
            "gene_mode2",
            "Gene selection mode:",
            choices = c(
              "Query genes" = "query",
              "All genes" = "all"
            ),
            selected = "query"
          ),
          
          selectInput(
            "parameter_group2",
            "Select parameter group:",
            choices = c("All phenotypes", parameter_groups)
          ),
          
          selectInput(
            "phenotype",
            "Select phenotype:",
            choices = NULL
          ),
          
          selectInput(
            "parameter",
            "Select parameter ID:",
            choices = NULL
          ),
          
          radioButtons(
            "display2",
            "Display options:",
            choices = c(
              "Top 20 analysis records" = "top",
              "All available analysis records" = "all"
            ),
            selected = "all"
          )
        ),
        
        mainPanel(
          plotOutput("knockoutPlot", height = "auto")
        )
      )
    ),
    
    
    # TASK 3
    tabPanel(
      "Gene clustering",
      
      sidebarLayout(
        sidebarPanel(
          
          radioButtons(
            "gene_mode3",
            "Gene selection mode:",
            choices = c(
              "Query genes" = "query",
              "All genes" = "all"
            ),
            selected = "query"
          ),
          
          selectInput(
            "parameter_group3",
            "Select parameter group:",
            choices = c("All phenotypes", parameter_groups)
          ),
          
          conditionalPanel(
            condition = "input.gene_mode3 == 'all'",
            
            numericInput(
              "n_genes",
              "Number of genes:",
              value = 12,
              min = 2,
              max = max(2, nrow(cl_matrix))
            ),
            
            numericInput(
              "n_phenotypes",
              "Number of phenotypes:",
              value = 20,
              min = 2,
              max = max(2, ncol(cl_matrix))
            )
          ),
          
          conditionalPanel(
            condition = "input.gene_mode3 == 'query'",
            
            helpText(
              "Five query genes are included in the analysis."
            ),
            
            helpText(
              "Phenotypes tested in at least two query genes are selected."
            )
          ),
          
          helpText(
            "Missing phenotype scores are retained and shown in grey."
          )
        ),
        
        mainPanel(
          h3("Clustering summary"),
          textOutput("cluster_summary"),
          
          h3("Phenotype score heatmap"),
          plotOutput("clusterPlot", height = "auto")
        )
      )
    )
  )
)


# SERVER

server <- function(input, output, session) {
  
  
  # TASK 1: GENE KNOCKOUT
  
  
  observeEvent(input$gene_mode, {
    
    genes <- if (input$gene_mode == "query") {
      query_gene
    } else {
      all_gene
    }
    
    updateSelectizeInput(
      session,
      "gene",
      choices = genes,
      selected = genes[1],
      server = TRUE
    )
  })
  
  
  available_alleles <- reactive({
    
    req(input$gene)
    
    task_1 %>%
      filter(gene_symbol == input$gene) %>%
      filter(
        !is.na(allele_symbol),
        allele_symbol != ""
      ) %>%
      pull(allele_symbol) %>%
      unique()
  })
  
  
  output$alleleUI <- renderUI({
    
    alleles <- available_alleles()
    
    if (length(alleles) > 1) {
      
      selectInput(
        "allele",
        "Select mutant allele:",
        choices = alleles
      )
      
    } else if (length(alleles) == 0) {
      
      helpText("No valid allele information available.")
      
    } else {
      
      NULL
    }
  })
  
  
  selected_allele <- reactive({
    
    alleles <- available_alleles()
    
    validate(
      need(
        length(alleles) > 0,
        "No valid allele information available."
      )
    )
    
    if (length(alleles) == 1) {
      return(alleles[1])
    }
    
    req(input$allele)
    req(input$allele %in% alleles)
    
    input$allele
  })
  
  
  output$phenotypePlot <- renderPlot({
    
    req(
      input$gene,
      input$display,
      input$phenotype_group
    )
    
    plot_gene(
      data = task_1,
      groups = group_data,
      gene = input$gene,
      allele = selected_allele(),
      phenotype_group = input$phenotype_group,
      display = input$display,
      alpha = alpha
    )
    
  }, height = function() {
    
    if (is.null(input$display) ||
        input$display == "top") {
      return(600)
    }
    
    allele <- tryCatch(
      selected_allele(),
      error = function(e) NULL
    )
    
    if (is.null(allele)) {
      return(600)
    }
    
    plot_data <- task_1 %>%
      filter(
        gene_symbol == input$gene,
        allele_symbol == allele,
        !is.na(pvalue),
        pvalue > 0
      )
    
    if (input$phenotype_group != "All phenotypes") {
      
      group_ids <- group_data %>%
        filter(group_name == input$phenotype_group) %>%
        pull(analysis_id) %>%
        unique()
      
      plot_data <- plot_data %>%
        filter(analysis_id %in% group_ids)
    }
    
    max(
      600,
      n_distinct(plot_data$parameter_name) * 25 + 150
    )
  })
  
  
  # TASK 2: PHENOTYPE COMPARISON
  
  
  group_data2 <- reactive({
    
    req(input$gene_mode2, input$parameter_group2)
    
    dat <- task_2
    
    if (input$gene_mode2 == "query") {
      dat <- dat %>%
        filter(gene_symbol %in% query_gene)
    }
    
    if (input$parameter_group2 != "All phenotypes") {
      
      group_ids <- group_data %>%
        filter(group_name == input$parameter_group2) %>%
        pull(analysis_id) %>%
        unique()
      
      dat <- dat %>%
        filter(analysis_id %in% group_ids)
    }
    
    dat
  })
  
  
  observeEvent(input$gene_mode2, {
    
    groups <- if (input$gene_mode2 == "query") {
      
      group_data %>%
        filter(gene_symbol %in% query_gene) %>%
        pull(group_name) %>%
        unique() %>%
        sort()
      
    } else {
      parameter_groups
    }
    
    updateSelectInput(
      session,
      "parameter_group2",
      choices = c("All phenotypes", groups),
      selected = "All phenotypes"
    )
  })
  
  
  observeEvent(group_data2(), {
    
    phenotype_info <- group_data2() %>%
      filter(
        !is.na(parameter_name),
        parameter_name != "",
        !is.na(parameter_id),
        parameter_id != "",
        !is.na(pvalue),
        pvalue > 0
      ) %>%
      group_by(parameter_name) %>%
      summarise(
        genes = paste(
          sort(unique(gene_symbol)),
          collapse = ", "
        ),
        n_genes = n_distinct(gene_symbol),
        .groups = "drop"
      ) %>%
      arrange(parameter_name)
    
    if (input$gene_mode2 == "query") {
      
      phenotypes <- setNames(
        phenotype_info$parameter_name,
        paste0(
          phenotype_info$parameter_name,
          " (",
          phenotype_info$genes,
          ")"
        )
      )
      
    } else {
      
      phenotypes <- setNames(
        phenotype_info$parameter_name,
        paste0(
          phenotype_info$parameter_name,
          " (",
          phenotype_info$n_genes,
          " genes)"
        )
      )
    }
    
    updateSelectInput(
      session,
      "phenotype",
      choices = phenotypes,
      selected = head(phenotypes, 1)
    )
  })
  
  
  observeEvent(
    list(input$phenotype, group_data2()),
    {
      
      parameters <- group_data2() %>%
        filter(
          parameter_name %in% input$phenotype,
          !is.na(parameter_id),
          parameter_id != "",
          !is.na(pvalue),
          pvalue > 0
        ) %>%
        pull(parameter_id) %>%
        unique() %>%
        sort()
      
      updateSelectInput(
        session,
        "parameter",
        choices = parameters,
        selected = head(parameters, 1)
      )
    }
  )
  
  
  output$knockoutPlot <- renderPlot({
    
    req(
      input$phenotype,
      input$parameter,
      input$display2
    )
    
    plot_phenotype(
      data = group_data2(),
      phenotype = input$phenotype,
      parameter = input$parameter,
      alpha = alpha,
      gene_mode = input$gene_mode2,
      query_gene = query_gene,
      display = input$display2
    )
    
  }, height = function() {
    
    if (is.null(input$gene_mode2) ||
        input$gene_mode2 == "query") {
      return(400)
    }
    
    if (is.null(input$display2) ||
        input$display2 == "top") {
      return(600)
    }
    
    plot_data <- group_data2() %>%
      filter(
        parameter_name %in% input$phenotype,
        parameter_id %in% input$parameter,
        !is.na(pvalue),
        pvalue > 0
      )
    
    max(
      600,
      n_distinct(plot_data$gene_symbol) * 25 + 150
    )
  })
  
  
  # TASK 3: GENE CLUSTERING
  
  
  selected_matrix <- reactive({
    
    req(input$gene_mode3, input$parameter_group3)
    
    mat <- if (input$gene_mode3 == "query") {
      query_selected
    } else {
      cl_matrix
    }
    
    if (input$parameter_group3 != "All phenotypes") {
      
      group_parameters <- group_data %>%
        filter(group_name == input$parameter_group3) %>%
        pull(parameter_id) %>%
        unique()
      
      mat <- mat[
        ,
        colnames(mat) %in% group_parameters,
        drop = FALSE
      ]
    }
    
    if (input$gene_mode3 == "query") {
      return(mat)
    }
    
    req(input$n_genes, input$n_phenotypes)
    
    gene_coverage <- rowSums(!is.na(mat))
    
    selected_genes <- head(
      names(
        sort(
          gene_coverage[gene_coverage > 0],
          decreasing = TRUE
        )
      ),
      input$n_genes
    )
    
    mat <- mat[selected_genes, , drop = FALSE]
    
    phenotype_coverage <- colSums(!is.na(mat))
    
    selected_phenotypes <- head(
      names(
        sort(
          phenotype_coverage[phenotype_coverage > 0],
          decreasing = TRUE
        )
      ),
      input$n_phenotypes
    )
    
    mat[
      ,
      selected_phenotypes,
      drop = FALSE
    ]
  })
  
  
  output$cluster_summary <- renderText({
    
    mat <- selected_matrix()
    
    paste(
      "Number of genes:", nrow(mat),
      "| Number of phenotypes:", ncol(mat),
      "| Missing values:", sum(is.na(mat))
    )
  })
  
  
  output$clusterPlot <- renderPlot({
    
    mat <- selected_matrix()
    
    validate(
      need(
        nrow(mat) > 0 && ncol(mat) > 0,
        "No eligible phenotype scores are available."
      )
    )
    
    plot_cluster_heatmap(
      mat = mat,
      data = task_3,
      gene_mode = input$gene_mode3
    )
    
  }, height = function() {
    
    if (input$gene_mode3 == "query") {
      return(300)
    }
    
    650
  })
  
}


# RUN APPLICATION

shinyApp(
  ui = ui,
  server = server
)
