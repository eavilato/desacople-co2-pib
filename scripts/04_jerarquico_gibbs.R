# Modelo bayesiano jerárquico con muestreador de Gibbs (R/funciones.R::gibbs_jerarquico):
# (a) sin covariables, 164 países: contracción y probabilidad de desacople;
# (b) con H1 a H5 (docs/hipotesis.md), 152 países: gamma y reducción de tau^2.
# Cuatro cadenas con semillas distintas; diagnósticos con coda.
# Entrada: data/processed/panel.rds, output/tables/covariables_pais.csv.
# Salida: output/tables/gibbs_*.csv, output/figures/contraccion.png, trazas_gamma.png

suppressPackageStartupMessages({library(tidyverse); library(coda)})
source("R/funciones.R")
dir.create("output/figures", showWarnings = FALSE, recursive = TRUE)

panel <- readRDS("data/processed/panel.rds") |> filter(muestra_164)
cov <- read_csv("output/tables/covariables_pais.csv", show_col_types = FALSE)
H <- c(H1 = "fosil_pct_eia", H2 = "rentas_recursos_pct", H3 = "democracia_liberal",
       H4 = "servicios_pct", H5 = "log_pib_pc_ppa")

betas <- betas_mco(panel)
N_CAD <- 4; N_ITER <- 6000; BURN <- 1000

correr <- function(d, Z) {
  cadenas <- map(seq_len(N_CAD), \(s) gibbs_jerarquico(d$beta, d$se, Z, N_ITER, BURN, semilla = s, disperso = TRUE))
  list(cadenas = cadenas,
       gamma = as.mcmc.list(map(cadenas, \(c) as.mcmc(cbind(c$gamma, tau2 = c$tau2)))),
       beta = do.call(rbind, map(cadenas, "beta")),
       tau2 = unlist(map(cadenas, "tau2")))
}
diag_tab <- function(mcl) {
  tibble(parametro = varnames(mcl), rhat = gelman.diag(mcl, multivariate = FALSE)$psrf[, 1],
         ess = as.numeric(effectiveSize(mcl)))
}

# (a) Sin covariables --------------------------------------------------------------
d0 <- betas
a <- correr(d0, matrix(1, nrow(d0), 1, dimnames = list(NULL, "mu")))
post0 <- tibble(iso3c = d0$iso3c, beta_mco = d0$beta, se = d0$se,
                beta_post = colMeans(a$beta),
                ic_inf = apply(a$beta, 2, quantile, .025), ic_sup = apply(a$beta, 2, quantile, .975),
                # beta_i es la elasticidad de corto plazo (tasa de crecimiento del CO2 contra la del
                # PIB, año a año); la tendencia de largo plazo queda en el intercepto alpha_i.
                # Por eso beta < 0 NO equivale a "desacople absoluto". El desacople en niveles
                # (CO2 cae con PIB creciendo) se mide en scripts/08_desacople_niveles.R.
                p_beta_negativo = colMeans(a$beta < 0),
                p_beta_menor_1 = colMeans(a$beta < 1)) |>
  left_join(distinct(select(panel, iso3c, pais)), by = "iso3c") |>
  mutate(clase = case_when(p_beta_menor_1 > .9 ~ "elasticidad menor a 1",
                           p_beta_menor_1 < .1 ~ "elasticidad mayor a 1", TRUE ~ "incierto"))
write_csv(mutate(post0, across(where(is.double), \(v) signif(v, 4))), "output/tables/gibbs_beta_paises.csv")
write_csv(count(post0, clase), "output/tables/gibbs_clasificacion.csv")

resumen0 <- tibble(mu = mean(a$gamma[[1]][, 1]), tau = mean(sqrt(a$tau2)), tau2 = mean(a$tau2))
message(sprintf("Sin covariables: mu = %.3f, tau = %.3f", resumen0$mu, resumen0$tau))

# (b) Con H1 a H5 -------------------------------------------------------------------
cp <- filter(cov, muestra_principal)
dc <- inner_join(betas, cp, by = "iso3c") |>
  mutate(across(all_of(unname(H)), \(v) as.numeric(scale(v))))
Zc <- cbind(intercepto = 1, as.matrix(dc[unname(H)])); colnames(Zc)[-1] <- names(H)
b <- correr(dc, Zc)
# tau^2 del modelo nulo con la misma muestra, para la reducción
b0 <- correr(dc, matrix(1, nrow(dc), 1, dimnames = list(NULL, "mu")))

gam <- do.call(rbind, map(b$cadenas, "gamma"))
tab_gamma <- tibble(hipotesis = colnames(gam), variable = c("intercepto", unname(H)),
                    media = colMeans(gam),
                    ic_inf = apply(gam, 2, quantile, .025), ic_sup = apply(gam, 2, quantile, .975),
                    p_mayor_0 = colMeans(gam > 0)) |>
  left_join(diag_tab(b$gamma), by = c("hipotesis" = "parametro"))
write_csv(mutate(tab_gamma, across(where(is.double), \(v) signif(v, 4))), "output/tables/gibbs_gamma.csv")

red <- 100 * (1 - b$tau2 / b0$tau2)
varred <- tibble(n = nrow(dc), tau2_nulo = mean(b0$tau2), tau2_cov = mean(b$tau2),
                 reduccion_pct = 100 * (1 - mean(b$tau2) / mean(b0$tau2)),
                 reduccion_ic_inf = quantile(red, .025), reduccion_ic_sup = quantile(red, .975))
write_csv(mutate(varred, across(where(is.double), \(v) signif(v, 4))), "output/tables/gibbs_varianza_explicada.csv")

diagn <- bind_rows(mutate(diag_tab(a$gamma), modelo = "sin covariables"),
                   mutate(diag_tab(b$gamma), modelo = "con H1 a H5"))
write_csv(mutate(diagn, across(where(is.double), \(v) signif(v, 4))), "output/tables/gibbs_diagnosticos.csv")

# Figuras ----------------------------------------------------------------------------
p1 <- ggplot(post0, aes(beta_mco, beta_post)) +
  geom_abline(color = "grey60") + geom_point(alpha = .6) +
  labs(x = "Elasticidad MCO", y = "Media posterior (jerárquico)",
       title = "Contracción hacia la media") + theme_minimal()
ggsave("output/figures/contraccion.png", p1, width = 6, height = 4.5, dpi = 150)
tr <- map_dfr(seq_len(N_CAD), \(i) tibble(it = seq_len(nrow(b$cadenas[[i]]$gamma)), cadena = i,
                                          H5 = b$cadenas[[i]]$gamma[, "H5"], tau2 = b$cadenas[[i]]$tau2)) |>
  pivot_longer(c(H5, tau2))
p2 <- ggplot(tr, aes(it, value, color = factor(cadena))) + geom_line(linewidth = .2) +
  facet_wrap(~name, scales = "free_y") + labs(x = "Iteración", y = NULL, color = "Cadena") + theme_minimal()
ggsave("output/figures/trazas_gamma.png", p2, width = 8, height = 3.5, dpi = 150)

print(tab_gamma); print(varred); print(count(post0, clase))
print(summary(diagn$rhat)); print(min(diagn$ess))
