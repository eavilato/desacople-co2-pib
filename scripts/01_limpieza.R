# Panel país-año 2000-2024 con todas las fuentes, tasas de crecimiento
# (diferencias de logaritmos), panel principal (164), subpanel de explicación
# (160, mezcla de la EIA) y subpanel de robustez (79, mezcla del Energy Institute).
# Entrada: data/raw/. Salida: data/processed/panel.rds, data/processed/panel.csv,
# data/processed/ndc.csv, output/tables/cobertura_fuentes.csv,
# output/tables/paises_muestras.csv, output/tables/covariables_pais.csv
# (una fila por país con las covariables fijadas en docs/hipotesis.md).

suppressPackageStartupMessages(library(tidyverse))
source("R/funciones.R")

dir.create("data/processed", showWarnings = FALSE, recursive = TRUE)
dir.create("output/tables", showWarnings = FALSE, recursive = TRUE)

ANIO_INI <- 2000          # primer año del panel (la tasa empieza en 2001)
ANIO_FIN <- 2022          # último año del análisis principal (Maddison llega a 2022)
ANIO_EXT <- 2024          # extensión de sensibilidad con PIB del Banco Mundial
leer <- function(f, ...) read_csv(file.path("data/raw", f), show_col_types = FALSE, ...)

# 1. Base: Our World in Data (CO2 del Global Carbon Budget, PIB de Maddison) ----
co2 <- leer("owid-co2-data.csv") |>
  filter(!is.na(iso_code), !str_starts(iso_code, "OWID"), between(year, 1999, ANIO_EXT)) |>
  transmute(iso3c = iso_code, pais = country, year,
            poblacion = population, pib_maddison = gdp,
            co2_gcb = co2, co2_consumo = consumption_co2,
            co2_carbon = coal_co2, co2_petroleo = oil_co2, co2_gas = gas_co2)

energia <- leer("owid-energy-data.csv") |>
  filter(!is.na(iso_code), !str_starts(iso_code, "OWID"), between(year, 1999, ANIO_EXT)) |>
  transmute(iso3c = iso_code, year,
            fosil_pct_ei = fossil_share_energy,          # Energy Institute
            renov_pct_ei = renewables_share_energy,
            nuclear_pct_ei = nuclear_share_energy,
            carbon_pct_ei = coal_share_energy,
            fosil_elec_pct = fossil_share_elec,          # Ember / Energy Institute
            carbon_intens_elec = carbon_intensity_elec,
            energia_pc_kwh = energy_per_capita,
            energia_por_pib_kwh = energy_per_gdp)

# 2. EIA International: mezcla de energía primaria y CO2 por combustible ----------
eia <- leer("eia-intl-energia.csv") |>
  filter(between(year, 1999, ANIO_EXT)) |>
  transmute(iso3c = iso_code, year,
            energia_eia_qbtu = energia_total_qbtu,
            fosil_pct_eia = pct_seguro(carbon_qbtu + gas_qbtu + petroleo_qbtu, energia_total_qbtu),
            carbon_pct_eia = pct_seguro(carbon_qbtu, energia_total_qbtu),
            gas_pct_eia = pct_seguro(gas_qbtu, energia_total_qbtu),
            petroleo_pct_eia = pct_seguro(petroleo_qbtu, energia_total_qbtu),
            nuclear_pct_eia = pct_seguro(nuclear_qbtu, energia_total_qbtu),
            renov_pct_eia = pct_seguro(renovables_qbtu, energia_total_qbtu),
            exportador_energia = produccion_energia_qbtu / energia_total_qbtu,
            co2_eia = co2_mt)

