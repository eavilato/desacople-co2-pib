# Elasticidad por país (MCO) y agrupada, con bootstrap por país (países completos).
# Entrada: data/processed/panel.rds. Salida: output/tables/mco_resumen.csv,
# output/tables/mco_betas.csv, output/figures/bootstrap_elasticidad.png, dispersion.png

suppressPackageStartupMessages(library(tidyverse))
source("R/funciones.R")
set.seed(2026)
panel <- readRDS("data/processed/panel.rds") |> filter(muestra_164)
d <- panel |> filter(between(year, 2001, 2022), is.finite(crec_co2), is.finite(crec_pib))

betas <- betas_mco(panel) |>
  mutate(ic_inf = beta - qt(.975, n - 2) * se, ic_sup = beta + qt(.975, n - 2) * se)
write_csv(mutate(betas, across(where(is.double), \(v) signif(v, 4))), "output/tables/mco_betas.csv")

# Elasticidad agrupada: MCO sobre todos los pares país-año
agrup <- function(dd) unname(coef(lm(crec_co2 ~ crec_pib, data = dd))[2])
por_pais <- split(d, d$iso3c)
B <- 2000
boot <- replicate(B, {
  muestra <- por_pais[sample(length(por_pais), replace = TRUE)]
  c(agrupada = agrup(bind_rows(muestra)),
    mediana = median(map_dbl(muestra, \(z) unname(coef(lm(crec_co2 ~ crec_pib, data = z))[2]))))
})
ic <- \(x) quantile(x, c(.025, .975))
resumen <- tibble(
  estadistico = c("Elasticidad agrupada", "Mediana de beta_i"),
  estimado = c(agrup(d), median(betas$beta)),
  ee_boot = apply(boot, 1, sd),
  ic_inf = c(ic(boot["agrupada", ])[1], ic(boot["mediana", ])[1]),
  ic_sup = c(ic(boot["agrupada", ])[2], ic(boot["mediana", ])[2]),
  paises = length(por_pais), B = B) |>
  mutate(across(where(is.double), \(v) signif(v, 4)))
write_csv(resumen, "output/tables/mco_resumen.csv")
print(resumen)
message(sprintf("beta_i < 0: %d; beta_i < 1: %d; de %d países",
                sum(betas$beta < 0), sum(betas$beta < 1), nrow(betas)))

dir.create("output/figures", showWarnings = FALSE, recursive = TRUE)
p1 <- ggplot(tibble(b = boot["agrupada", ]), aes(b)) + geom_histogram(bins = 40, fill = "grey70", color = "white") +
  geom_vline(xintercept = agrup(d), color = "firebrick") +
  labs(x = "Elasticidad agrupada (bootstrap por país)", y = "Frecuencia") + theme_minimal()
ggsave("output/figures/bootstrap_elasticidad.png", p1, width = 6, height = 4, dpi = 150)
p2 <- ggplot(d, aes(crec_pib, crec_co2)) + geom_point(alpha = .08, size = .6) +
  geom_smooth(method = "lm", color = "firebrick", se = FALSE) + coord_cartesian(xlim = c(-.2, .2), ylim = c(-.4, .4)) +
  labs(x = "Crecimiento del PIB (diferencia de logs)", y = "Crecimiento del CO2") + theme_minimal()
ggsave("output/figures/dispersion.png", p2, width = 6, height = 4.5, dpi = 150)
