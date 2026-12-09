# Limpieza: panel país-año 2000-2022 y tabla con una fila por país.
# Entrada: data/raw/. Salida: data/processed/panel.rds, output/tables/paises.csv,
# output/tables/muestra.csv (cuántos países entran), excluidos.csv (qué países salen y por qué)
# e incluidos_vs_excluidos.csv (medidas descriptivas de los dos grupos).

suppressPackageStartupMessages(library(tidyverse))
source("R/funciones.R")
dir.create("data/processed", showWarnings = FALSE, recursive = TRUE)
dir.create("output/tables", showWarnings = FALSE, recursive = TRUE)
leer <- function(f) read_csv(file.path("data/raw", f), show_col_types = FALSE)
prom <- function(x) if (all(is.na(x))) NA_real_ else mean(x, na.rm = TRUE)

# 1. CO2 (Global Carbon Budget), PIB (Maddison) y población, vía Our World in Data -----
co2 <- leer("owid-co2-data.csv") |>
  filter(!is.na(iso_code), !str_starts(iso_code, "OWID"), between(year, 2000, 2022)) |>
  transmute(iso3c = iso_code, pais = country, year, poblacion = population,
            pib = gdp, co2 = co2, co2_consumo = consumption_co2)

# 2. Proporción de fósiles en la energía primaria (EIA) --------------------------------
# En la EIA, "renewables and other" incluye el comercio neto de electricidad, que es negativo
# en los exportadores netos (Polonia 2010: los fósiles suman 4.18 quad Btu y el total 4.08).
# Con el total de la EIA como denominador, 193 países-año daban más de 100 %. El denominador
# es la suma de fósiles, nuclear y la parte positiva de "renovables y otros"; el resultado
# queda entre 0 y 100 (pmin solo absorbe el redondeo en países con energía 100 % fósil).
eia <- leer("eia-intl-energia.csv") |>
  filter(between(year, 2000, 2022)) |>
  mutate(fosil = carbon_qbtu + gas_qbtu + petroleo_qbtu,
         primaria = fosil + nuclear_qbtu + pmax(renovables_qbtu, 0)) |>
  transmute(iso3c = iso_code, year, fosil_pct = pmin(100, pct_seguro(fosil, primaria)))
stopifnot(all(is.na(eia$fosil_pct) | between(eia$fosil_pct, 0, 100)))

# 3. Ingreso, educación, salud y bienestar ------------------------------------------------
ingreso <- leer("wb-pib-pc-ppa.csv")
educacion <- leer("pwt110-capital-humano.csv") |> transmute(iso3c = countrycode, year, capital_humano = hc)
salud <- leer("bienestar-wdi-idh.csv") |>
  mutate(serie = recode(serie, sp_dyn_le00_in = "esperanza_vida",
                        sh_dyn_mort = "mortalidad_5", hdi_human_development_index = "idh")) |>
  pivot_wider(names_from = serie, values_from = value)
# Bienestar: promedio 2015-2022, dentro del periodo del desenlace (que termina en 2022).
cantril <- leer("owid-cantril-ladder.csv") |>
  filter(between(year, 2015, 2022)) |>
  group_by(iso3c = code) |> summarise(cantril = mean(cantril_ladder_score), .groups = "drop")

# Control de calidad de la esperanza de vida. La réplica de los WDI trae series con saltos
# imposibles (República Centroafricana: 49.9 años en 2008, 14.7 en 2009, 46.9 en 2010; 18.8
# en 2022). Un año es "salto" si se aleja más de 10 años de la mediana de sus vecinos (±2 años).
# Una crisis real (Haití 2010, Somalia 2011) da un salto aislado; una serie con 3 o más saltos
# se considera corrupta y se descartan, para ese país, la esperanza de vida, la mortalidad de
# menores de 5 años (con los mismos saltos) y el IDH (que se calcula con la esperanza de vida).
# La regla se aplica desde 2000, el periodo del análisis: desde 1990 también marcaba guerras y
# hambrunas reales (Bosnia 1992-93, Somalia 1991-92). Con los datos del 28 nov 2026 solo cae
# República Centroafricana (CAF); Haití, Somalia y Sudán del Sur tienen un salto aislado.
saltos <- salud |>
  filter(!is.na(esperanza_vida), year >= 2000) |> arrange(iso3c, year) |> group_by(iso3c) |>
  mutate(vecinos = map_dbl(year, \(y) median(esperanza_vida[abs(year - y) <= 2 & year != y])),
         salto = abs(esperanza_vida - vecinos) > 10) |>
  summarise(n_saltos = sum(salto, na.rm = TRUE), .groups = "drop")
corruptas <- saltos$iso3c[saltos$n_saltos >= 3]
message("Salud e IDH descartados por saltos imposibles: ", paste(corruptas, collapse = ", "))
salud <- salud |>
  mutate(across(c(esperanza_vida, mortalidad_5, idh), \(v) ifelse(iso3c %in% corruptas, NA_real_, v)))

# 4. Panel y tasas de crecimiento (diferencia de logaritmos) ------------------------------
panel <- co2 |>
  left_join(eia, by = c("iso3c", "year")) |>
  left_join(ingreso, by = c("iso3c", "year")) |>
  left_join(educacion, by = c("iso3c", "year")) |>
  left_join(salud, by = c("iso3c", "year")) |>
  arrange(iso3c, year) |> group_by(iso3c) |>
  mutate(crec_co2 = dif_log(co2, year), crec_pib = dif_log(pib, year)) |>
  ungroup()

