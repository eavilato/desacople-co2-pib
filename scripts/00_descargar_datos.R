# Descarga los datos crudos a data/raw/.
#
# Las copias versionadas en el repositorio se descargaron el 27 y 28 de noviembre de 2026.
# Correr este script solo para actualizarlas. Ninguna fuente pide clave de acceso.
# Cada bloque se salta si el archivo ya existe; para forzar la descarga, borrar el archivo
# o poner FORZAR <- TRUE.
#
# Fuentes (ver docs/fuentes-datos.md para variables, licencias y cobertura):
#   OWID co2 y energy ......... github.com/owid
#   EIA International ......... www.eia.gov/opendata/bulk/INTL.zip
#   Banco Mundial WDI y WGI ... api.worldbank.org
#   FMI WEO ................... imf.org/external/datamapper
#   Penn World Table 11.0 ..... dataverse.nl (doi:10.34894/FABVLR)
#   EDGAR 2026 (JRC) .......... jeodpp.jrc.ec.europa.eu
#   OWID grapher .............. precio del carbono, temperatura, V-Dem, subsidios fósiles
#   Climate Watch (WRI) ....... emisiones por sector y contenido de las NDC
#   WDI (réplica open-numbers) . importaciones de energía, PM2.5, esperanza de vida, mortalidad
#   Gapminder systema_globalis . IDH (réplica del PNUD)

suppressPackageStartupMessages({
  library(dplyr); library(tidyr); library(readr); library(purrr); library(jsonlite)
})

FORZAR <- FALSE
dir_raw <- "data/raw"
dir.create(dir_raw, showWarnings = FALSE, recursive = TRUE)
ruta <- function(f) file.path(dir_raw, f)
falta <- function(f) FORZAR || !file.exists(ruta(f))
options(timeout = 600)

# 1. Our World in Data ------------------------------------------------------
owid <- c(
  "owid-co2-data.csv"        = "https://raw.githubusercontent.com/owid/co2-data/master/owid-co2-data.csv",
  "owid-energy-data.csv"     = "https://raw.githubusercontent.com/owid/energy-data/master/owid-energy-data.csv",
  "owid-energy-codebook.csv" = "https://raw.githubusercontent.com/owid/energy-data/master/owid-energy-codebook.csv"
)
for (f in names(owid)) if (falta(f)) download.file(owid[[f]], ruta(f), mode = "wb")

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

# 3. Banco Mundial: WDI y WGI ---------------------------------------------------
wdi_ind <- c(
  "NY.GDP.MKTP.KD", "NY.GDP.MKTP.PP.KD", "NY.GDP.PCAP.KD", "NY.GDP.PCAP.PP.KD", "SP.POP.TOTL",
  "SP.URB.TOTL.IN.ZS", "NV.IND.TOTL.ZS", "NV.IND.MANF.ZS", "NV.SRV.TOTL.ZS", "NV.AGR.TOTL.ZS",
  "NE.TRD.GNFS.ZS", "NE.EXP.GNFS.ZS", "NE.IMP.GNFS.ZS", "TX.VAL.FUEL.ZS.UN", "NY.GDP.TOTL.RT.ZS",
  "NY.GDP.PETR.RT.ZS", "NY.GDP.NGAS.RT.ZS", "NY.GDP.COAL.RT.ZS", "EG.EGY.PRIM.PP.KD",
  "EG.USE.PCAP.KG.OE", "EG.ELC.FOSL.ZS", "EG.ELC.COAL.ZS", "EG.ELC.NGAS.ZS", "EG.ELC.PETR.ZS",
  "EG.ELC.HYRO.ZS", "EG.ELC.NUCL.ZS", "EG.ELC.RNWX.ZS", "EG.FEC.RNEW.ZS", "EG.ELC.ACCS.ZS",
  "EN.GHG.CO2.MT.CE.AR5", "EN.GHG.CO2.PC.CE.AR5", "EN.GHG.ALL.MT.CE.AR5", "SL.IND.EMPL.ZS",
  "BX.KLT.DINV.WD.GD.ZS", "NY.GDP.DEFL.KD.ZG"
)
# WGI vive en la fuente 3 y sus códigos llevan el prefijo GOV_WGI_
wgi_ind <- paste0("GOV_WGI_", c("GE", "RQ", "RL", "CC", "VA", "PV"), ".EST")

