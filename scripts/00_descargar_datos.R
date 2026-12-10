# Descarga los datos crudos a data/raw/.
#
# Las copias versionadas en el repositorio se descargaron el 27 y 28 de noviembre de 2026.
# Correr este script solo para actualizarlas. Ninguna fuente pide clave de acceso.
# Cada bloque se salta si el archivo ya existe; para forzar la descarga, borrar el archivo
# o poner FORZAR <- TRUE.
#
# Fuentes (ver docs/fuentes-datos.md):
#   OWID co2 ................... CO2 territorial y de consumo, PIB (Maddison), población
#   EIA International .......... mezcla de energía primaria (proporción de fósiles)
#   Banco Mundial WDI .......... PIB per cápita PPA
#   Penn World Table 11.0 ...... índice de capital humano (educación)
#   WDI (réplica open-numbers) . esperanza de vida, mortalidad de menores de 5 años
#   Gapminder systema_globalis . IDH (réplica del PNUD)
#   OWID grapher ............... escalera de Cantril (World Happiness Report)

suppressPackageStartupMessages({
  library(dplyr); library(tidyr); library(readr); library(purrr); library(jsonlite)
})

FORZAR <- FALSE
dir_raw <- "data/raw"
dir.create(dir_raw, showWarnings = FALSE, recursive = TRUE)
ruta <- function(f) file.path(dir_raw, f)
falta <- function(f) FORZAR || !file.exists(ruta(f))
options(timeout = 600)

# 1. Our World in Data: CO2, PIB y población ------------------------------------
if (falta("owid-co2-data.csv"))
  download.file("https://raw.githubusercontent.com/owid/co2-data/master/owid-co2-data.csv",
                ruta("owid-co2-data.csv"), mode = "wb")

# 2. EIA International (energía primaria por combustible y CO2) ---------------
if (falta("eia-intl-energia.csv")) {
  zip <- tempfile(fileext = ".zip")
  download.file("https://www.eia.gov/opendata/bulk/INTL.zip", zip, mode = "wb")
  lineas <- readLines(unz(zip, "INTL.txt"), warn = FALSE)
  series <- c(
    "Total energy consumption"                                  = "energia_total_qbtu",
    "Total energy consumption from coal"                        = "carbon_qbtu",
    "Total energy consumption from natural gas"                 = "gas_qbtu",
    "Total energy consumption from petroleum and other liquids" = "petroleo_qbtu",
    "Total energy consumption from nuclear"                     = "nuclear_qbtu",
    "Total energy consumption from renewables and other"        = "renovables_qbtu",
    "Total energy production"                                   = "produccion_energia_qbtu",
    "CO2 emissions"                                             = "co2_mt",
    "Coal and coke CO2 emissions"                               = "co2_carbon_mt",
    "Consumed natural gas CO2 emissions"                        = "co2_gas_mt",
    "Petroleum and other liquids CO2 emissions"                 = "co2_petroleo_mt"
  )
  unidades <- c(rep("quadrillion Btu", 7), rep("million metric tonnes carbon dioxide", 4))
  # filtro rápido por texto antes de leer JSON
  lineas <- lineas[grepl('"f":"A"', lineas, fixed = TRUE) &
                   grepl("quadrillion Btu|million metric tonnes carbon dioxide", lineas)]
  filas <- map(lineas, function(l) {
    j <- fromJSON(l)
    g <- j$geography
    if (is.null(g) || !grepl("^[A-Z]{3}$", g)) return(NULL)
    m <- regmatches(j$name, regexec("^(.*), ([^,]+), Annual$", j$name))[[1]]
    if (length(m) != 3) return(NULL)
    k <- match(m[2], names(series))
    if (is.na(k) || j$units != unidades[k]) return(NULL)
    d <- j$data
    tibble(iso_code = g, pais_eia = m[3], year = as.integer(d[, 1]),
           variable = series[[k]], value = suppressWarnings(as.numeric(d[, 2])))
  })
  bind_rows(filas) |>
    filter(!is.na(value)) |>
    distinct(iso_code, year, variable, .keep_all = TRUE) |>
    pivot_wider(names_from = variable, values_from = value) |>
    select(iso_code, pais_eia, year, any_of(unname(series))) |>
    arrange(iso_code, year) |>
    write_csv(ruta("eia-intl-energia.csv"))
}

# 3. Banco Mundial: PIB per cápita PPA (dólares internacionales constantes) -------
if (falta("wb-pib-pc-ppa.csv") || falta("wb-paises.csv")) {
  paises <- fromJSON("https://api.worldbank.org/v2/country?format=json&per_page=400")[[2]]
  paises <- tibble(iso3c = paises$id, pais = paises$name, region = paises$region$id) |>
    filter(region != "NA") |> select(-region)            # quita agregados regionales
  write_csv(paises, ruta("wb-paises.csv"))
  d <- fromJSON(paste0("https://api.worldbank.org/v2/country/all/indicator/NY.GDP.PCAP.PP.KD",
                       "?format=json&date=1990:2025&per_page=20000"))[[2]]
  tibble(iso3c = d$countryiso3code, year = as.integer(d$date), pib_pc_ppa = d$value) |>
    filter(!is.na(pib_pc_ppa)) |> semi_join(paises, by = "iso3c") |>
    arrange(iso3c, year) |> write_csv(ruta("wb-pib-pc-ppa.csv"))
}

# 4. Penn World Table 11.0: índice de capital humano (requiere readxl) ------------
if (falta("pwt110-capital-humano.csv")) {
  x <- tempfile(fileext = ".xlsx")
  download.file("https://dataverse.nl/api/access/datafile/554105", x, mode = "wb")
  readxl::read_excel(x, sheet = "Data") |> filter(year >= 1990) |>
    select(countrycode, country, year, hc) |> write_csv(ruta("pwt110-capital-humano.csv"))
}

# 5. Salud y desarrollo: réplicas en GitHub de los WDI y de Gapminder ---------------
# open-numbers replica los WDI completos (actualizado el 18 oct 2026) y el IDH del PNUD.
# Se usan porque se descargan desde cualquier red; los valores son los del Banco Mundial y del PNUD.
if (falta("bienestar-wdi-idh.csv")) {
  wdi <- "https://raw.githubusercontent.com/open-numbers/ddf--open_numbers--world_development_indicators/master/datapoints/ddf--datapoints--%s--by--geo--time.csv"
  gm  <- "https://raw.githubusercontent.com/open-numbers/ddf--gapminder--systema_globalis/master/countries-etc-datapoints/ddf--datapoints--%s--by--geo--time.csv"
  series <- c(sp_dyn_le00_in = wdi, sh_dyn_mort = wdi, hdi_human_development_index = gm)
  imap(series, function(plantilla, id) {
    d <- read_csv(sprintf(plantilla, id), show_col_types = FALSE)
    tibble(iso3c = toupper(d$geo), serie = id, year = as.integer(d$time), value = d[[id]])
  }) |> bind_rows() |> filter(year >= 1990, !is.na(value)) |> write_csv(ruta("bienestar-wdi-idh.csv"))
}

# 6. Escalera de Cantril (satisfacción con la vida; World Happiness Report / Gallup) --
if (falta("owid-cantril-ladder.csv")) {
  read_csv("https://ourworldindata.org/grapher/happiness-cantril-ladder.csv?v=1&csvType=full&useColumnShortNames=true",
           show_col_types = FALSE) |> write_csv(ruta("owid-cantril-ladder.csv"))
}

message("Listo. Archivos en ", dir_raw)
