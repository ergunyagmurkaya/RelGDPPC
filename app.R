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

# renv::install("ggrepel")
# renv::snapshot()
# observe({  print(selected_data1()) })

wb_data <- readRDS("data/world_bank_data.rds") 

wb_indicator_name <- attr(wb_data, "indicator_name")
wb_indicator_description <- attr(wb_data, "indicator_description")
wb_download_date <- attr(wb_data, "download_date")

population_reference_year <- wb_data %>%
  filter(
    iso3c == "WLD",
    !is.na(population)
  ) %>%
  summarise(year = max(as.integer(year))) %>% 
  pull(year)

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
    
    # Existing user-input UI
    
  )
)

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
      max.overlaps = Inf,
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
      max.overlaps = Inf,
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


   
}


# Run the application 
shinyApp(ui = ui, server = server)