wb_indicador <- function(ind, fuente = NULL, desde = 1990) {
  url <- sprintf("https://api.worldbank.org/v2/country/all/indicator/%s?format=json&date=%d:2025&per_page=20000%s",
                 ind, desde, if (is.null(fuente)) "" else paste0("&source=", fuente))
  j <- fromJSON(url)
  d <- j[[2]]
  tibble(iso3c = d$countryiso3code, year = as.integer(d$date), indicador = ind, value = d$value) |>
    filter(!is.na(value))
}
if (falta("wb-wdi-wgi.csv") || falta("wb-paises.csv")) {
  paises <- fromJSON("https://api.worldbank.org/v2/country?format=json&per_page=400")[[2]]
  paises <- tibble(iso3c = paises$id, pais = paises$name, region = paises$region$id) |>
    filter(region != "NA") |> select(-region)            # quita agregados regionales
  write_csv(paises, ruta("wb-paises.csv"))
  bind_rows(map(wdi_ind, wb_indicador), map(wgi_ind, wb_indicador, fuente = 3, desde = 1996)) |>
    semi_join(paises, by = "iso3c") |>
    pivot_wider(names_from = indicador, values_from = value) |>
    arrange(iso3c, year) |>
    write_csv(ruta("wb-wdi-wgi.csv"))
}

# 4. FMI, World Economic Outlook (DataMapper; incluye proyecciones) ---------------
if (falta("imf-weo.csv")) {
  imf_ind <- c("NGDP_RPCH", "NGDPD", "NGDPDPC", "PPPGDP", "PPPPC", "PCPIPCH", "LP")
  map(imf_ind, function(ind) {
    v <- fromJSON(paste0("https://www.imf.org/external/datamapper/api/v1/", ind))$values[[ind]]
    v <- v[grepl("^[A-Z]{3}$", names(v))]
    imap(v, \(ys, iso) tibble(iso3c = iso, indicador = ind, year = as.integer(names(ys)),
                              value = unlist(ys))) |> bind_rows()
  }) |> bind_rows() |> write_csv(ruta("imf-weo.csv"))
}

# 5. Penn World Table 11.0 (requiere readxl) ------------------------------------
if (falta("pwt110.csv")) {
  x <- tempfile(fileext = ".xlsx")
  download.file("https://dataverse.nl/api/access/datafile/554105", x, mode = "wb")
  readxl::read_excel(x, sheet = "Data") |> filter(year >= 1990) |> write_csv(ruta("pwt110.csv"))
}

# 6. EDGAR 2026: CO2 fósil por país y por sector (requiere readxl) --------------
if (falta("edgar-co2-fosil-por-sector.csv") || falta("edgar-co2-fosil-totales.csv")) {
  zip <- tempfile(fileext = ".zip"); dir <- tempfile()
  download.file("https://jeodpp.jrc.ec.europa.eu/ftp/jrc-opendata/EDGAR/datasets/EDGAR_2026_GHG/IEA_EDGAR_CO2_1970_2025.zip",
                zip, mode = "wb")
  unzip(zip, exdir = dir)
  x <- file.path(dir, "IEA_EDGAR_CO2_1970_2025.xlsx")
  readxl::read_excel(x, sheet = "IPCC 2006", skip = 8) |> write_csv(ruta("edgar-co2-fosil-por-sector.csv"))
  readxl::read_excel(x, sheet = "TOTALS BY COUNTRY", skip = 8) |> write_csv(ruta("edgar-co2-fosil-totales.csv"))
}

# 7. OWID grapher: política y clima -------------------------------------------
if (falta("owid-grapher-politica-clima.csv")) {
  slugs <- c("emissions-weighted-carbon-price", "annual-temperature-anomalies",
             "liberal-democracy-index", "electoral-democracy-index", "fossil-fuel-subsidies-gdp")
  map(slugs, function(s) {
    d <- read_csv(sprintf("https://ourworldindata.org/grapher/%s.csv?v=1&csvType=full&useColumnShortNames=true", s),
                  show_col_types = FALSE)
    tibble(iso3c = d[[2]], serie = s, year = as.integer(d[[3]]), value = d[[4]])
  }) |> bind_rows() |>
    filter(grepl("^[A-Z]{3}$", iso3c), year >= 1990, !is.na(value)) |>
    write_csv(ruta("owid-grapher-politica-clima.csv"))
}

