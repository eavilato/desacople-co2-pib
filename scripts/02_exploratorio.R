# Análisis univariado y bivariado, figuras descriptivas.
# Entrada: data/processed/panel.rds. Salida: output/tables/resumen_univariado.csv,
# output/tables/comparacion_co2_fuentes.csv, output/figures/univariado.png

suppressPackageStartupMessages(library(tidyverse))
panel <- readRDS("data/processed/panel.rds") |> filter(muestra_164, between(year, 2001, 2022))
dir.create("output/figures", showWarnings = FALSE, recursive = TRUE)

# Univariado: por país-año y por país (promedio 2001-2022)
vars <- c(crec_co2 = "Crecimiento del CO2", crec_pib = "Crecimiento del PIB")
resumen <- panel |> select(all_of(names(vars))) |> pivot_longer(everything()) |>
  group_by(name) |> summarise(n = sum(is.finite(value)), media = mean(value, na.rm = TRUE),
    mediana = median(value, na.rm = TRUE), sd = sd(value, na.rm = TRUE),
    p01 = quantile(value, .01, na.rm = TRUE), p99 = quantile(value, .99, na.rm = TRUE),
    atipicos_3sd = sum(abs(value - mean(value, na.rm = TRUE)) > 3 * sd(value, na.rm = TRUE), na.rm = TRUE)) |>
  mutate(variable = vars[name], .before = 1) |> select(-name) |>
  mutate(across(where(is.double), \(v) round(v, 4)))
write_csv(resumen, "output/tables/resumen_univariado.csv")
print(resumen)

# Validación de fuentes: correlación país a país del nivel y del crecimiento de CO2
cor_seg <- function(x, y) if (sum(is.finite(x) & is.finite(y)) >= 5) cor(x, y, use = "complete.obs") else NA_real_
comp <- panel |> group_by(iso3c) |> summarise(
  r_crec_gcb_edgar = cor_seg(crec_co2, crec_co2_edgar),
  r_crec_gcb_eia = cor_seg(crec_co2, crec_co2_eia),
  r_crec_pib_maddison_wdi = cor_seg(crec_pib, crec_pib_wdi))
write_csv(comp |> summarise(across(-iso3c, list(mediana = \(v) round(median(v, na.rm = TRUE), 3),
                                               min = \(v) round(min(v, na.rm = TRUE), 3)))),
          "output/tables/comparacion_co2_fuentes.csv")

p <- panel |> filter(is.finite(crec_co2), is.finite(crec_pib)) |>
  pivot_longer(c(crec_co2, crec_pib)) |>
  ggplot(aes(value)) + geom_histogram(bins = 80, fill = "grey60") + facet_wrap(~name, scales = "free") +
  coord_cartesian(xlim = c(-.5, .5)) + labs(x = "Diferencia de logaritmos", y = NULL) + theme_minimal()
ggsave("output/figures/univariado.png", p, width = 8, height = 3.5, dpi = 150)