# 3. Banco Mundial: WDI y WGI ---------------------------------------------------
wb <- leer("wb-wdi-wgi.csv") |>
  filter(between(year, 1999, ANIO_EXT)) |>
  transmute(iso3c, year,
            pib_wdi = NY.GDP.MKTP.KD,
            pib_pc_ppa = NY.GDP.PCAP.PP.KD,
            urbano_pct = SP.URB.TOTL.IN.ZS,
            industria_pct = NV.IND.TOTL.ZS,
            manufactura_pct = NV.IND.MANF.ZS,
            servicios_pct = NV.SRV.TOTL.ZS,
            agricultura_pct = NV.AGR.TOTL.ZS,
            comercio_pct = NE.TRD.GNFS.ZS,
            export_comb_pct = TX.VAL.FUEL.ZS.UN,
            rentas_recursos_pct = NY.GDP.TOTL.RT.ZS,
            intensidad_energia = EG.EGY.PRIM.PP.KD,
            elec_fosil_pct_wdi = EG.ELC.FOSL.ZS,
            renov_final_pct = EG.FEC.RNEW.ZS,
            co2_edgar_wdi = EN.GHG.CO2.MT.CE.AR5,
            empleo_industria_pct = SL.IND.EMPL.ZS,
            ied_pct = BX.KLT.DINV.WD.GD.ZS,
            gob_efectividad = GOV_WGI_GE.EST,
            gob_regulacion = GOV_WGI_RQ.EST,
            gob_estado_derecho = GOV_WGI_RL.EST,
            gob_corrupcion = GOV_WGI_CC.EST,
            gob_voz = GOV_WGI_VA.EST,
            gob_estabilidad = GOV_WGI_PV.EST)

# 4. Penn World Table 11.0: PIB real en precios nacionales constantes -----------
pwt <- leer("pwt110.csv") |>
  filter(between(year, 1999, ANIO_EXT)) |>
  transmute(iso3c = countrycode, year, pib_pwt = rgdpna, capital_humano = hc)

# 5. EDGAR 2026: CO2 fósil total (Gg -> Mt) --------------------------------------
edgar <- leer("edgar-co2-fosil-totales.csv") |>
  select(iso3c = Country_code_A3, starts_with("Y_")) |>
  pivot_longer(-iso3c, names_to = "year", values_to = "co2_edgar",
               names_transform = \(x) as.integer(str_remove(x, "Y_"))) |>
  filter(between(year, 1999, ANIO_EXT)) |>
  mutate(co2_edgar = co2_edgar / 1000)

# 6. FMI WEO: crecimiento real del PIB (solo años observados) ---------------------
fmi <- leer("imf-weo.csv") |>
  filter(indicador == "NGDP_RPCH", between(year, 1999, ANIO_EXT)) |>
  transmute(iso3c, year, crec_pib_fmi = log1p(value / 100))

# 7. OWID grapher: precio del carbono, temperatura, democracia, subsidios ---------
grapher <- leer("owid-grapher-politica-clima.csv") |>
  filter(between(year, 1999, ANIO_EXT)) |>
  mutate(serie = recode(serie,
    "emissions-weighted-carbon-price" = "precio_carbono",
    "annual-temperature-anomalies" = "anomalia_temp",
    "liberal-democracy-index" = "democracia_liberal",
    "electoral-democracy-index" = "democracia_electoral",
    "fossil-fuel-subsidies-gdp" = "subsidios_fosiles_pct")) |>
  pivot_wider(names_from = serie, values_from = value)

# 8. Climate Watch: participación de sectores en el CO2 ---------------------------
cw <- leer("climatewatch-emisiones-sector.csv") |>
  filter(gas == "CO2", between(year, 1999, ANIO_EXT),
         sector %in% c("Electricity/Heat", "Transportation", "Manufacturing/Construction",
                       "Building", "Total excluding LULUCF")) |>
  mutate(sector = recode(sector,
    "Electricity/Heat" = "electricidad", "Transportation" = "transporte",
    "Manufacturing/Construction" = "manufactura", "Building" = "edificios",
    "Total excluding LULUCF" = "total")) |>
  select(iso3c, year, sector, value) |>
  pivot_wider(names_from = sector, values_from = value) |>
  transmute(iso3c, year,
            co2_cw = total,
            sector_electricidad_pct = pct_seguro(electricidad, total),
            sector_transporte_pct = pct_seguro(transporte, total),
            sector_manufactura_pct = pct_seguro(manufactura, total),
            sector_edificios_pct = pct_seguro(edificios, total))

