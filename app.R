#
# Link to project results: 
# https://ergunyagmurkaya-relgdppc.share.connect.posit.cloud


library(shiny)
library(shinythemes)
library(dplyr)

# renv::install("shinyjs")
# renv::snapshot()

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

top_10_countries <- wb_countries %>%
  filter(
    country.id != "WLD",
    year == population_reference_year,
    !is.na(population)
  ) %>%
  arrange(desc(population)) %>%
  slice_head(n = 10)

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
    icon = icon("chart-bar")
    
    # Existing GDP per capita UI
    
  ),
  
  tabPanel(
    title = "Relative GDP per Capita",
    value = "relative_gdp",
    icon = icon("chart-line"),
    
    # Existing relative GDP per capita UI
    
  ),
  
  tabPanel(
    title = "Custom Data Comparison",
    value = "custom",
    icon = icon("table"),
    
    # Existing user-input UI
    
  )
)

) # End of fluidPage


server <- function(input, output, session) {

 
}

# Run the application 
shinyApp(ui = ui, server = server)
