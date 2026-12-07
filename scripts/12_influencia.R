# Años influyentes en la regresión de cada país (distancia de Cook).
# Entrada: data/processed/panel.rds. Salida: output/tables/simpl_influencia.csv
suppressPackageStartupMessages(library(tidyverse))
panel <- readRDS("data/processed/panel.rds") |> filter(muestra_164, between(year, 2001, 2022), is.finite(crec_co2), is.finite(crec_pib))
r <- panel |> group_by(iso3c) |> group_modify(\(d, k) {
  m <- lm(crec_co2 ~ crec_pib, d)
  tibble(max_cook = max(cooks.distance(m)), max_cambio_beta = max(abs(dfbeta(m)[, 2])))
}) |> ungroup()
res <- tibble(paises = nrow(r), cook_mayor_1 = sum(r$max_cook > 1), cook_mayor_4n = sum(r$max_cook > 4 / 22),
              mediana_max_cambio_beta = round(median(r$max_cambio_beta), 3))
write_csv(res, "output/tables/simpl_influencia.csv"); print(res)
