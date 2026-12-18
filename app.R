#
# Link to project results: 
# https://ergunyagmurkaya-relgdppc.share.connect.posit.cloud

# Link to GitHub repo:
# https://github.com/ergunyagmurkaya/RelGDPPC


library(shiny)
library(shinythemes)
library(dplyr)
library(ggplot2)
library(ggrepel)
library(rhandsontable)
library(shinyjs)
library(later)

# renv::install("ggrepel")
# renv::snapshot()
# observe({  print(selected_data1()) })

wb_data <- readRDS("data/world_bank_data.rds") 

wb_indicator_name <- attr(wb_data, "indicator_name")
wb_indicator_description <- attr(wb_data, "indicator_description")
wb_download_date <- attr(wb_data, "download_date")

wb_countries <- wb_data %>%
  filter(
    region != "Aggregates" | iso3c == "WLD",
    !is.na(iso3c),
    iso3c != ""
  ) %>%
  transmute(
    country.id = iso3c,
    country = country,
    year = as.integer(year),
    gdppc,
    population
  ) %>%
  arrange(country.id, year)

population_reference_year <- wb_countries %>%
  filter(
    country.id == "WLD",
    !is.na(population)
  ) %>%
  summarise(year = max(as.integer(year))) %>% 
  pull(year)

global_mean <- wb_countries %>%
  filter(country.id == "WLD") %>%
  select(year, global_mean = gdppc)

wb_countries_relative <- wb_countries %>%
  left_join(global_mean, by = "year") %>%
  mutate(relgdppc = gdppc / global_mean)

top_10_countries <- wb_countries %>%
  filter(
    country.id != "WLD",
    year == population_reference_year,
    !is.na(population)
  ) %>%
  arrange(desc(population)) %>%
  slice_head(n = 10)

flag_weighted_palette <- readRDS("flag_weighted_palette.rds")
all_country_colors <- setNames(
  flag_weighted_palette$unified_hex,
  flag_weighted_palette$iso_alpha3
)

# Define available World Bank year range (for validation)

wb_year_range <- range(
  wb_countries$year[is.finite(wb_countries$gdppc)],
  na.rm = TRUE
)

