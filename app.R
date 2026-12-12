#
# Link to project results: 
# https://ergunyagmurkaya-relgdppc.share.connect.posit.cloud


library(shiny)
library(shinythemes)
library(dplyr)

# renv::install("package_name")
# renv::snapshot()

wb_data <- readRDS("data/world_bank_data.rds") 

wb_indicator_name <- attr(wb_data, "indicator_name")
wb_download_date <- attr(wb_data, "download_date")

wb_countries <- wb_data %>%
  filter(
    region != "Aggregates" | iso3c == "WLD",
    !is.na(iso3c),
    iso3c != ""
  ) %>%
  transmute(
    COUNTRY.ID = iso3c,
    COUNTRY = country,
    year = as.integer(year),
    gdppc,
    population
  ) %>%
  arrange(COUNTRY.ID, year)

View(wb_countries)
# Define UI for application that draws a histogram
ui <- fluidPage(
  theme = shinytheme ("spacelab"),

# Titles
    titlePanel("Compare Relative GDP per Capita"),
    h4(
      paste0(
        "An Interactive Tool for Comparing User-Defined Values with ",
        wb_indicator_name,
        ", Relative to the Global Mean"
      )
    ), # End of h4

) # End of fluidPage


server <- function(input, output) {

 
}

# Run the application 
shinyApp(ui = ui, server = server)
