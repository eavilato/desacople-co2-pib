# Modelo bayesiano de dos niveles con muestreador de Gibbs (Wasserman, ejemplo 24.11),
# comparado con máxima verosimilitud.
#   b_i | beta_i ~ N(beta_i, s_i^2)   b_i = elasticidad estimada del país i,
#                                     s_i = su error estándar bootstrap (conocido)
#   beta_i ~ N(mu, tau^2)
# Entrada: output/tables/elasticidad_paises.csv. Salida: output/tables/mv_vs_gibbs.csv,
# gibbs_paises.csv, gibbs_rhat.csv, output/figures/fig4_contraccion.png, trazas_gibbs.png

suppressPackageStartupMessages(library(tidyverse))
source("R/funciones.R")
set.seed(1105)
d <- read_csv("output/tables/elasticidad_paises.csv", show_col_types = FALSE) |>
  filter(caso == "todos", is.finite(beta), is.finite(ee), ee > 0)
tema <- theme_minimal(base_size = 10) + theme(axis.text = element_text(size = 9))   # figuras al tamaño impreso

# 1. Máxima verosimilitud ---------------------------------------------------------------
mv <- mv_normal(d$beta, d$ee)

# 2. Gibbs: cuatro cadenas con inicios dispersos --------------------------------------------
inicios <- list(c(mu = 0, tau = 0.1), c(mu = 1.5, tau = 1), c(mu = -0.5, tau = 0.5), c(mu = 0.7, tau = 2))
cad <- map(inicios, \(ini) gibbs_normal(d$beta, d$ee, 6000, 1000, ini))
mu_s <- unlist(map(cad, "mu")); tau_s <- unlist(map(cad, "tau"))

# R-hat de Gelman-Rubin calculado a mano (comparación entre cadenas y dentro de ellas)
rhat <- function(lista) {
  m <- length(lista); n <- length(lista[[1]])
  W <- mean(map_dbl(lista, var)); Bn <- n * var(map_dbl(lista, mean))
  sqrt(((n - 1) / n * W + Bn / n) / W)
}
# Tamaño efectivo de muestra (ESS) de las cuatro cadenas juntas, con el paquete coda
ess <- \(lista) unname(coda::effectiveSize(coda::mcmc.list(map(lista, coda::mcmc))))
write_csv(tibble(parametro = c("mu", "tau"),
                 rhat = c(rhat(map(cad, "mu")), rhat(map(cad, "tau"))),
                 ess = c(ess(map(cad, "mu")), ess(map(cad, "tau"))),
                 iteraciones = length(mu_s)), "output/tables/gibbs_rhat.csv")

comp <- tibble(parametro = c("mu (elasticidad media)", "tau (desviación entre países)"),
               max_verosimilitud = unname(mv), media_posterior = c(mean(mu_s), mean(tau_s)),
               ic_inf = c(quantile(mu_s, .025), quantile(tau_s, .025)),
               ic_sup = c(quantile(mu_s, .975), quantile(tau_s, .975)))
write_csv(comp, "output/tables/mv_vs_gibbs.csv")
print(comp); print(read_csv("output/tables/gibbs_rhat.csv", show_col_types = FALSE))

# 3. Posterior por país: contracción hacia la media ----------------------------------------
bet <- do.call(rbind, map(cad, "beta"))
post <- d |> select(iso3c, pais, beta, ee) |>
  mutate(beta_post = colMeans(bet), ic_inf = apply(bet, 2, quantile, .025),
         ic_sup = apply(bet, 2, quantile, .975),
         p_menor_1 = colMeans(bet < 1),
         contraccion = ee^2 / (ee^2 + mean(tau_s^2)))
write_csv(post, "output/tables/gibbs_paises.csv")

p <- ggplot(post, aes(beta, beta_post, color = ee)) +
  geom_abline(color = "grey60") + geom_hline(yintercept = mean(mu_s), linetype = 3) +
  geom_point(size = 1.2) +
  scale_color_viridis_c(option = "plasma", end = .9, name = "Error est.\nbootstrap") +
  coord_cartesian(xlim = c(-1, 3)) +
  labs(x = "Elasticidad directa del país", y = "Media posterior") + tema
ggsave("output/figures/fig4_contraccion.png", p, width = 3.4, height = 2.2, dpi = 300)

tr <- map_dfr(seq_along(cad), \(i) tibble(it = seq_along(cad[[i]]$mu), cadena = factor(i),
                                          mu = cad[[i]]$mu, tau = cad[[i]]$tau)) |>
  pivot_longer(c(mu, tau), names_to = "parametro", values_to = "valor")
p <- ggplot(tr, aes(it, valor, color = cadena)) + geom_line(linewidth = .2, alpha = .8) +
  facet_wrap(~parametro, scales = "free_y", labeller = label_parsed) +   # muestra μ y τ
  labs(x = "Iteración", y = NULL, color = "Cadena") + tema
ggsave("output/figures/trazas_gibbs.png", p, width = 6.3, height = 2.4, dpi = 300)