# Define the UI 
ui <- fluidPage(
  theme = shinytheme ("superhero"),
  shinyjs::useShinyjs(),
  tags$head(
    tags$link(
      rel = "stylesheet",
      type = "text/css",
      href = "RelGDPPC.css"
    )),

# Titles
    titlePanel("Compare Relative GDP per Capita"),
    h5(
      paste0(
        "An Interactive Tool for Comparing User-Defined Values with ",
        wb_indicator_name,
        ", Relative to the Global Mean"
      )
    ), # End of h5
    br(),
navbarPage(
  
  title = NULL,
  id = "main_tabs",
  selected = "relative_gdp",
  collapsible = TRUE,
  position = "static-top",
  
  tabPanel(
    title = "Information",
    value = "info",
    icon = icon("info-circle"),
    
    # Information content
    h3("Indicators"),
    h4("NY.GDP.PCAP.PP.KD:", wb_indicator_name),
    p(wb_indicator_description),
    a(
      "Source: World Bank – Indicator NY.GDP.PCAP.PP.KD Metadata",
      href = "https://databank.worldbank.org/metadataglossary/world-development-indicators/series/NY.GDP.PCAP.PP.KD",
      target = "_blank",
      rel = "noopener noreferrer"
    ),
    h4("SP.POP.TOTL: Population, total", style = "margin-top: 20px;"),
    p("Total population is based on the de facto definition of population, which counts all residents regardless of legal status or citizenship. The values shown are midyear estimates."),
    a(
      "Source: World Bank – Indicator SP.POP.TOTL Metadata",
      href = "https://databank.worldbank.org/metadataglossary/world-development-indicators/series/SP.POP.TOTL",
      target = "_blank",
      rel = "noopener noreferrer"
    ),
    h3("Methods", style = "margin-top: 50px;"),
    p("GM - Global Mean: It is the population-weighted mean of GDP per Capita. The World Bank provides it in the NY.GDP.PCAP.PP.KD as COUNTRY = World and COUNTRY.ID = WLD.", br(),
      "In the 'GDP per Capita' tab, GDP per capita is displayed alongside the Global Mean over the years.", br(),
      "Later, GDP per capita is divided by the Global Mean for each year, creating the GDP per Capita relative to Global Mean, referred to as Relative GDP per Capita.", br(),
      p(style = "
    background-color: #354b60;
    padding: 15px;
    border-radius: 5px;
    text-align: center;
    font-size: 16px;  ",
        strong("Relative GDP per Capita = GDP per Capita / Global Mean")),
      "In the 'Relative GDP per Capita' tab, Relative GDP per Capita is displayed, and GM is used a reference value of 1.",br(),
      "In the 'Custom Data Comparison' tab, User-defined data can be compared with these indicators.", br(),
      paste0("The top 10 most populous countries are selected based on their population in ", population_reference_year, ".")),
    h3("Disclaimer", style = "margin-top: 50px;"),
    p("This Shiny App is made for learning purposes. It may contain mistakes. Work in progress...", br(), "Data received from the World Bank on", wb_download_date), 
    p(
      "The R source code is available at:",
      a(
        "GitHub – RelGDPPC",
        href = "https://github.com/ergunyagmurkaya/RelGDPPC",
        target = "_blank",
        rel = "noopener noreferrer"
      )
    ),
    h3("License", style = "margin-top: 50px;"),
    p("Copyright © 2026 Ergun Yagmurkaya."),
    p("This application is licensed under the GNU Affero General Public License v3.0."),
    h3("Contact", style = "margin-top: 50px;"),
    p("For questions, suggestions or feedback, please contact me via email at ergun.yagmurkaya@gmail.com"),
    a("Click to send an e-Mail", href = "mailto:ergun.yagmurkaya@gmail.com?subject=Question%20about%20the%20Shiny%20app%20RelGDPPC&body=Hello,"),
    br(), br()
    
  ),
  
  tabPanel(
    title = "GDP per Capita",
    value = "gdp",
    icon = icon("chart-bar"),
    
    sidebarPanel( width = 3,
                  class = "checkbox-scrollable",
                  tags$p("At page-load, the top 10 most populous countries are selected based on the populations in", population_reference_year),
                  tags$h3("Filters:"),
                  sliderInput(
                    inputId = "year_range_1",
                    label = "Select year range:",
                    min = min(wb_countries$year, na.rm = TRUE),
                    max = max(wb_countries$year, na.rm = TRUE),
                    value = range(wb_countries$year, na.rm = TRUE),
                    step = 1,
                    sep = ""
                  ),
                  checkboxGroupInput(
                    "checkbox_group_1", 
                    "Countries", 
                    choices = setNames(
                      unique(wb_countries$country.id),
                      unique(paste(
                        wb_countries$country.id,
                        wb_countries$country,
                        sep = " - "
                      )
                    )),
                    selected = c(top_10_countries$country.id, "WLD")
                  ) # End of checkboxGroupInput 
    ), # End of sidebarPanel 
    
    mainPanel(width = 9,
               h3("GDP per Capita and Global Mean"), 
               plotOutput("gdppc_long")
    ) # End of mainPanel
    
  ),
  
  tabPanel(
    title = "Relative GDP per Capita",
    value = "relative_gdp",
    icon = icon("chart-line"),
    
    sidebarPanel(width = 3,
                 class = "checkbox-scrollable",
                 tags$p("At page-load, the top 10 most populous countries are selected based on the populations in", population_reference_year),
                 tags$h3("Filters:"),
                 sliderInput(
                   inputId = "year_range_2",
                   label = "Select year range:",
                   min = min(wb_countries_relative$year, na.rm = TRUE),
                   max = max(wb_countries_relative$year, na.rm = TRUE),
                   value = range(wb_countries_relative$year, na.rm = TRUE),
                   step = 1,
                   sep = ""
                 ),
                 checkboxGroupInput(
                   "checkbox_group_2",
                   "Countries",
                   choices = setNames(
                     unique(wb_countries_relative$country.id),
                     unique(paste(
                       wb_countries_relative$country.id,
                       wb_countries_relative$country,
                       sep = " - "
                     ))
                   ),
                   selected = c(top_10_countries$country.id, "WLD")
                 ) # End of checkboxGroupInput
    ), # End of sidebarPanel
    
    mainPanel(width = 9,
              h3("Relative GDP per Capita"),
              plotOutput("relgdppc_long")
    ) # End of mainPanel
  ), # End of tabPanel Relavtive GDP per Capita
  
  tabPanel(
    title = "Custom Data Comparison",
    value = "custom",
    icon = icon("table"),
    
    sidebarPanel(
      width = 3,
      div(
        h3("Input"),
        p(paste0(
          "Please insert at least two years and values to compare. ",
          "Available years: ",
          wb_year_range[1], "–", wb_year_range[2], "."
        )),
        
        rHandsontableOutput(
          "user_input_table",
          width = "100%"
        ),
        
        div(
          class = "year-buttons",
          actionButton(
            "add_year",
            "Add year",
            icon = icon("plus"),
            class = "btn-primary"
          ),
          actionButton(
            "delete_year",
            "Delete year",
            icon = icon("trash"),
            class = "btn-danger"
          )
        )
      ), # End of Input division
      
      hr(),
      h3("Filters:"),
      h4("You can select multiple countries."),
      selectizeInput(
        inputId = "checkbox_group_3",
        label = "Countries",
        choices = setNames(
          unique(wb_countries$country.id[
            wb_countries$country.id != "WLD"
          ]),
          unique(paste(
            wb_countries$country.id[
              wb_countries$country.id != "WLD"
            ],
            wb_countries$country[
              wb_countries$country.id != "WLD"
            ],
            sep = " - "
          ))
        ),
        selected = NULL,
        multiple = TRUE,
        width = "100%",
        options = list(
          placeholder = "Search and select countries",
          plugins = list("remove_button")
        )
      )
    ), # End of sidebarPanel
    
    mainPanel(
      width = 9,
      
      wellPanel(
        class = "well",
        h4("Select comparison method:"),
        
        fluidRow(
          column(
            width = 6,
            checkboxInput(
              "compare_absolute",
              "Compare with GDP per Capita and Global Mean",
              value = TRUE
            )
          ),
          column(
            width = 6,
            checkboxInput(
              "compare_relative",
              "Compare with Relative GDP per Capita",
              value = FALSE
            )
          )
        )
      ),
      
      plotOutput(
        "user_input_graph",
        height = "700px"
      )
    ) # End of mainPanel
  ) # End of tabPanel Custom Data Comparison
    
) # End of navbarPage

) # End of fluidPage


