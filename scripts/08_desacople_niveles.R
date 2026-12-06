# Desacople en niveles, 2000 a 2022: cambio acumulado del CO2 y del PIB por país.
# La elasticidad beta_i (MCO y jerárquico) mide la respuesta de corto plazo del
# crecimiento del CO2 al del PIB; no dice si el CO2 bajó. Esta tabla es la medida de
# desacople "absoluto" y "relativo" en el sentido habitual (OCDE).
# Entrada: data/processed/panel.rds, output/tables/gibbs_beta_paises.csv.
# Salida: output/tables/desacople_niveles.csv, desacople_niveles_resumen.csv,
# desacople_niveles_vs_beta.csv

suppressPackageStartupMessages(library(tidyverse))
panel <- readRDS("data/processed/panel.rds") |> filter(muestra_164, between(year, 2000, 2022))

niveles <- panel |> group_by(iso3c, pais) |>
  summarise(dlog_co2 = log(co2_gcb[year == 2022] / co2_gcb[year == 2000]),
            dlog_pib = log(pib_maddison[year == 2022] / pib_maddison[year == 2000]), .groups = "drop") |>
  mutate(clase_niveles = case_when(
    dlog_pib <= 0 ~ "PIB no crece",
    dlog_co2 < 0 ~ "desacople absoluto",
    dlog_co2 < dlog_pib ~ "desacople relativo",
    TRUE ~ "sin desacople (CO2 crece igual o más)"))
write_csv(mutate(niveles, across(where(is.double), \(v) round(v, 4))), "output/tables/desacople_niveles.csv")

resumen <- count(niveles, clase_niveles) |> mutate(pct = round(100 * n / sum(n), 1))
write_csv(resumen, "output/tables/desacople_niveles_resumen.csv")

cruce <- niveles |> inner_join(read_csv("output/tables/gibbs_beta_paises.csv", show_col_types = FALSE) |>
                                 select(iso3c, beta_post, clase_beta = clase), by = "iso3c") |>
  count(clase_niveles, clase_beta)
write_csv(cruce, "output/tables/desacople_niveles_vs_beta.csv")
print(resumen); print(cruce)
