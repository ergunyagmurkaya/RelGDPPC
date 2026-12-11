# install.packages("WDI")

library(WDI)

wb_raw <- WDI(
  country = "all",
  indicator = c(
    gdppc = "NY.GDP.PCAP.PP.KD",
    population = "SP.POP.TOTL"
  ),
  start = 1990,
  end = as.integer(format(Sys.Date(), "%Y")),
  extra = TRUE
)

dir.create("data", showWarnings = FALSE)

saveRDS(
  wb_raw,
  "data/world_bank_data.rds"
)