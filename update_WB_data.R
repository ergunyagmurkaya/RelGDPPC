message("Downloading World Bank data...")
dir.create("data", showWarnings = FALSE, recursive = TRUE)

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

# Validate downloaded data

if (!is.data.frame(wb_data) || nrow(wb_data) == 0) {
  stop("World Bank data download failed or returned no data.")
}

if (!all(c("iso2c", "year", "gdppc", "population") %in% names(wb_data))) {
  stop("Required columns are missing.")
}

if (all(is.na(wb_data$gdppc)) || all(is.na(wb_data$population))) {
  stop("Required indicators contain no valid data.")
}

# Compare data coverage with existing data

if (file.exists("data/world_bank_data.rds")) {
  
  old_data <- readRDS("data/world_bank_data.rds")
  
  for (indicator in c("gdppc", "population")) {
    
    old_count <- sum(!is.na(old_data[[indicator]]))
    new_count <- sum(!is.na(wb_data[[indicator]]))
    
    if (new_count < 0.90 * old_count) {
      stop("Substantial data loss detected: ", indicator)
    }
  }
}

# Metadata for NY.GDP.PCAP.PP.KD # to be used in Project title etc.
wb_metadata <- jsonlite::fromJSON(
  "https://api.worldbank.org/v2/indicator/NY.GDP.PCAP.PP.KD?format=json"
)

attr(wb_data, "indicator_name") <- wb_metadata[[2]]$name[1]
attr(wb_data, "indicator_description") <- wb_metadata[[2]]$sourceNote[1]
attr(wb_data, "download_date") <- Sys.Date()

# Validate metadata

for (attribute in c("indicator_name", "indicator_description")) {
  
  value <- attr(wb_data, attribute)
  
  if (length(value) != 1L || is.na(value) || !nzchar(trimws(value))) {
    stop("Missing World Bank metadata: ", attribute)
  }
}

message("World Bank data validation successful.")

# Check whether World Bank data has changed

if (file.exists("data/world_bank_data.rds")) {
  
  old_data <- readRDS("data/world_bank_data.rds")
  
  attr(old_data, "download_date") <- NULL
  
  new_data <- wb_data
  attr(new_data, "download_date") <- NULL
  
  if (identical(old_data, new_data)) {
    message("World Bank data has not changed. No update required.")
    quit(save = "no", status = 0)
  }
}

saveRDS(
  wb_data,
  "data/world_bank_data.rds"
)
message("World Bank data successfully updated.")