# 5. Muestra: países con CO2 y PIB positivos los 23 años de 2000 a 2022 ---------------------
completos <- panel |> group_by(iso3c) |>
  summarise(anios = n(), ok = anios == 23 && all(is.finite(co2) & co2 > 0 & is.finite(pib) & pib > 0),
            .groups = "drop")
muestra <- completos$iso3c[completos$ok]
panel <- filter(panel, iso3c %in% muestra)
saveRDS(panel, "data/processed/panel.rds")

# Países que quedan fuera, con su razón, y comparación descriptiva de incluidos y excluidos.
# El ingreso es el PIB per cápita PPA del Banco Mundial (promedio 2000-22), que existe para
# algunos países sin PIB de Maddison. Población y CO2 son los de OWID en 2022.
pib_pc_wb <- ingreso |> filter(between(year, 2000, 2022)) |>
  group_by(iso3c) |> summarise(pib_pc_ppa = prom(pib_pc_ppa), .groups = "drop")
todos <- co2 |> group_by(iso3c, pais) |>
  summarise(anios_co2 = sum(is.finite(co2) & co2 > 0), anios_pib = sum(is.finite(pib) & pib > 0),
            poblacion_2022 = poblacion[year == 2022][1], co2_2022 = co2[year == 2022][1],
            .groups = "drop") |>
  left_join(pib_pc_wb, by = "iso3c") |>
  mutate(incluido = iso3c %in% muestra, co2_pc_2022 = 1e6 * co2_2022 / poblacion_2022)
excluidos <- todos |> filter(!incluido) |>
  mutate(razon = case_when(
    anios_pib == 0 & anios_co2 == 0 ~ "Sin PIB ni CO2",
    anios_pib == 0 & anios_co2 < 23 ~ "Sin PIB; CO2 incompleto",
    anios_pib == 0 ~ "Sin PIB",
    anios_pib < 23 & anios_co2 < 23 ~ "PIB y CO2 incompletos",
    anios_pib < 23 ~ "PIB incompleto",
    TRUE ~ "CO2 incompleto")) |>
  select(iso3c, pais, razon, anios_co2, anios_pib, poblacion_2022, co2_pc_2022, pib_pc_ppa) |>
  arrange(pais)
stopifnot(nrow(excluidos) + length(muestra) == n_distinct(co2$iso3c))
write_csv(excluidos, "output/tables/excluidos.csv")
print(count(excluidos, razon))
q <- \(x, p) unname(quantile(x, p, na.rm = TRUE))
comparacion <- todos |> mutate(grupo = ifelse(incluido, "Incluidos", "Excluidos")) |>
  group_by(grupo) |>
  summarise(paises = n(),
            n_poblacion = sum(is.finite(poblacion_2022)),
            poblacion_mediana = median(poblacion_2022, na.rm = TRUE),
            poblacion_q1 = q(poblacion_2022, .25), poblacion_q3 = q(poblacion_2022, .75),
            pct_poblacion = 100 * sum(poblacion_2022, na.rm = TRUE) / sum(todos$poblacion_2022, na.rm = TRUE),
            pct_co2 = 100 * sum(co2_2022, na.rm = TRUE) / sum(todos$co2_2022, na.rm = TRUE),
            n_co2_pc = sum(is.finite(co2_pc_2022)),
            co2_pc_mediana = median(co2_pc_2022, na.rm = TRUE),
            co2_pc_q1 = q(co2_pc_2022, .25), co2_pc_q3 = q(co2_pc_2022, .75),
            n_ingreso = sum(is.finite(pib_pc_ppa)),
            ingreso_mediana = median(pib_pc_ppa, na.rm = TRUE),
            ingreso_q1 = q(pib_pc_ppa, .25), ingreso_q3 = q(pib_pc_ppa, .75),
            .groups = "drop") |>
  arrange(desc(grupo))
write_csv(comparacion, "output/tables/incluidos_vs_excluidos.csv")
print(comparacion, width = 200)
write_csv(tibble(paises_en_owid = n_distinct(co2$iso3c), con_co2_y_pib_completos = length(muestra),
                 salud_descartada = paste(corruptas, collapse = " ")),
          "output/tables/muestra.csv")

# 6. Una fila por país ---------------------------------------------------------------------
# Desacople en niveles: cambio acumulado (en logaritmos) del CO2 y del PIB de 2000 a 2022.
# Las demás variables son promedios del periodo indicado con los años disponibles.
paises <- panel |> group_by(iso3c, pais) |>
  summarise(
    co2_2022 = co2[year == 2022],
    co2_pc_2022 = 1e6 * co2[year == 2022] / poblacion[year == 2022],
    dlog_co2 = log(co2[year == 2022] / co2[year == 2000]),
    dlog_pib = log(pib[year == 2022] / pib[year == 2000]),
    pib_pc_ppa = prom(pib_pc_ppa),
    capital_humano = prom(capital_humano),
    fosil_pct = prom(fosil_pct),
    esperanza_vida = prom(esperanza_vida[year >= 2020]),
    mortalidad_5 = prom(mortalidad_5[year >= 2020]),
    idh = prom(idh[year >= 2020]),
    .groups = "drop") |>
  left_join(cantril, by = "iso3c") |>
  mutate(dlog_intensidad = dlog_co2 - dlog_pib,
         log_pib_pc_ppa = log(pib_pc_ppa),
         clase = case_when(dlog_pib <= 0 ~ "PIB no crece", dlog_co2 < 0 ~ "absoluto",
                           dlog_co2 < dlog_pib ~ "relativo", TRUE ~ "sin desacople"))
write_csv(paises, "output/tables/paises.csv")
message(sprintf("Panel: %d países, %d filas", length(muestra), nrow(panel)))
