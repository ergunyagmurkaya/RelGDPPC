# RelGDPPC – Relative GDP per Capita

An interactive Shiny application for comparing real GDP per capita (PPP) across countries, both in absolute terms and relative to the global mean, with the option to compare user-defined data.

## Live Application

[Launch RelGDPPC](https://ergunyagmurkaya-relgdppc.share.connect.posit.cloud/)

## Data Source

The application uses data from the World Bank's World Development Indicators (WDI).
Data are downloaded from 1990 onward and stored locally to avoid repeated API requests when running the application.

: Further information is available at:

- [World Bank – GDP per Capita, PPP](https://data.worldbank.org/indicator/NY.GDP.PCAP.PP.KD)

- [World Bank – Population, Total](https://data.worldbank.org/indicator/SP.POP.TOTL)

## Methodology

### Global Mean (GM)

The global mean is the population-weighted global GDP per capita provided by the World Bank under the country code `WLD`.

### Relative GDP per Capita

Relative GDP per capita is calculated by dividing a country's GDP per capita by the global mean for the corresponding year.

\$\$\
\\text{Relative GDP per Capita} =\
\\frac{\\text{GDP per Capita}}{\\text{Global Mean}}\
\$\$

## Disclaimer

This application was developed for learning purposes. It may contain errors and is subject to further development.

## Author

Ergün Yağmurkaya

Questions, suggestions and feedback are welcome.

## License

Copyright (c) 2026 Ergun Yagmurkaya.

The source code of this application is licensed under the
GNU Affero General Public License v3.0 (AGPL-3.0).

See the [LICENSE](LICENSE) file for details.

World Bank data remain subject to their respective terms
of use and licensing conditions.