server <- function(input, output, session) {

## Tab 2 - GDP per Capita

output$gdppc_long <- renderPlot({    
  selected_data1 <- wb_countries %>%
    dplyr::filter(
      country.id %in% input$checkbox_group_1,
      year >= input$year_range_1[1],
      year <= input$year_range_1[2]
    )
  last_values1 <- selected_data1 %>%
    dplyr::filter(!is.na(gdppc)) %>%
    group_by(country.id) %>%
    filter(year == max(year, na.rm = TRUE)) %>%
    ungroup()
  
  ggplot(selected_data1, aes(
    x = year,
    y = gdppc,
    color = country.id,
    group = country.id
  )) +
    geom_line(aes(linewidth = country.id == "WLD")) +
    scale_linewidth_manual(
      values = c("FALSE" = 0.5, "TRUE" = 1),
      guide = "none"
    ) +
    scale_color_manual(values = all_country_colors) +
    geom_text_repel(
      data = last_values1,
      aes(label = ifelse(country.id == "WLD", "GM", country.id)),
      direction = "y",
      hjust = 0,
      nudge_x = 1,
      force_pull = 5,
      box.padding = 0.15, 
      point.padding = 0.1,
      max.overlaps = Inf,
      max.time = 2,
      segment.color = NA,
      show.legend = FALSE
    ) +
    scale_x_continuous(
      expand = expansion(mult = c(0.02, 0.02))
    ) +
    scale_y_continuous(
      labels = scales::label_number(
        big.mark = ".",
        decimal.mark = ","
      )
    ) +
    coord_cartesian(clip = "off") +
    labs(
      x = "Year",
      y = "GDP per Capita",
      title = "GDP per Capita and Global Mean"
    ) +
    theme(legend.position = "none")
  
}, height = 700, res = 96) 

## Tab 3 - Relative GDP per Capita

output$relgdppc_long <- renderPlot({
  
  selected_data2 <- wb_countries_relative %>%
    dplyr::filter(
      country.id %in% input$checkbox_group_2,
      year >= input$year_range_2[1],
      year <= input$year_range_2[2]
    )
  
  last_values2 <- selected_data2 %>%
    dplyr::filter(!is.na(relgdppc)) %>%
    group_by(country.id) %>%
    filter(year == max(year, na.rm = TRUE)) %>%
    ungroup()
  
  ggplot(selected_data2, aes(
    x = year,
    y = relgdppc,
    color = country.id,
    group = country.id
  )) +
    geom_line(aes(linewidth = country.id == "WLD")) +
    scale_linewidth_manual(
      values = c("FALSE" = 0.5, "TRUE" = 1),
      guide = "none"
    ) +
    scale_color_manual(values = all_country_colors) +
    geom_text_repel(
      data = last_values2,
      aes(label = ifelse(country.id == "WLD", "GM", country.id)),
      direction = "y",
      hjust = 0,
      nudge_x = 1,
      force_pull = 5,
      box.padding = 0.15, 
      point.padding = 0.1,
      max.overlaps = Inf,
      max.time = 2,
      segment.color = NA,
      show.legend = FALSE
    ) +
    scale_x_continuous(
      expand = expansion(mult = c(0.02, 0.02))
    ) +
    scale_y_continuous(
      labels = scales::label_number(
        big.mark = ".",
        decimal.mark = ","
      )
    ) +
    coord_cartesian(clip = "off") +
    labs(
      x = "Year",
      y = "Relative GDP per Capita",
      title = "GDP per Capita Relative to Global Mean"
    ) +
    theme(legend.position = "none")
  
}, height = 700, res = 96)

## Tab 4 - Custom Data Comparison

# Initialize the table

user_data <- reactiveVal(
  data.frame(
    year = c(NA_real_, NA_real_),
    value = c(NA_real_, NA_real_)
  )
)

table_refresh <- reactiveVal(0L)

# Display the editable table

output$user_input_table <- renderRHandsontable({
  
  table_refresh()
  
  rhandsontable(
    isolate(user_data()),
    rowHeaders = FALSE,
    colHeaders = c("Year", "Value"),
    stretchH = "all",
    overflow = "visible",
    selectCallback = TRUE
  ) %>%
    hot_col(
      1,
      type = "numeric",
      format = "0",
      renderer = sprintf("
        function(instance, td, row, col, prop, value, cellproperties) {

          Handsontable.renderers.NumericRenderer.apply(this, arguments);

          var empty = value == null || value === '';
          var year = Number(value);

          var invalid = !empty && (
            !isFinite(year) ||
            year < %d ||
            year > %d ||
            year !== Math.floor(year)
          );

          td.classList.toggle('invalid-year', invalid);

          if (invalid) {
            td.textContent = value;
          }
        }",
                         wb_year_range[1],
                         wb_year_range[2]
      )
    ) %>%
    hot_col(2, type = "numeric", format = "0.00")
  
})

# Save user changes automatically

observeEvent(input$user_input_table, {
  
  updated_data <- hot_to_r(input$user_input_table)
  
  req(is.data.frame(updated_data))
  req(ncol(updated_data) == 2)
  
  names(updated_data) <- c("year", "value")
  
  # Identify invalid years
  
  invalid_years <- !is.na(updated_data$year) & (
    !is.finite(updated_data$year) |
      updated_data$year < wb_year_range[1] |
      updated_data$year > wb_year_range[2] |
      updated_data$year != floor(updated_data$year)
  )
  
  # Display error notification
  
  if (any(invalid_years)) {
    
    showNotification(
      paste0(
        "Please enter whole years between ",
        wb_year_range[1], " and ",
        wb_year_range[2], "."
      ),
      type = "error",
      duration = 5,
      id = "invalid_year_notification"
    )
    
  } else {
    
    removeNotification("invalid_year_notification")
    
  }
  
  # Save updated data
  
  if (!identical(updated_data, user_data())) {
    user_data(updated_data)
  }
}, ignoreInit = TRUE)

# Prevent rapid button clicks

year_buttons_locked <- reactiveVal(FALSE)

lock_year_buttons <- function() {
  
  year_buttons_locked(TRUE)
  
  shinyjs::disable("add_year")
  shinyjs::disable("delete_year")
  
  later::later(function() {
    if (!session$isClosed()) {
      shiny::withReactiveDomain(session, {
        year_buttons_locked(FALSE)
        shinyjs::enable("add_year")
        shinyjs::enable("delete_year")
      })
    }
  }, delay = 0.5)
}

# Store selected row

selected_year_row <- reactiveVal(NULL)

observeEvent(input$user_input_table_select, {
  
  selected_year_row(
    input$user_input_table_select$select$r
  )
  
})

# Add a new row

observeEvent(input$add_year, {
  
  if (isTRUE(year_buttons_locked())) {
    return()
  }
  lock_year_buttons()
  new_row <- data.frame(
    year = NA_real_,
    value = NA_real_
  )
  user_data(
    rbind(user_data(), new_row)
  )
  selected_year_row(NULL)
  table_refresh(table_refresh() + 1L)
}, ignoreInit = TRUE)

# Delete the selected row

observeEvent(input$delete_year, {
  
  if (isTRUE(year_buttons_locked())) {
    return()
  }
  
  current_table <- user_data()
  selected_row <- selected_year_row()
  
  if (is.null(selected_row) ||
      !selected_row %in% seq_len(nrow(current_table))) {
    
    showNotification(
      "Please select a year to delete.",
      type = "warning"
    )
    
    return()
  }
  
  if (nrow(current_table) <= 2) {
    
    showNotification(
      "At least two rows must remain.",
      type = "warning"
    )
    
    return()
  }
  
  lock_year_buttons()
  
  user_data(
    current_table[-selected_row, , drop = FALSE]
  )
  
  selected_year_row(NULL)
  
  table_refresh(table_refresh() + 1L)
  
}, ignoreInit = TRUE)

# Comparison method selection

observeEvent(input$compare_absolute, {
  
  if (isTRUE(input$compare_absolute)) {
    
    updateCheckboxInput(
      session, "compare_relative", value = FALSE
    )
    
  } else if (!isTRUE(input$compare_relative)) {
    
    updateCheckboxInput(
      session, "compare_absolute", value = TRUE
    )
    
  }
  
}, ignoreInit = TRUE)

observeEvent(input$compare_relative, {
  
  if (isTRUE(input$compare_relative)) {
    
    updateCheckboxInput(
      session, "compare_absolute", value = FALSE
    )
    
  } else if (!isTRUE(input$compare_absolute)) {
    
    updateCheckboxInput(
      session, "compare_relative", value = TRUE
    )
    
  }
  
}, ignoreInit = TRUE)

# Validate and prepare user data

valid_user_data <- reactive({
  
  data <- user_data()
  
  # Validate all entered years
  
  entered_years <- data$year[!is.na(data$year)]
  
  validate(
    need(
      all(
        is.finite(entered_years) &
          entered_years >= wb_year_range[1] &
          entered_years <= wb_year_range[2] &
          entered_years == floor(entered_years)
      ),
      paste0(
        "Please enter whole years between ",
        wb_year_range[1], " and ",
        wb_year_range[2], "."
      )
    )
  )
  
  # Remove incomplete rows
  
  data <- data %>%
    filter(!is.na(year), !is.na(value))
  
  # Validate complete observations
  
  validate(
    need(nrow(data) >= 2,
         "Please enter at least two years and values."),
    
    need(all(is.finite(data$value)),
         "Please enter valid numerical values."),
    
    need(!anyDuplicated(data$year),
         "Please remove duplicate years.")
  )
  
  data %>%
    arrange(year)
  
})

# Calculate the user-defined year range

user_year_range <- reactive({
  
  range(valid_user_data()$year)
  
})

# Determine comparison method

relative_mode <- reactive({
  
  isTRUE(input$compare_relative)
  
})

# Create combined data

combined_data <- reactive({
  
  min_year <- user_year_range()[1]
  max_year <- user_year_range()[2]
  
  selected_countries <- c(
    "WLD",
    input$checkbox_group_3
  )
  
  user_input <- valid_user_data()
  
  # Option 1: Absolute comparison
  
  if (!relative_mode()) {
    
    selected_data <- wb_countries %>%
      filter(
        country.id %in% selected_countries,
        year >= min_year,
        year <= max_year
      ) %>%
      select(country.id, year, gdppc)
    
    user_input <- user_input %>%
      transmute(
        country.id = "User input",
        year,
        gdppc = value
      )
    
  }
  
  # Option 2: Relative comparison
  
  else {
    
    selected_data <- wb_countries_relative %>%
      filter(
        country.id %in% selected_countries,
        year >= min_year,
        year <= max_year
      ) %>%
      transmute(
        country.id,
        year,
        gdppc = relgdppc
      )
    
    user_input <- user_input %>%
      left_join(global_mean, by = "year")
    
    validate(
      need(
        all(
          is.finite(user_input$global_mean) &
            user_input$global_mean > 0
        ),
        "Global Mean is missing or invalid for one or more entered years."
      )
    )
    
    user_input <- user_input %>%
      transmute(
        country.id = "User input",
        year,
        gdppc = value / global_mean
      )
    
  }
  
  bind_rows(selected_data, user_input)
  
})
   
# Create comparison graph

output$user_input_graph <- renderPlot({
  
  plot_data <- combined_data()
  
  min_year <- user_year_range()[1]
  max_year <- user_year_range()[2]
  
# Get the first observation of each series
  
first_values <- plot_data %>%
    filter(is.finite(gdppc)) %>%
    group_by(country.id) %>%
    slice_min(year, n = 1, with_ties = FALSE) %>%
    ungroup()
  
# Get the last observation of each series
  
  last_values <- plot_data %>%
    filter(is.finite(gdppc)) %>%
    group_by(country.id) %>%
    slice_max(year, n = 1, with_ties = FALSE) %>%
    ungroup()
  
# Format numerical labels
  
  format_value <- scales::label_number(
    accuracy = if (relative_mode()) 0.01 else 1,
    big.mark = ".",
    decimal.mark = ","
  )
  
# Define colors
  
  plot_colors <- all_country_colors
  plot_colors["User input"] <- "#D55E00"
  
  if (!"WLD" %in% names(plot_colors)) {
    plot_colors["WLD"] <- "#345D85"
  }
  
  # Plot
  
  ggplot(
    plot_data,
    aes(
      x = year,
      y = gdppc,
      color = country.id,
      group = country.id
    )
  ) +
    geom_line(
      linewidth = 1
    ) +
    geom_point(
      data = plot_data %>%
        filter(country.id == "User input"),
      size = 2
    ) +
    
    # Labels for starting values
    
    geom_text_repel(
      data = first_values,
      aes(label = format_value(gdppc)),
      direction = "y",
      hjust = 1,
      nudge_x = -0.02 * (max_year - min_year),
      size = 3.5,
      segment.color = NA,
      show.legend = FALSE
    ) +
    
    # Labels for ending values
    
    geom_text_repel(
      data = last_values,
      aes(label = paste0(
        case_when(
          country.id == "WLD" ~ "GM",
          country.id == "User input" ~ "Input",
          TRUE ~ country.id
        ),
        "\n",
        format_value(gdppc)
      )),
      direction = "y",
      hjust = 0,
      nudge_x = 0.02 * (max_year - min_year),
      size = 3.5,
      segment.color = NA,
      show.legend = FALSE
    ) +
    
    scale_color_manual(
      values = plot_colors,
      labels = function(x) {
        case_when(
          x == "WLD" ~ "Global Mean",
          x == "User input" ~ "Input",
          TRUE ~ x
        )
      }
    ) +
    
    scale_x_continuous(
      breaks = function(x) {
        b <- pretty(c(min_year, max_year), n = 10)
        b[b == floor(b) & b >= min_year & b <= max_year]
      },
      expand = expansion(mult = c(0.12, 0.20))
    ) +
    scale_y_continuous(
      labels = format_value
    ) +
    coord_cartesian(clip = "off") +
    labs(
      title = if (relative_mode()) {
        "Relative GDP per Capita and Input"
      } else {
        "GDP per Capita, Global Mean and Input"
      },
      x = "Year",
      y = if (relative_mode()) {
        "GDP per Capita Relative to Global Mean"
      } else {
        "GDP per Capita"
      },
      color = "Country / Series"
    ) +
    theme_minimal() +
    theme(
      legend.position = "bottom",
      plot.title = element_text(
        hjust = 0.5,
        face = "bold"
      )
    )
}, height = 700, res = 96)
}


# Run the application 
shinyApp(ui = ui, server = server)

# References:
# Git Set-Up: https://happygitwithr.com/
