# Tablas y figuras principales del informe final (report/informe.qmd): descriptivo, desacople en niveles, bootstrap,
# Gibbs sin covariables con máxima verosimilitud como comparación, relaciones bivariadas
# con permutación y bootstrap. Educación (capital humano de PWT), bienestar (esperanza de
# vida, mortalidad < 5, IDH) y escalera de Cantril son EXPLORATORIOS.
# Entrada: panel.rds, covariables_pais.csv, gibbs_beta_paises.csv, owid-cantril-ladder.csv.
# Salida: output/tables/simpl_*.csv, output/figures/simpl_*.png

suppressPackageStartupMessages(library(tidyverse))
source("R/funciones.R")
set.seed(1105)
dir.create("output/figures", showWarnings = FALSE, recursive = TRUE)
panel <- readRDS("data/processed/panel.rds") |> filter(muestra_164)
cov <- read_csv("output/tables/covariables_pais.csv", show_col_types = FALSE)
post <- read_csv("output/tables/gibbs_beta_paises.csv", show_col_types = FALSE)
tema <- theme_minimal(base_size = 12)
prom <- \(x) if (all(is.na(x))) NA_real_ else mean(x, na.rm = TRUE)

# 1. Una fila por país con las variables del informe ----------------------------------
ladder <- read_csv("data/raw/owid-cantril-ladder.csv", show_col_types = FALSE) |>
  filter(year >= 2015, year <= 2024) |> group_by(iso3c = code) |>
  summarise(cantril = mean(cantril_ladder_score), .groups = "drop")
paises <- panel |> filter(between(year, 2000, 2022)) |> group_by(iso3c, pais) |>
  summarise(co2_2022 = co2_gcb[year == 2022],
            co2_pc_2022 = 1e6 * co2_gcb[year == 2022] / poblacion[year == 2022],
            pib_pc_ppa = prom(pib_pc_ppa), educacion_hc = prom(capital_humano),
            fosil_pct = prom(fosil_pct_eia),
            esperanza_vida = prom(esperanza_vida[year >= 2020]),
            mortalidad_5 = prom(mortalidad_menores5[year >= 2020]),
            idh = prom(idh[year >= 2020]), .groups = "drop") |>
  left_join(ladder, by = "iso3c") |>
  left_join(select(cov, iso3c, cambio_esperanza_vida, cambio_log_mortalidad5, cambio_idh, log_pib_pc_ppa), by = "iso3c") |>
  left_join(select(post, iso3c, beta_mco, se, beta_post), by = "iso3c")

# 2. Desacople en niveles (tres variantes) -------------------------------------------
niveles <- function(d, co2, fin, nombre) {
  d |> filter(between(year, 2000, fin)) |> group_by(iso3c, pais) |>
    summarise(dlog_co2 = log(.data[[co2]][year == fin] / .data[[co2]][year == 2000]),
              dlog_pib = log(pib_maddison[year == fin] / pib_maddison[year == 2000]), .groups = "drop") |>
    filter(is.finite(dlog_co2), is.finite(dlog_pib)) |>
    mutate(variante = nombre, dlog_int = dlog_co2 - dlog_pib,
           clase = case_when(dlog_pib <= 0 ~ "PIB no crece", dlog_co2 < 0 ~ "absoluto",
                             dlog_co2 < dlog_pib ~ "relativo", TRUE ~ "sin desacople"))
}
niv <- bind_rows(niveles(panel, "co2_gcb", 2022, "Base: CO2 territorial, 2000-2022"),
                 niveles(panel, "co2_gcb", 2019, "Sin pandemia: termina en 2019"),
                 niveles(panel, "co2_consumo", 2022, "CO2 de consumo, 2000-2022"))
resumen_niv <- niv |> count(variante, clase) |> group_by(variante) |>
  mutate(total = sum(n), pct = round(100 * n / total, 1)) |> ungroup()
write_csv(resumen_niv, "output/tables/simpl_desacople_niveles.csv")
base <- filter(niv, grepl("^Base", variante)) |> select(iso3c, dlog_co2, dlog_pib, dlog_int, clase)
paises <- left_join(paises, base, by = "iso3c")
print(resumen_niv, n = 20)