# 7b. OWID: escalera de Cantril (satisfacción con la vida; World Happiness Report / Gallup World Poll)
if (falta("owid-cantril-ladder.csv")) {
  read_csv("https://ourworldindata.org/grapher/happiness-cantril-ladder.csv?v=1&csvType=full&useColumnShortNames=true",
           show_col_types = FALSE) |> write_csv(ruta("owid-cantril-ladder.csv"))
}

# 8. Climate Watch: emisiones por sector y contenido de las NDC ------------------
if (falta("climatewatch-emisiones-sector.csv")) {
  base <- "https://www.climatewatchdata.org/api/v1/data/historical_emissions?source_ids[]=274&per_page=1000&page="
  filas <- list(); p <- 1
  repeat {
    j <- fromJSON(paste0(base, p), simplifyVector = FALSE)$data
    if (length(j) == 0) break
    filas[[p]] <- map(j, function(s) {
      if (!grepl("^[A-Z]{3}$", s$iso_code3) || !(s$gas %in% c("CO2", "All GHG"))) return(NULL)
      e <- s$emissions
      tibble(iso3c = s$iso_code3, sector = s$sector, gas = s$gas, unit = s$unit,
             year = map_int(e, "year"), value = map_dbl(e, \(x) x$value %||% NA_real_))
    }) |> bind_rows()
    p <- p + 1
  }
  bind_rows(filas) |> filter(!is.na(value)) |> write_csv(ruta("climatewatch-emisiones-sector.csv"))
}
if (falta("climatewatch-ndc.csv")) {
  inds <- fromJSON("https://www.climatewatchdata.org/api/v1/data/ndc_content/indicators")$data
  quiero <- c("mitigation_contribution_type", "ghg_target_type", "ghg_target", "M_TarYr",
              "submission_type", "pledge_type", "lse_target_type")
  inds <- inds[inds$slug %in% quiero, ]
  map2(inds$id, inds$slug, function(id, slug) {
    d <- fromJSON(sprintf("https://www.climatewatchdata.org/api/v1/data/ndc_content?indicator_ids[]=%s&per_page=1000", id))$data
    tibble(iso3c = d$iso_code3, indicador = slug, nombre = d$indicator_name, valor = d$value)
  }) |> bind_rows() |> filter(grepl("^[A-Z]{3}$", iso3c)) |> write_csv(ruta("climatewatch-ndc.csv"))
}

# 9. Extras y bienestar: réplicas en GitHub de los WDI y de Gapminder ------------
# open-numbers replica los WDI completos (actualizado el 18 oct 2026) y el IDH del PNUD.
# Se usan porque se descargan desde cualquier red; los valores son los del Banco Mundial y del PNUD.
if (falta("extras-bienestar.csv")) {
  wdi <- "https://raw.githubusercontent.com/open-numbers/ddf--open_numbers--world_development_indicators/master/datapoints/ddf--datapoints--%s--by--geo--time.csv"
  gm  <- "https://raw.githubusercontent.com/open-numbers/ddf--gapminder--systema_globalis/master/countries-etc-datapoints/ddf--datapoints--%s--by--geo--time.csv"
  series <- c(eg_imp_cons_zs = wdi, en_atm_pm25_mc_m3 = wdi, sp_dyn_le00_in = wdi,
              sh_dyn_mort = wdi, hdi_human_development_index = gm)
  imap(series, function(plantilla, id) {
    d <- read_csv(sprintf(plantilla, id), show_col_types = FALSE)
    tibble(iso3c = toupper(d$geo), serie = id, year = as.integer(d$time), value = d[[id]])
  }) |> bind_rows() |> filter(year >= 1990, !is.na(value)) |> write_csv(ruta("extras-bienestar.csv"))
}

message("Listo. Archivos en ", dir_raw)