# 8b. Extras y bienestar (réplicas de los WDI y del IDH) ---------------------------
extras <- leer("extras-bienestar.csv") |>
  filter(between(year, 1999, ANIO_EXT)) |>
  mutate(serie = recode(serie,
    "eg_imp_cons_zs" = "importaciones_energia_pct",
    "en_atm_pm25_mc_m3" = "pm25",
    "sp_dyn_le00_in" = "esperanza_vida",
    "sh_dyn_mort" = "mortalidad_menores5",
    "hdi_human_development_index" = "idh")) |>
  pivot_wider(names_from = serie, values_from = value)

# Control de calidad de la esperanza de vida. La réplica de los WDI trae series con saltos
# imposibles (República Centroafricana: 49.9 años en 2008, 14.7 en 2009, 46.9 en 2010; 18.8
# en 2022). Un año es "salto" si se aleja más de 10 años de la mediana de sus vecinos (±2 años).
# Una crisis real (Haití 2010, Somalia 2011) da un salto aislado; una serie con 3 o más saltos
# se considera corrupta y se descartan, para ese país, la esperanza de vida, la mortalidad de
# menores de 5 años (con los mismos saltos) y el IDH (que se calcula con la esperanza de vida).
# Con los datos del 28 nov 2026 solo cae República Centroafricana (CAF).
saltos_vida <- extras |>
  filter(!is.na(esperanza_vida)) |> arrange(iso3c, year) |> group_by(iso3c) |>
  mutate(vecinos = map_dbl(year, \(y) median(esperanza_vida[abs(year - y) <= 2 & year != y])),
         salto = abs(esperanza_vida - vecinos) > 10) |>
  summarise(n_saltos = sum(salto, na.rm = TRUE), .groups = "drop")
series_corruptas <- saltos_vida$iso3c[saltos_vida$n_saltos >= 3]
message("Esperanza de vida, mortalidad < 5 e IDH descartados por saltos imposibles: ",
        paste(series_corruptas, collapse = ", "))
extras <- extras |>
  mutate(across(c(esperanza_vida, mortalidad_menores5, idh), \(v) ifelse(iso3c %in% series_corruptas, NA_real_, v)))

# NDC (una fila por país; se usa en la explicación como agrupación)
ndc <- leer("climatewatch-ndc.csv") |>
  select(iso3c, indicador, valor) |>
  distinct(iso3c, indicador, .keep_all = TRUE) |>
  pivot_wider(names_from = indicador, values_from = valor) |>
  rename(ndc_tipo_meta = any_of("ghg_target_type"), ndc_anio_meta = any_of("M_TarYr"))
write_csv(ndc, "data/processed/ndc.csv")

# 9. Unión y tasas de crecimiento -------------------------------------------------
panel <- co2 |>
  left_join(energia, by = c("iso3c", "year")) |>
  left_join(eia, by = c("iso3c", "year")) |>
  left_join(wb, by = c("iso3c", "year")) |>
  left_join(pwt, by = c("iso3c", "year")) |>
  left_join(edgar, by = c("iso3c", "year")) |>
  left_join(fmi, by = c("iso3c", "year")) |>
  left_join(grapher, by = c("iso3c", "year")) |>
  left_join(cw, by = c("iso3c", "year")) |>
  left_join(extras, by = c("iso3c", "year")) |>
  arrange(iso3c, year) |>
  group_by(iso3c) |>
  mutate(
    crec_co2      = dif_log(co2_gcb, year),
    crec_co2_cons = dif_log(co2_consumo, year),
    crec_co2_eia  = dif_log(co2_eia, year),
    crec_co2_edgar = dif_log(co2_edgar, year),
    crec_co2_wdi  = dif_log(co2_edgar_wdi, year),
    crec_pib      = dif_log(pib_maddison, year),
    crec_pib_wdi  = dif_log(pib_wdi, year),
    crec_pib_pwt  = dif_log(pib_pwt, year),
    crec_pob      = dif_log(poblacion, year)
  ) |>
  ungroup() |>
  filter(between(year, ANIO_INI, ANIO_EXT))