dest <- c("USA", "CHN", "IND", "MEX", "DEU", "BRA", "GBR", "IDN", "JPN")
p <- ggplot(paises, aes(dlog_pib, dlog_co2, color = clase)) +
  geom_abline(slope = 1, intercept = 0, linetype = 2, color = "grey50") + geom_hline(yintercept = 0, color = "grey70") +
  geom_point(alpha = .75, size = 2) +
  geom_text(data = filter(paises, iso3c %in% dest), aes(label = iso3c), vjust = -.8, size = 3.2, show.legend = FALSE) +
  scale_color_manual(values = c(absoluto = "#1b7837", relativo = "#5aae61", `sin desacople` = "#d6604d", `PIB no crece` = "grey50")) +
  labs(x = "Crecimiento acumulado del PIB, 2000-2022 (diferencia de logs)",
       y = "Cambio acumulado del CO2 (diferencia de logs)", color = "Desacople") + tema + theme(legend.position = "bottom")
ggsave("output/figures/simpl_desacople.png", p, width = 7.5, height = 5.5, dpi = 150)

# 3. Tabla de variables y histogramas ---------------------------------------------------
vars <- c(co2_2022 = "CO2 total 2022 (Mt)", co2_pc_2022 = "CO2 per cápita 2022 (t)", pib_pc_ppa = "PIB per cápita PPA (USD, prom. 2000-22)",
          educacion_hc = "Capital humano, PWT (índice, prom. 2000-22)", fosil_pct = "Fósiles en energía primaria (%)",
          esperanza_vida = "Esperanza de vida (años, 2020-22)", mortalidad_5 = "Mortalidad < 5 años (por mil, 2020-22)",
          idh = "IDH (2020-22)", cantril = "Escalera de Cantril (0-10, 2015-24)",
          dlog_co2 = "Cambio log del CO2, 2000-22", dlog_pib = "Cambio log del PIB, 2000-22", beta_post = "Elasticidad β (posterior)")
desc <- paises |> select(all_of(names(vars))) |> pivot_longer(everything(), names_to = "v") |> group_by(v) |>
  summarise(n = sum(is.finite(value)), media = mean(value, na.rm = TRUE), mediana = median(value, na.rm = TRUE),
            sd = sd(value, na.rm = TRUE), min = min(value, na.rm = TRUE), max = max(value, na.rm = TRUE)) |>
  mutate(variable = vars[v], .before = 1) |> arrange(match(v, names(vars))) |> select(-v) |>
  mutate(across(where(is.double), \(x) signif(x, 3)))
write_csv(desc, "output/tables/simpl_descriptivas.csv")
h <- paises |> select(co2_pc_2022, pib_pc_ppa, educacion_hc, fosil_pct, esperanza_vida, cantril) |>
  mutate(co2_pc_2022 = log10(co2_pc_2022), pib_pc_ppa = log10(pib_pc_ppa)) |>
  rename(`log10 CO2 per cápita (t)` = co2_pc_2022, `log10 PIB per cápita PPA` = pib_pc_ppa, `Capital humano (PWT)` = educacion_hc,
         `Fósiles en la energía (%)` = fosil_pct, `Esperanza de vida (años)` = esperanza_vida, `Escalera de Cantril (0-10)` = cantril) |>
  pivot_longer(everything())
p <- ggplot(h, aes(value)) + geom_histogram(bins = 25, fill = "grey60", color = "white", na.rm = TRUE) +
  facet_wrap(~name, scales = "free", ncol = 3) + labs(x = NULL, y = "Países") + tema
ggsave("output/figures/simpl_histogramas.png", p, width = 9, height = 5, dpi = 150)

# 4. Elasticidad con bootstrap: agrupada y mediana, con y sin 2020; seis países por años ---
d <- panel |> filter(between(year, 2001, 2022), is.finite(crec_co2), is.finite(crec_pib))
por_pais <- split(d, d$iso3c)
pool <- \(x) unname(coef(lm(crec_co2 ~ crec_pib, data = x))[2])
beta_pais <- \(x) unname(coef(lm(crec_co2 ~ crec_pib, data = x))[2])
B <- 2000
boot_caso <- function(excluir) {
  lista <- lapply(por_pais, \(z) filter(z, !year %in% excluir))
  est <- c(agrupada = pool(bind_rows(lista)), mediana = median(map_dbl(lista, beta_pais)))
  bs <- replicate(B, { m <- lista[sample(length(lista), replace = TRUE)]
                       c(agrupada = pool(bind_rows(m)), mediana = median(map_dbl(m, beta_pais))) })
  tibble(estadistico = names(est), estimado = est, ee = apply(bs, 1, sd),
         ic_inf = apply(bs, 1, quantile, .025), ic_sup = apply(bs, 1, quantile, .975)) |>
    bind_cols(tibble(boot = lapply(1:2, \(i) bs[i, ])))
}
b_base <- boot_caso(integer(0)) |> mutate(caso = "Todos los años (2001-2022)")
b_sin <- boot_caso(2020) |> mutate(caso = "Sin 2020")
bt <- bind_rows(b_base, b_sin)
write_csv(bt |> select(caso, estadistico, estimado, ee, ic_inf, ic_sup) |> mutate(across(where(is.double), \(x) round(x, 3))),
          "output/tables/simpl_bootstrap_elasticidad.csv")
