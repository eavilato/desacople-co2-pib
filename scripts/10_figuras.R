# Figuras del informe: coeficientes H1 a H5, sensibilidad a la fuente, elasticidades por país,
# desacople en niveles contra elasticidad, bienestar.
# Entrada: output/tables/*.csv. Salida: output/figures/*.png
suppressPackageStartupMessages(library(tidyverse))
dir.create("output/figures", showWarnings = FALSE, recursive = TRUE)
leer_tabla <- \(f) read_csv(file.path("output/tables", f), show_col_types = FALSE)
tema <- theme_minimal(base_size = 11)

# 1. Coeficientes: REML y bayesiano
reml <- leer_tabla("explicacion_reml.csv"); gam <- leer_tabla("gibbs_gamma.csv") |> filter(hipotesis != "intercepto")
d <- bind_rows(
  reml |> transmute(hipotesis, modelo = "REML", est = gamma, lo = ic_inf, hi = ic_sup),
  gam |> transmute(hipotesis, modelo = "Bayesiano (Gibbs)", est = media, lo = ic_inf, hi = ic_sup))
p <- ggplot(d, aes(est, fct_rev(hipotesis), color = modelo)) +
  geom_vline(xintercept = 0, linetype = 2, color = "grey50") +
  geom_pointrange(aes(xmin = lo, xmax = hi), position = position_dodge(.5)) +
  labs(x = "γ: cambio en β_i por desviación estándar (IC 95%)", y = NULL, color = NULL) + tema
ggsave("output/figures/coeficientes_h1_h5.png", p, width = 7, height = 3.8, dpi = 150)

# 2. Robustez de H1 a H5
rob <- leer_tabla("robustez_reml.csv") |> bind_rows(reml |> mutate(caso = "Principal"))
p <- ggplot(rob, aes(gamma, fct_rev(caso))) + geom_vline(xintercept = 0, linetype = 2, color = "grey50") +
  geom_pointrange(aes(xmin = ic_inf, xmax = ic_sup), size = .25) + facet_wrap(~hipotesis, nrow = 2) +
  scale_y_discrete(labels = \(x) str_wrap(x, 22)) + labs(x = "γ (IC 95%)", y = NULL) + tema
ggsave("output/figures/robustez_h1_h5.png", p, width = 9, height = 7, dpi = 150)

# 3. Sensibilidad a la fuente
s <- leer_tabla("sensibilidad_fuentes.csv")
p <- ggplot(s, aes(agrupada, fct_rev(str_wrap(caso, 30)))) + geom_col(fill = "grey65") +
  geom_point(aes(mediana), color = "firebrick") +
  labs(x = "Elasticidad agrupada (barra) y mediana de β_i (punto rojo)", y = NULL) + tema
ggsave("output/figures/sensibilidad_fuente.png", p, width = 8, height = 4.5, dpi = 150)

# 4. Elasticidades por país con intervalo creíble (ordenadas), 40 extremos
b <- leer_tabla("gibbs_beta_paises.csv") |> arrange(beta_post)
ext <- bind_rows(slice_head(b, n = 20), slice_tail(b, n = 20)) |> mutate(pais = fct_inorder(pais))
p <- ggplot(ext, aes(beta_post, pais)) + geom_vline(xintercept = c(0, 1), linetype = 2, color = "grey60") +
  geom_pointrange(aes(xmin = ic_inf, xmax = ic_sup), size = .2) +
  labs(x = "β_i posterior (IC 95%)", y = NULL, title = "20 menores y 20 mayores elasticidades") + tema
ggsave("output/figures/elasticidades_extremos.png", p, width = 7, height = 8, dpi = 150)

# 5. Desacople en niveles contra elasticidad
n <- leer_tabla("desacople_niveles.csv") |> inner_join(leer_tabla("gibbs_beta_paises.csv"), by = c("iso3c", "pais"))
p <- ggplot(n, aes(beta_post, dlog_co2, color = clase_niveles)) + geom_hline(yintercept = 0, color = "grey70") +
  geom_point(alpha = .7) + labs(x = "β_i posterior (elasticidad de corto plazo)",
                                y = "Cambio log del CO2, 2000-2022", color = NULL) + tema + theme(legend.position = "bottom")
ggsave("output/figures/niveles_vs_beta.png", p, width = 7.5, height = 5, dpi = 150)

# 6. Bienestar
cov <- leer_tabla("covariables_pais.csv") |> inner_join(leer_tabla("gibbs_beta_paises.csv"), by = c("iso3c", "pais"))
p <- cov |> pivot_longer(c(cambio_esperanza_vida, cambio_idh), names_to = "res", values_to = "y") |>
  ggplot(aes(beta_post, y)) + geom_point(alpha = .5) + geom_smooth(method = "lm", se = FALSE, color = "firebrick", formula = y ~ x) +
  facet_wrap(~res, scales = "free_y", labeller = as_labeller(c(cambio_esperanza_vida = "Cambio en esperanza de vida (años)", cambio_idh = "Cambio en IDH"))) +
  labs(x = "β_i posterior", y = NULL) + tema
ggsave("output/figures/bienestar.png", p, width = 8, height = 3.8, dpi = 150)
