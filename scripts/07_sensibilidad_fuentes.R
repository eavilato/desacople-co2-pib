# Sensibilidad de la elasticidad CO2-PIB a la fuente de datos y al periodo
# Compara el caso base (CO2 del Global Carbon Budget, PIB de Maddison) con
# combinaciones de EDGAR, EIA, Banco Mundial, Penn World Table y CO2 de consumo.
# Entrada: data/processed/panel.rds. Salida: output/tables/sensibilidad_fuentes.csv,
# output/tables/betas_por_fuente.csv.

suppressPackageStartupMessages(library(tidyverse))

panel <- readRDS("data/processed/panel.rds") |> filter(muestra_164)

combinaciones <- tribble(
  ~caso,                                   ~y,               ~x,             ~desde, ~hasta,
  "Base: CO2 GCB ~ PIB Maddison",          "crec_co2",       "crec_pib",     2001, 2022,
  "CO2 GCB ~ PIB Banco Mundial",           "crec_co2",       "crec_pib_wdi", 2001, 2022,
  "CO2 GCB ~ PIB Penn World Table",        "crec_co2",       "crec_pib_pwt", 2001, 2022,
  "CO2 GCB ~ PIB FMI",                     "crec_co2",       "crec_pib_fmi", 2001, 2022,
  "CO2 EDGAR ~ PIB Banco Mundial",         "crec_co2_wdi",   "crec_pib_wdi", 2001, 2022,
  "CO2 EDGAR 2026 ~ PIB Maddison",         "crec_co2_edgar", "crec_pib",     2001, 2022,
  "CO2 EIA ~ PIB Maddison",                "crec_co2_eia",   "crec_pib",     2001, 2022,
  "CO2 de consumo ~ PIB Maddison",         "crec_co2_cons",  "crec_pib",     2001, 2022,
  "CO2 GCB ~ PIB Banco Mundial, 2001-2024","crec_co2",       "crec_pib_wdi", 2001, 2024,
  "CO2 EDGAR 2026 ~ PIB Banco Mundial, 2001-2024", "crec_co2_edgar", "crec_pib_wdi", 2001, 2024
)

MIN_ANIOS <- 18   # años con ambas tasas para estimar la pendiente de un país

betas_caso <- function(y, x, desde, hasta) {
  d <- panel |>
    filter(between(year, desde, hasta)) |>
    select(iso3c, yy = all_of(y), xx = all_of(x)) |>
    filter(is.finite(yy), is.finite(xx))
  por_pais <- d |>
    group_by(iso3c) |>
    filter(n() >= MIN_ANIOS) |>
    summarise(beta = coef(lm(yy ~ xx))[2], .groups = "drop")
  agrupada <- coef(lm(yy ~ xx, data = filter(d, iso3c %in% por_pais$iso3c)))[2]
  list(por_pais = por_pais, agrupada = unname(agrupada))
}

res <- combinaciones |> mutate(r = pmap(list(y, x, desde, hasta), betas_caso))
base <- res$r[[1]]$por_pais

tabla <- res |>
  mutate(
    agrupada = map_dbl(r, "agrupada"),
    mediana  = map_dbl(r, \(z) median(z$por_pais$beta)),
    paises   = map_int(r, \(z) nrow(z$por_pais)),
    cor_base = map_dbl(r, \(z) {
      j <- inner_join(z$por_pais, base, by = "iso3c")
      cor(j$beta.x, j$beta.y)
    }),
    pct_beta_negativo = map_dbl(r, \(z) mean(z$por_pais$beta < 0) * 100),   # beta < 0 (elasticidad de corto plazo, no desacople en niveles)
    pct_beta_mayor_igual_1 = map_dbl(r, \(z) mean(z$por_pais$beta >= 1) * 100),  # beta >= 1
    mexico   = map_dbl(r, \(z) z$por_pais$beta[z$por_pais$iso3c == "MEX"] %||% NA_real_)
  ) |>
  select(-r) |>
  mutate(across(where(is.double) & !c(desde, hasta), \(v) round(v, 3)))

write_csv(tabla, "output/tables/sensibilidad_fuentes.csv")

betas <- res |>
  mutate(b = map(r, "por_pais")) |>
  select(caso, b) |>
  unnest(b)
write_csv(betas, "output/tables/betas_por_fuente.csv")

print(tabla |> select(caso, agrupada, mediana, paises, cor_base, pct_beta_negativo, pct_beta_mayor_igual_1, mexico), width = 200)
