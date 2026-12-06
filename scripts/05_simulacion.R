# Estudio de simulación con elasticidades conocidas: error de MCO frente al modelo
# jerárquico (Gibbs). Se simulan beta_i ~ Normal(z_i'gamma, tau^2) con gamma de la
# estimación REML y se genera beta_hat_i ~ Normal(beta_i, se_i^2) con los se_i reales.
# Entrada: panel.rds, covariables_pais.csv. Salida: output/tables/simulacion.csv

suppressPackageStartupMessages(library(tidyverse))
source("R/funciones.R")
panel <- readRDS("data/processed/panel.rds") |> filter(muestra_164)
cov <- read_csv("output/tables/covariables_pais.csv", show_col_types = FALSE)
vars <- c("fosil_pct_eia", "rentas_recursos_pct", "democracia_liberal", "servicios_pct", "log_pib_pc_ppa")
d <- inner_join(betas_mco(panel), filter(cov, muestra_principal), by = "iso3c") |> estandarizar(vars)
Z <- cbind(1, as.matrix(d[vars]))
gam_real <- unname(solve(crossprod(Z / d$se, Z / d$se), crossprod(Z / d$se^2, d$beta)))  # WLS

R <- 100; set.seed(5)
escenarios <- expand_grid(tau = c(.15, .30, .45), modelo = c("sin covariables", "con covariables"))
res <- pmap_dfr(escenarios, \(tau, modelo) {
  map_dfr(seq_len(R), \(r) {
    beta <- drop(Z %*% gam_real) + rnorm(nrow(d), 0, tau)
    b_hat <- rnorm(nrow(d), beta, d$se)
    Zm <- if (modelo == "con covariables") Z else Z[, 1, drop = FALSE]
    g <- gibbs_jerarquico(b_hat, d$se, Zm, n_iter = 1500, burn = 500, semilla = r)
    pm <- colMeans(g$beta); ic <- apply(g$beta, 2, quantile, c(.025, .975))
    tibble(tau, modelo, rep = r,
           rmse_mco = sqrt(mean((b_hat - beta)^2)), rmse_jer = sqrt(mean((pm - beta)^2)),
           cobertura = mean(beta >= ic[1, ] & beta <= ic[2, ]),
           tau_est = mean(sqrt(g$tau2)))
  })
})
tabla <- res |> group_by(tau, modelo) |>
  summarise(rmse_mco = mean(rmse_mco), rmse_jer = mean(rmse_jer),
            mejora_pct = 100 * (1 - rmse_jer / rmse_mco), cobertura_95 = mean(cobertura),
            tau_estimado = mean(tau_est), .groups = "drop") |>
  mutate(across(where(is.double), \(v) round(v, 3)))
write_csv(tabla, "output/tables/simulacion.csv")
print(tabla)