print(bt |> select(caso, estadistico, estimado, ic_inf, ic_sup))
bh <- bt |> filter(estadistico == "agrupada") |> select(caso, boot) |> unnest(boot)
p <- ggplot(bh, aes(boot, fill = caso)) + geom_histogram(bins = 40, alpha = .6, position = "identity", color = "white") +
  geom_vline(data = bt |> filter(estadistico == "agrupada"), aes(xintercept = estimado, color = caso), show.legend = FALSE) +
  scale_fill_manual(values = c("grey40", "firebrick")) + scale_color_manual(values = c("grey20", "firebrick4")) +
  labs(x = "Elasticidad agrupada (réplicas bootstrap de países)", y = "Frecuencia", fill = NULL) + tema + theme(legend.position = "bottom")
ggsave("output/figures/simpl_bootstrap.png", p, width = 7, height = 4.2, dpi = 150)

sel <- c("MEX", "USA", "CHN", "IND", "DEU", "BRA")
bp <- map_dfr(sel, \(i) {
  z <- por_pais[[i]]; est <- beta_pais(z)
  bs <- replicate(B, beta_pais(z[sample(nrow(z), replace = TRUE), ]))
  tibble(iso3c = i, pais = z$pais[1], n = nrow(z), beta = est, ic_inf = quantile(bs, .025), ic_sup = quantile(bs, .975))
})
write_csv(mutate(bp, across(where(is.double), \(x) round(x, 3))), "output/tables/simpl_bootstrap_paises.csv")
print(bp)

# 5. Gibbs sin covariables y máxima verosimilitud --------------------------------------
dd <- paises |> drop_na(beta_mco, se)
cad <- map(1:4, \(s) gibbs_jerarquico(dd$beta_mco, dd$se, matrix(1, nrow(dd), 1, dimnames = list(NULL, "mu")), 6000, 1000, semilla = 100 + s, disperso = TRUE))
tr <- map_dfr(1:4, \(i) tibble(it = seq_along(cad[[i]]$tau2), cadena = factor(i), mu = cad[[i]]$gamma[, 1], tau = sqrt(cad[[i]]$tau2))) |>
  pivot_longer(c(mu, tau), names_to = "par", values_to = "valor")
p <- ggplot(tr, aes(it, valor, color = cadena)) + geom_line(linewidth = .2, alpha = .8) + facet_wrap(~par, scales = "free_y") +
  labs(x = "Iteración", y = NULL, color = "Cadena") + tema
ggsave("output/figures/simpl_trazas.png", p, width = 8, height = 3.4, dpi = 150)
nll <- \(th) -sum(dnorm(dd$beta_mco, th[1], sqrt(dd$se^2 + exp(th[2])^2), log = TRUE))
mle <- optim(c(0.7, log(0.3)), nll)$par
mu_s <- unlist(map(cad, \(c) c$gamma[, 1])); tau_s <- sqrt(unlist(map(cad, "tau2")))
comp <- tibble(parametro = c("mu (elasticidad media)", "tau (desviación entre países)"),
               mle = c(mle[1], exp(mle[2])), posterior_media = c(mean(mu_s), mean(tau_s)),
               ic_inf = c(quantile(mu_s, .025), quantile(tau_s, .025)), ic_sup = c(quantile(mu_s, .975), quantile(tau_s, .975)))
write_csv(mutate(comp, across(where(is.double), \(x) round(x, 3))), "output/tables/simpl_mle_vs_bayes.csv")
print(comp)
p <- ggplot(dd, aes(beta_mco, beta_post, color = se)) + geom_abline(color = "grey60") + geom_hline(yintercept = mean(mu_s), linetype = 3) +
  geom_point(size = 2) + scale_color_viridis_c(option = "plasma", end = .9, name = "Error\nestándar") +
  coord_cartesian(xlim = c(-1, 3)) + labs(x = "Elasticidad MCO por país", y = "Media posterior (modelo jerárquico)") + tema
