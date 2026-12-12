dir.create("data", showWarnings = FALSE)

wb_data <- WDI::WDI(
  country = "all",
  indicator = c(
    gdppc = "NY.GDP.PCAP.PP.KD",
    population = "SP.POP.TOTL"
  ),
  start = 1990,
  end = as.integer(format(Sys.Date(), "%Y")),
  extra = TRUE
)

# Metadata for NY.GDP.PCAP.PP.KD # to be used in Project title etc.
wb_metadata <- jsonlite::fromJSON(
  "https://api.worldbank.org/v2/indicator/NY.GDP.PCAP.PP.KD?format=json"
)

attr(wb_data, "indicator_name") <- wb_metadata[[2]]$name[1]
attr(wb_data, "indicator_description") <- wb_metadata[[2]]$sourceNote[1]
attr(wb_data, "download_date") <- Sys.Date()

saveRDS(
  wb_data,
  "data/world_bank_data.rds"
)