# 10. Muestras --------------------------------------------------------------------
completo <- function(d, var, desde = ANIO_INI, hasta = ANIO_FIN) {
  d |> filter(between(year, desde, hasta)) |>
    group_by(iso3c) |>
    summarise(ok = n() == hasta - desde + 1 && all(is.finite(.data[[var]]) & .data[[var]] > 0)) |>
    filter(ok) |> pull(iso3c)
}
paises_164 <- intersect(completo(panel, "co2_gcb"), completo(panel, "pib_maddison"))
paises_79  <- intersect(paises_164, completo(panel, "fosil_pct_ei"))
paises_160 <- intersect(paises_164, completo(panel, "fosil_pct_eia"))

panel <- panel |>
  mutate(muestra_164 = iso3c %in% paises_164,
         muestra_160 = iso3c %in% paises_160,
         muestra_79  = iso3c %in% paises_79)

saveRDS(panel, "data/processed/panel.rds")
write_csv(panel, "data/processed/panel.csv")

muestras <- panel |>
  filter(muestra_164) |>
  distinct(iso3c, pais, muestra_160, muestra_79) |>
  arrange(iso3c)
write_csv(muestras, "output/tables/paises_muestras.csv")

contar_completos <- function(variable, desde, hasta, d) {
  ok <- d |>
    filter(between(year, desde, hasta)) |>
    group_by(iso3c) |>
    summarise(ok = n() == hasta - desde + 1 && all(!is.na(.data[[variable]])), .groups = "drop")
  sum(ok$ok)
}

# 11. Cobertura: países de los 164 con la serie completa en el periodo indicado ---
p164 <- filter(panel, muestra_164)
cobertura <- tribble(
  ~variable,               ~fuente,                          ~desde, ~hasta,
  "co2_gcb",               "Global Carbon Budget (OWID)",    2000, 2022,
  "pib_maddison",          "Maddison Project (OWID)",        2000, 2022,
  "co2_consumo",           "Global Carbon Budget (OWID)",    2000, 2022,
  "fosil_pct_ei",          "Energy Institute (OWID)",        2000, 2022,
  "fosil_pct_eia",         "EIA International",              2000, 2022,
  "co2_eia",               "EIA International",              2000, 2022,
  "fosil_elec_pct",        "Ember / Energy Institute (OWID)", 2000, 2022,
  "pib_wdi",               "Banco Mundial WDI",              2000, 2022,
  "pib_wdi",               "Banco Mundial WDI",              2000, 2024,
  "pib_pwt",               "Penn World Table 11.0",          2000, 2022,
  "pib_pc_ppa",            "Banco Mundial WDI",              2000, 2022,
  "industria_pct",         "Banco Mundial WDI",              2000, 2022,
  "manufactura_pct",       "Banco Mundial WDI",              2000, 2022,
  "urbano_pct",            "Banco Mundial WDI",              2000, 2022,
  "comercio_pct",          "Banco Mundial WDI",              2000, 2022,
  "intensidad_energia",    "Banco Mundial WDI",              2000, 2021,
  "rentas_recursos_pct",   "Banco Mundial WDI",              2000, 2021,
  "renov_final_pct",       "Banco Mundial WDI",              2000, 2021,
  "co2_edgar_wdi",         "EDGAR vía Banco Mundial",        2000, 2022,
  "co2_edgar",             "EDGAR 2026",                     2000, 2022,
  "co2_edgar",             "EDGAR 2026",                     2000, 2024,
  "gob_efectividad",       "Banco Mundial WGI",              2002, 2022,
  "gob_estado_derecho",    "Banco Mundial WGI",              2002, 2022,
  "crec_pib_fmi",          "FMI WEO",                        2000, 2024,
  "anomalia_temp",         "Copernicus ERA5 (OWID)",         2000, 2022,
  "precio_carbono",        "Dolphin y Merkle (OWID)",        2000, 2022,
  "democracia_liberal",    "V-Dem (OWID)",                   2000, 2022,
  "subsidios_fosiles_pct", "UNEP (OWID)",                    2010, 2022,
  "co2_cw",                "Climate Watch",                  2000, 2022,
  "sector_electricidad_pct", "Climate Watch",                2000, 2022,
  "servicios_pct",         "Banco Mundial WDI",              2000, 2022,
  "importaciones_energia_pct", "Banco Mundial WDI (réplica)", 2000, 2022,
  "pm25",                  "Banco Mundial WDI (réplica)",    2000, 2022,
  "esperanza_vida",        "Banco Mundial WDI (réplica)",    2000, 2022,
  "mortalidad_menores5",   "Banco Mundial WDI (réplica)",    2000, 2022,
  "idh",                   "PNUD vía Gapminder",             2000, 2022
) |>
  mutate(paises_164 = pmap_int(list(variable, desde, hasta), contar_completos, d = p164))