ggsave("output/figures/simpl_contraccion.png", p, width = 7, height = 4.8, dpi = 150)

# 6. Relaciones bivariadas: Spearman, permutación y bootstrap -----------------------------
x_vars <- c(log_pib_pc_ppa = "Ingreso (log PIB per cápita PPA)", educacion_hc = "Educación (capital humano, PWT)",
            fosil_pct = "Fósiles en la energía (%)", esperanza_vida = "Esperanza de vida 2020-22",
            idh = "IDH 2020-22", cantril = "Escalera de Cantril 2015-24",
            cambio_esperanza_vida = "Cambio en esperanza de vida", cambio_idh = "Cambio en IDH")
y_vars <- c(beta_post = "Elasticidad β (posterior)", dlog_int = "Cambio en intensidad de carbono")
cor_perm <- function(x, y, B = 10000) {
  ok <- is.finite(x) & is.finite(y); x <- x[ok]; y <- y[ok]; n <- length(x)
  r <- cor(x, y, method = "spearman")
  nul <- replicate(B, cor(x, sample(y), method = "spearman"))
  bs <- replicate(2000, { i <- sample(n, replace = TRUE); cor(x[i], y[i], method = "spearman") })
  tibble(n = n, rho = r, p_perm = (1 + sum(abs(nul) >= abs(r))) / (B + 1), ic_inf = quantile(bs, .025), ic_sup = quantile(bs, .975))
}
biv <- expand_grid(x = names(x_vars), y = names(y_vars)) |>
  mutate(res = map2(x, y, \(a, b) cor_perm(paises[[a]], paises[[b]]))) |> unnest(res) |>
  mutate(x_lab = x_vars[x], y_lab = y_vars[y]) |>
  mutate(across(where(is.double), \(v) round(v, 3)))
write_csv(biv, "output/tables/simpl_bivariadas.csv")
print(biv |> select(x_lab, y_lab, n, rho, p_perm, ic_inf, ic_sup), n = 20, width = 200)
pl <- paises |> select(iso3c, beta_post, dlog_int, all_of(names(x_vars)[1:6])) |>
  pivot_longer(all_of(names(x_vars)[1:6]), names_to = "x", values_to = "xv") |>
  pivot_longer(c(beta_post, dlog_int), names_to = "y", values_to = "yv") |>
  mutate(x = factor(x_vars[x], levels = x_vars[1:6]), y = y_vars[y])
p <- ggplot(pl, aes(xv, yv)) + geom_point(alpha = .45, size = 1.2, na.rm = TRUE) +
  geom_smooth(method = "loess", se = FALSE, color = "firebrick", linewidth = .8, formula = y ~ x, na.rm = TRUE) +
  facet_grid(y ~ x, scales = "free", labeller = label_wrap_gen(16)) + labs(x = NULL, y = NULL) +
  theme_minimal(base_size = 15) + theme(strip.text = element_text(size = 13, face = "bold"), axis.text = element_text(size = 11))
ggsave("output/figures/simpl_bivariadas.png", p, width = 12, height = 6.5, dpi = 200)

# 7. Coeficientes H1 a H5 (bayesianos, del modelo con covariables) -------------------------
g <- read_csv("output/tables/gibbs_gamma.csv", show_col_types = FALSE) |> filter(hipotesis != "intercepto") |>
  mutate(lab = c(H1 = "Fósiles en la energía", H2 = "Rentas de recursos", H3 = "Democracia liberal", H4 = "Servicios % PIB", H5 = "Ingreso (log PIB pc)")[hipotesis])
p <- ggplot(g, aes(media, fct_rev(fct_inorder(lab)))) + geom_vline(xintercept = 0, linetype = 2, color = "grey50") +
  geom_pointrange(aes(xmin = ic_inf, xmax = ic_sup)) +
  labs(x = "Cambio en la elasticidad por desviación estándar de la variable (IC creíble 95%)", y = NULL) + tema
ggsave("output/figures/simpl_coeficientes.png", p, width = 7.5, height = 3.2, dpi = 150)
write_csv(paises, "output/tables/simpl_paises.csv")
