# Análisis EXPLORATORIOS (no fijados en docs/hipotesis.md; se etiquetan así en el informe):
#  a) México contra países de ingreso similar
#  b) Pruebas de permutación por grupos: con/sin precio al carbono; ricos/emergentes
#  c) Extras agregados por separado al modelo principal: importaciones de energía y cambio en PM2.5
# Entrada: panel.rds, covariables_pais.csv, gibbs_beta_paises.csv, betas_por_fuente.csv.
# Salida: output/tables/extra_mexico.csv, extra_permutacion.csv, extra_covariables.csv

suppressPackageStartupMessages({library(tidyverse); library(metafor)})
source("R/funciones.R")
set.seed(909)
panel <- readRDS("data/processed/panel.rds") |> filter(muestra_164)
cov <- read_csv("output/tables/covariables_pais.csv", show_col_types = FALSE)
post <- read_csv("output/tables/gibbs_beta_paises.csv", show_col_types = FALSE)
niv <- read_csv("output/tables/desacople_niveles.csv", show_col_types = FALSE)
mco <- betas_mco(panel)

# a) México ---------------------------------------------------------------------------
d <- cov |> select(iso3c, log_pib_pc_ppa) |> inner_join(post |> select(iso3c, pais, beta_mco, se, beta_post, ic_inf, ic_sup), by = "iso3c") |>
  inner_join(select(niv, iso3c, dlog_co2, dlog_pib), by = "iso3c") |> drop_na(log_pib_pc_ppa)
mx <- filter(d, iso3c == "MEX")
pares <- d |> filter(iso3c != "MEX") |> mutate(dist = abs(log_pib_pc_ppa - mx$log_pib_pc_ppa)) |> slice_min(dist, n = 10)
extra_mx <- bind_rows(mutate(mx, grupo = "México"), mutate(pares, grupo = "10 pares por ingreso")) |>
  select(grupo, iso3c, pais, log_pib_pc_ppa, beta_mco, se, beta_post, ic_inf, ic_sup, dlog_co2, dlog_pib)
write_csv(mutate(extra_mx, across(where(is.double), \(v) round(v, 3))), "output/tables/extra_mexico.csv")
message(sprintf("MEX: beta_post %.2f; mediana pares %.2f (rango %.2f a %.2f)", mx$beta_post,
                median(pares$beta_post), min(pares$beta_post), max(pares$beta_post)))

# b) Permutación por grupos ------------------------------------------------------------
precio <- panel |> filter(year >= 2018) |> group_by(iso3c) |>
  summarise(con_precio = mean(precio_carbono, na.rm = TRUE) > 0, .groups = "drop")
g <- post |> select(iso3c, beta_mco, beta_post) |> inner_join(cov |> select(iso3c, log_pib_pc_ppa), by = "iso3c") |>
  inner_join(precio, by = "iso3c") |> drop_na(log_pib_pc_ppa) |> mutate(rico = log_pib_pc_ppa > log(20000))   # >20 mil USD PPA (2021)
perm <- function(x, grupo, B = 10000) {
  obs <- mean(x[grupo]) - mean(x[!grupo])
  nul <- replicate(B, { gg <- sample(grupo); mean(x[gg]) - mean(x[!gg]) })
  tibble(n1 = sum(grupo), n0 = sum(!grupo), dif = obs, p = (1 + sum(abs(nul) >= abs(obs))) / (B + 1))
}
extra_perm <- bind_rows(
  perm(g$beta_post, g$con_precio) |> mutate(contraste = "Con precio al carbono (2018-22) menos sin precio", variable = "beta posterior"),
  perm(g$beta_mco, g$con_precio) |> mutate(contraste = "Con precio al carbono (2018-22) menos sin precio", variable = "beta MCO"),
  perm(g$beta_post, g$rico) |> mutate(contraste = "Ricos (>20 mil USD PPA) menos emergentes", variable = "beta posterior"),
  perm(g$beta_mco, g$rico) |> mutate(contraste = "Ricos (>20 mil USD PPA) menos emergentes", variable = "beta MCO")) |>
  select(contraste, variable, n1, n0, dif, p) |> mutate(p_holm = p.adjust(p, "holm"))
write_csv(mutate(extra_perm, across(where(is.double), \(v) signif(v, 4))), "output/tables/extra_permutacion.csv")
print(extra_perm, width = 200)

# c) Extras agregados al modelo principal -----------------------------------------------
H <- c("fosil_pct_eia", "rentas_recursos_pct", "democracia_liberal", "servicios_pct", "log_pib_pc_ppa")
extra_cov <- map_dfr(c("importaciones_energia_pct", "cambio_pm25"), \(x) {
  v <- c(H, x)
  dd <- inner_join(mco, filter(cov, muestra_principal), by = "iso3c") |> drop_na(all_of(v)) |> estandarizar(v)
  m <- rma(yi = beta, sei = se, mods = reformulate(v), data = dd, method = "REML")
  m0 <- rma(yi = beta, sei = se, mods = reformulate(H), data = dd, method = "REML")
  tibble(extra = x, n = nrow(dd), gamma = coef(m)[x], ic_inf = m$ci.lb[length(v) + 1],
         ic_sup = m$ci.ub[length(v) + 1], p = m$pval[length(v) + 1],
         gamma_H5 = coef(m)["log_pib_pc_ppa"], p_H5 = m$pval[match("log_pib_pc_ppa", v) + 1],
         tau2_sin_extra = m0$tau2, tau2_con_extra = m$tau2)
}) |> mutate(p_holm = p.adjust(p, "holm"))
write_csv(mutate(extra_cov, across(where(is.double), \(v) signif(v, 4))), "output/tables/extra_covariables.csv")
print(extra_cov, width = 200)