write_csv(cobertura, "output/tables/cobertura_fuentes.csv")

# 12. Covariables por país (definición fijada en docs/hipotesis.md) ---------------
# Promedios de 2000 a 2022 con los años disponibles; cambios = promedio 2020-2022
# menos promedio 2000-2002. Sin imputación: un país sin dato queda fuera de esa prueba.
prom <- function(x) if (all(is.na(x))) NA_real_ else mean(x, na.rm = TRUE)
cambio <- function(x, year) prom(x[year >= 2020 & year <= 2022]) - prom(x[year >= 2000 & year <= 2002])
covariables <- panel |>
  filter(muestra_164, between(year, ANIO_INI, ANIO_FIN)) |>
  group_by(iso3c, pais, muestra_160, muestra_79) |>
  summarise(
    # Hipótesis principales (H1 a H5)
    fosil_pct_eia      = prom(fosil_pct_eia),
    rentas_recursos_pct = prom(rentas_recursos_pct),
    democracia_liberal = prom(democracia_liberal),
    servicios_pct      = prom(servicios_pct),
    log_pib_pc_ppa     = log(prom(pib_pc_ppa)),
    # Robustez con el Energy Institute (79 países)
    fosil_pct_ei       = prom(fosil_pct_ei),
    # Extras opcionales (exploratorios)
    importaciones_energia_pct = prom(importaciones_energia_pct),
    cambio_pm25        = cambio(pm25, year),
    # Pregunta aparte: bienestar (no son covariables de beta_i)
    esperanza_vida_2000 = prom(esperanza_vida[year <= 2002]),
    cambio_esperanza_vida = cambio(esperanza_vida, year),
    cambio_log_mortalidad5 = cambio(log(mortalidad_menores5), year),
    idh_2000           = prom(idh[year <= 2002]),
    cambio_idh         = cambio(idh, year),
    .groups = "drop") |>
  mutate(across(where(is.double), \(v) ifelse(is.finite(v), v, NA_real_))) |>
  mutate(muestra_principal = muestra_160 & !is.na(fosil_pct_eia) & !is.na(rentas_recursos_pct) &
           !is.na(democracia_liberal) & !is.na(servicios_pct) & !is.na(log_pib_pc_ppa))
write_csv(covariables, "output/tables/covariables_pais.csv")

message(sprintf("Covariables: %d países con las 5 de las hipótesis principales",
                sum(covariables$muestra_principal)))
message(sprintf("Panel: %d filas; muestras 164 = %d, 160 = %d, 79 = %d",
                nrow(panel), length(paises_164), length(paises_160), length(paises_79)))
