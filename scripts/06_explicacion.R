# Explicación de beta_i entre países: contraste REML con Holm para H1 a H5
# (docs/hipotesis.md) y las cuatro comprobaciones de robustez fijadas.
# La versión bayesiana (Gibbs con covariables) se agrega desde 04_jerarquico_gibbs.R.
# Evidencia correlacional entre países.
# Entrada: data/processed/panel.rds, output/tables/covariables_pais.csv.
# Salida: output/tables/explicacion_reml.csv, robustez_reml.csv, varianza_explicada.csv

suppressPackageStartupMessages({library(tidyverse); library(metafor)})
source("R/funciones.R")

panel <- readRDS("data/processed/panel.rds") |> filter(muestra_164)
cov <- read_csv("output/tables/covariables_pais.csv", show_col_types = FALSE)

H <- c(H1 = "fosil_pct_eia", H2 = "rentas_recursos_pct", H3 = "democracia_liberal",
       H4 = "servicios_pct", H5 = "log_pib_pc_ppa")
signo_esp <- c(H1 = "+", H2 = "-", H3 = "+", H4 = "?", H5 = "-")

# Meta-regresión REML de beta_i sobre las covariables estandarizadas.
ajusta <- function(betas, cov, vars) {
  d <- inner_join(betas, cov, by = "iso3c") |> drop_na(all_of(vars), beta, se) |>
    estandarizar(vars)
  m  <- rma(yi = beta, sei = se, mods = reformulate(vars), data = d, method = "REML")
  m0 <- rma(yi = beta, sei = se, data = d, method = "REML")
  list(m = m, m0 = m0, n = nrow(d))
}
tabla_gamma <- function(fit, vars, etiquetas = names(H)) {
  m <- fit$m
  tibble(hipotesis = etiquetas, variable = vars, signo_esperado = signo_esp[etiquetas],
         gamma = coef(m)[-1], ee = m$se[-1], ic_inf = m$ci.lb[-1], ic_sup = m$ci.ub[-1],
         p = m$pval[-1]) |>
    mutate(p_holm = p.adjust(p, "holm"), n = fit$n, tau2 = m$tau2, tau2_nulo = fit$m0$tau2)
}

# --- Modelo principal ------------------------------------------------------------
betas_base <- betas_mco(panel)
cov_p <- filter(cov, muestra_principal)
fit_p <- ajusta(betas_base, cov_p, unname(H))
principal <- tabla_gamma(fit_p, unname(H)) |> mutate(caso = "Principal")

varianza <- tibble(
  n = fit_p$n, tau2_nulo = fit_p$m0$tau2, tau2_covariables = fit_p$m$tau2,
  reduccion_pct = 100 * (1 - fit_p$m$tau2 / fit_p$m0$tau2),
  R2_reml = fit_p$m$R2)

# --- Robusteces fijadas -------------------------------------------------------------
# 1. Muestra de 79 países con la proporción de fósiles del Energy Institute (H1)
v1 <- replace(unname(H), 1, "fosil_pct_ei")
r1 <- tabla_gamma(ajusta(betas_base, filter(cov, muestra_79, !is.na(fosil_pct_ei)) |>
                           drop_na(all_of(v1)), v1), v1) |>
  mutate(caso = "R1: Energy Institute (77 de 79 con datos completos)")
# 2. CO2 de EDGAR (vía Banco Mundial) y PIB del Banco Mundial
b2 <- betas_mco(panel, "crec_co2_wdi", "crec_pib_wdi")
r2 <- tabla_gamma(ajusta(b2, cov_p, unname(H)), unname(H)) |>
  mutate(caso = "R2: CO2 EDGAR, PIB Banco Mundial")
# 3. Sin el año 2020
b3 <- betas_mco(panel, excluir = 2020)
r3 <- tabla_gamma(ajusta(b3, cov_p, unname(H)), unname(H)) |> mutate(caso = "R3: sin 2020")
# 4. Sin los 10 países con mayor error estándar de beta_i
quitar <- betas_base |> inner_join(cov_p["iso3c"], by = "iso3c") |> slice_max(se, n = 10) |> pull(iso3c)
r4 <- tabla_gamma(ajusta(filter(betas_base, !iso3c %in% quitar), cov_p, unname(H)), unname(H)) |>
  mutate(caso = "R4: sin los 10 de mayor error estándar")

robustez <- bind_rows(r1, r2, r3, r4)

# Regla de decisión: signo igual al del principal en >= 3 de 4 robusteces
signos <- robustez |> select(hipotesis, caso, gamma) |>
  left_join(select(principal, hipotesis, g0 = gamma), by = "hipotesis") |>
  group_by(hipotesis) |> summarise(robustez_signo = sum(sign(gamma) == sign(g0)), .groups = "drop")

decision <- principal |> left_join(signos, by = "hipotesis") |>
  mutate(
    signo_ok = case_when(
      signo_esperado == "?" ~ ic_inf > 0 | ic_sup < 0,
      signo_esperado == "+" ~ ic_inf > 0,
      signo_esperado == "-" ~ ic_sup < 0),
    apoyada = signo_ok & p_holm < 0.05 & robustez_signo >= 3)

write_csv(mutate(decision, across(where(is.double), \(v) signif(v, 4))), "output/tables/explicacion_reml.csv")
write_csv(mutate(robustez, across(where(is.double), \(v) signif(v, 4))), "output/tables/robustez_reml.csv")
write_csv(mutate(varianza, across(where(is.double), \(v) signif(v, 4))), "output/tables/varianza_explicada.csv")

print(decision |> select(hipotesis, variable, gamma, ic_inf, ic_sup, p, p_holm, robustez_signo, apoyada), width = 200)
print(varianza)
print(robustez |> select(caso, hipotesis, gamma, p, n), n = 20)

# --- Pregunta aparte (descriptiva): desacople y bienestar -----------------------------
# Requiere output/tables/gibbs_beta_paises.csv (correr antes 04_jerarquico_gibbs.R).
# No entra al modelo de beta_i; no se interpreta como efecto en ninguna dirección.
post <- read_csv("output/tables/gibbs_beta_paises.csv", show_col_types = FALSE)
bien <- inner_join(post, cov, by = "iso3c")
resultados <- c("cambio_esperanza_vida", "cambio_log_mortalidad5", "cambio_idh")
bienestar <- map_dfr(resultados, \(v) {
  # Spearman con todos los países que tienen el resultado (misma muestra que la tabla
  # bivariada del script 11); la regresión con controles usa los que además tienen controles.
  d0 <- bien |> drop_na(all_of(v), beta_post)
  d <- d0 |> drop_na(esperanza_vida_2000, log_pib_pc_ppa)
  ini <- if (v == "cambio_idh") "idh_2000" else "esperanza_vida_2000"
  d <- d |> drop_na(all_of(ini))
  m <- lm(reformulate(c("beta_post", ini, "log_pib_pc_ppa"), v), data = d)
  tibble(resultado = v, n_spearman = nrow(d0), n = nrow(d),
         spearman_beta = cor(d0$beta_post, d0[[v]], method = "spearman"),
         spearman_p_relativo = cor(d0$p_beta_menor_1, d0[[v]], method = "spearman"),
         coef_beta_control = coef(m)["beta_post"],
         ee_control = summary(m)$coefficients["beta_post", 2],
         p_control = summary(m)$coefficients["beta_post", 4])
})
write_csv(mutate(bienestar, across(where(is.double), \(v) signif(v, 4))), "output/tables/bienestar_desacople.csv")
print(bienestar, width = 200)
