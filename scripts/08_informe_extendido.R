# Cifras, tablas y figuras del informe extendido (report/informe-extendido.qmd).
# No cambia ninguna salida de 01 a 07: todo lo nuevo se guarda con el prefijo ext_.
# Usa solo métodos del curso: descriptivos, bootstrap, permutación, máxima verosimilitud,
# Bayes y Gibbs. El Gibbs de la sección 4 repite exactamente el de 04 (misma semilla y orden).
# Entrada: data/processed/panel.rds y tablas de output/tables/.
# Salida: output/tables/ext_*.csv y output/figures/ext_*.png

suppressPackageStartupMessages(library(tidyverse))
source("R/funciones.R")
dir.create("output/figures", showWarnings = FALSE, recursive = TRUE)
t_ <- \(f) read_csv(file.path("output", "tables", f), show_col_types = FALSE)
tema <- theme_minimal(base_size = 10) + theme(axis.text = element_text(size = 9))
fig <- \(nombre, p, w = 6.3, h = 3) ggsave(file.path("output/figures", nombre), p, width = w, height = h, dpi = 300)
panel <- readRDS("data/processed/panel.rds")
pa <- t_("paises.csv"); gp <- t_("gibbs_paises.csv"); ep <- t_("elasticidad_paises.csv")
cuartos <- c("Cuarto más pobre", "Segundo cuarto", "Tercer cuarto", "Cuarto más rico")
pa <- pa |> mutate(q_ing = cut(log_pib_pc_ppa, quantile(log_pib_pc_ppa, 0:4 / 4, na.rm = TRUE),
                               labels = cuartos, include.lowest = TRUE))
cifras <- list()
guarda <- \(cifra, valor, descripcion) cifras[[cifra]] <<- tibble(cifra, valor, descripcion)
clasificar <- function(dc, dp) case_when(dp <= 0 ~ "PIB no crece", dc < 0 ~ "absoluto",
                                         dc < dp ~ "relativo", TRUE ~ "sin desacople")
orden <- c("absoluto", "relativo", "sin desacople", "PIB no crece")
colores <- c(absoluto = "#0072B2", relativo = "#56B4E9", `sin desacople` = "#D55E00", `PIB no crece` = "grey60")

# 1. Desacople según el año final (inicio fijo en 2000) ---------------------------------------
fin <- 2010:2022
por_fin <- map_dfr(fin, \(f) panel |> filter(year %in% c(2000, f)) |> group_by(iso3c) |>
  summarise(dc = log(co2[year == f] / co2[year == 2000]), dp = log(pib[year == f] / pib[year == 2000]),
            .groups = "drop") |> mutate(fin = f, clase = clasificar(dc, dp)))
tab_fin <- por_fin |> count(fin, clase) |> complete(fin, clase = orden, fill = list(n = 0))
write_csv(tab_fin, "output/tables/ext_desacople_por_anio_final.csv")
# Países con desacople absoluto en todos los años finales de 2015 a 2022 (núcleo estable)
estables <- por_fin |> filter(fin >= 2015) |> group_by(iso3c) |> summarise(siempre = all(clase == "absoluto"))
guarda("absoluto_estable_2015_2022", sum(estables$siempre), "países con desacople absoluto con cualquier año final de 2015 a 2022")
p <- ggplot(filter(tab_fin, clase != "PIB no crece"), aes(fin, n, color = clase, shape = clase)) +
  geom_line() + geom_point(size = 1.8) +
  scale_color_manual(values = colores, breaks = orden) + scale_shape_manual(values = c(16, 17, 15), breaks = orden[1:3]) +
  scale_x_continuous(breaks = fin) +
  labs(x = "Año final (inicio en 2000)", y = "Número de países", color = NULL, shape = NULL) +
  tema + theme(legend.position = "bottom", panel.grid.minor = element_blank())
fig("ext_desacople_anio_final.png", p, h = 2.8)

# 2. Clase de desacople por cuarto de ingreso -------------------------------------------------
tab_q <- pa |> filter(!is.na(q_ing)) |> count(q_ing, clase) |>
  complete(q_ing, clase = orden, fill = list(n = 0)) |>
  group_by(q_ing) |> mutate(total = sum(n), pct = 100 * n / total) |> ungroup()
write_csv(tab_q, "output/tables/ext_clase_por_ingreso.csv")
# Límites de los cuartos de ingreso, en dólares PPA
lims <- quantile(pa$pib_pc_ppa, 0:4 / 4, na.rm = TRUE)
write_csv(tibble(cuarto = cuartos, desde = lims[1:4], hasta = lims[2:5],
                 co2_pc_mediano = map_dbl(cuartos, \(q) median(pa$co2_pc_2022[pa$q_ing %in% q])),
                 crec_pib_mediano = map_dbl(cuartos, \(q) median(pa$dlog_pib[pa$q_ing %in% q])),
                 crec_co2_mediano = map_dbl(cuartos, \(q) median(pa$dlog_co2[pa$q_ing %in% q])),
                 dlog_intensidad_mediano = map_dbl(cuartos, \(q) median(pa$dlog_intensidad[pa$q_ing %in% q]))),
          "output/tables/ext_cuartos_ingreso.csv")
# Prueba de permutación de independencia entre clase y cuarto de ingreso (estadístico ji cuadrada
# de Pearson calculado a mano; la distribución nula se obtiene permutando la clase entre países)
set.seed(3001)
d_q <- pa |> filter(!is.na(q_ing))
ji2 <- \(a, b) { o <- table(a, b); e <- outer(rowSums(o), colSums(o)) / sum(o); sum((o - e)^2 / e) }
obs <- ji2(d_q$q_ing, d_q$clase)
nula <- replicate(10000, ji2(d_q$q_ing, sample(d_q$clase)))
guarda("ji2_clase_ingreso", obs, "estadístico ji cuadrada de clase de desacople por cuarto de ingreso")
guarda("ji2_clase_ingreso_p", (1 + sum(nula >= obs)) / (length(nula) + 1), "p de permutación (10,000) de la ji cuadrada")
p <- ggplot(mutate(tab_q, clase = factor(clase, rev(orden))), aes(q_ing, n, fill = clase)) +
  geom_col(width = .7) +
  scale_fill_manual(values = colores, breaks = orden) +
  labs(x = NULL, y = "Número de países", fill = NULL) + tema + theme(legend.position = "bottom")
fig("ext_clase_ingreso.png", p, h = 2.8)

# 3. Países con desacople absoluto: detalle ---------------------------------------------------
niv19 <- filter(por_fin, fin == 2019) |> select(iso3c, clase_2019 = clase)
cons <- panel |> filter(year %in% c(2000, 2022)) |> group_by(iso3c) |>
  summarise(dc = log(co2_consumo[year == 2022] / co2_consumo[year == 2000]),
            dp = log(pib[year == 2022] / pib[year == 2000]), .groups = "drop") |>
  filter(is.finite(dc)) |> transmute(iso3c, clase_consumo = clasificar(dc, dp))
# Año de máximo CO2 entre 2000 y 2022 y caída desde ese máximo
pico <- panel |> group_by(iso3c) |> summarise(anio_pico = year[which.max(co2)],
                                             caida_desde_pico = log(co2[year == 2022] / max(co2)), .groups = "drop")
absol <- pa |> filter(clase == "absoluto") |>
  left_join(niv19, by = "iso3c") |> left_join(cons, by = "iso3c") |> left_join(pico, by = "iso3c") |>
  left_join(select(gp, iso3c, beta_post), by = "iso3c") |>
  transmute(iso3c, pais, q_ing = as.character(q_ing), pib_pc_ppa, co2_pc_2022,
            cambio_co2_pct = 100 * (exp(dlog_co2) - 1), cambio_pib_pct = 100 * (exp(dlog_pib) - 1),
            anio_pico, clase_2019, clase_consumo, fosil_pct, beta_post) |>
  arrange(desc(pib_pc_ppa))
write_csv(absol, "output/tables/ext_absolutos.csv")
guarda("absolutos_no_ricos", sum(absol$q_ing != "Cuarto más rico", na.rm = TRUE), "países con desacople absoluto fuera del cuarto más rico (con dato de ingreso)")
guarda("absolutos_sin_ingreso", sum(is.na(absol$q_ing)), "países con desacople absoluto sin dato de ingreso")
guarda("absolutos_tambien_2019", sum(absol$clase_2019 == "absoluto"), "de los absolutos, también absolutos con 2019 como año final")
guarda("absolutos_con_consumo", sum(!is.na(absol$clase_consumo)), "de los absolutos, con CO2 de consumo")
guarda("absolutos_consumo_absoluto", sum(absol$clase_consumo == "absoluto", na.rm = TRUE), "de ellos, absolutos también con CO2 de consumo")
pl <- absol |> mutate(pais = fct_reorder(pais, cambio_co2_pct),
                      q_ing = factor(replace_na(q_ing, "Sin dato de ingreso"), c(rev(cuartos), "Sin dato de ingreso")))
p <- ggplot(pl, aes(y = pais)) +
  geom_vline(xintercept = 0, color = "grey60") +
  geom_segment(aes(x = cambio_co2_pct, xend = cambio_pib_pct, yend = pais), color = "grey75", linewidth = .4) +
  geom_point(aes(x = cambio_pib_pct, shape = "PIB"), color = "grey35", size = 1.4) +
  geom_point(aes(x = cambio_co2_pct, color = q_ing, shape = "CO2"), size = 1.8) +
  scale_shape_manual(values = c(CO2 = 16, PIB = 1), labels = c(CO2 = expression(CO[2]), PIB = "PIB"), name = NULL) +
  scale_color_manual(values = c(`Cuarto más rico` = "#0072B2", `Tercer cuarto` = "#009E73",
                                `Segundo cuarto` = "#E69F00", `Cuarto más pobre` = "#CC79A7",
                                `Sin dato de ingreso` = "grey50"), name = NULL) +
  labs(x = "Cambio porcentual 2000-2022", y = NULL) +
  tema + theme(axis.text.y = element_text(size = 7.5), legend.position = "bottom", legend.box = "vertical",
               legend.margin = margin(0, 0, 0, 0))
fig("ext_absolutos.png", p, h = 6.8)

# 4. Tendencias agregadas por cuarto de ingreso (índice 2000 = 100) ----------------------------
agreg <- panel |> left_join(select(pa, iso3c, q_ing), by = "iso3c") |> filter(!is.na(q_ing)) |>
  group_by(q_ing, year) |> summarise(co2 = sum(co2), pib = sum(pib), .groups = "drop_last") |>
  mutate(`CO[2]` = 100 * co2 / co2[year == 2000], PIB = 100 * pib / pib[year == 2000],
         Intensidad = 100 * (co2 / pib) / (co2[year == 2000] / pib[year == 2000])) |> ungroup()
write_csv(agreg, "output/tables/ext_tendencias_cuartos.csv")
p <- agreg |> pivot_longer(c(`CO[2]`, PIB, Intensidad)) |>
  mutate(name = factor(name, c("PIB", "CO[2]", "Intensidad"))) |>
  ggplot(aes(year, value, color = name, linetype = name)) +
  geom_hline(yintercept = 100, color = "grey70") + geom_line(linewidth = .7) +
  facet_wrap(~q_ing, nrow = 1) +
  scale_color_manual(values = c("grey20", "#D55E00", "#0072B2"), labels = scales::label_parse()) +
  scale_linetype_manual(values = c("solid", "solid", "dashed"), labels = scales::label_parse()) +
  scale_x_continuous(breaks = c(2000, 2010, 2020), labels = c("2000", "'10", "'20")) +
  labs(x = NULL, y = "Índice, 2000 = 100", color = NULL, linetype = NULL) +
  tema + theme(legend.position = "bottom", panel.spacing = unit(1, "lines"))
fig("ext_tendencias_cuartos.png", p, h = 2.8)

# 5. México -----------------------------------------------------------------------------------
mx <- panel |> filter(iso3c == "MEX") |> arrange(year)
mx_idx <- mx |> transmute(year, PIB = 100 * pib / pib[1], `CO[2]~territorial` = 100 * co2 / co2[1],
                          `CO[2]~de~consumo` = 100 * co2_consumo / co2_consumo[1],
                          `Intensidad~territorial` = 100 * (co2 / pib) / (co2[1] / pib[1]),
                          `CO[2]~per~cápita` = 100 * (co2 / poblacion) / (co2[1] / poblacion[1]))
write_csv(mx_idx, "output/tables/ext_mexico_series.csv")
p <- mx_idx |> pivot_longer(-year) |> filter(is.finite(value)) |>
  mutate(name = factor(name, c("PIB", "CO[2]~territorial", "CO[2]~de~consumo", "CO[2]~per~cápita", "Intensidad~territorial"))) |>
  ggplot(aes(year, value, color = name, linetype = name)) +
  geom_hline(yintercept = 100, color = "grey70") + geom_line(linewidth = .7) +
  scale_color_manual(values = c("grey20", "#D55E00", "#E69F00", "#CC79A7", "#0072B2"), labels = scales::label_parse()) +
  scale_linetype_manual(values = c(1, 1, 2, 3, 2), labels = scales::label_parse()) +
  labs(x = NULL, y = "Índice, 2000 = 100", color = NULL, linetype = NULL) + tema +
  theme(legend.text = element_text(size = 8.5))
fig("ext_mexico_series.png", p, w = 6.3, h = 2.8)

# Crecimientos anuales de México y recta de mínimos cuadrados
mxg <- filter(mx, between(year, 2001, 2022))
b_mx <- pendiente(mxg$crec_pib, mxg$crec_co2)
p1 <- ggplot(mxg, aes(100 * crec_pib, 100 * crec_co2)) +
  geom_hline(yintercept = 0, color = "grey75") + geom_vline(xintercept = 0, color = "grey75") +
  geom_abline(slope = b_mx, intercept = 100 * (mean(mxg$crec_co2) - b_mx * mean(mxg$crec_pib)), color = "firebrick") +
  geom_point(size = 1.3) +
  geom_text(data = filter(mxg, year %in% c(2009, 2020, 2021, 2010)), aes(label = year), size = 2.8, vjust = -0.8) +
  labs(x = "Crecimiento del PIB (%)", y = expression("Crecimiento del " * CO[2] * " (%)")) + tema
# Bootstrap de la elasticidad de México: distribución de las réplicas (ilustración del método).
set.seed(3002)
rep_mx <- replicate(2000, { i <- sample.int(nrow(mxg), replace = TRUE); pendiente(mxg$crec_pib[i], mxg$crec_co2[i]) })
q_mx <- quantile(rep_mx, c(.025, .975))
guarda("mx_beta", b_mx, "elasticidad directa de México 2001-2022")
guarda("mx_boot_ee", sd(rep_mx), "error estándar bootstrap de México (réplicas de esta figura)")
guarda("mx_boot_ic_inf", q_mx[[1]], "IC 95% de percentiles de México, réplicas de esta figura")
guarda("mx_boot_ic_sup", q_mx[[2]], "IC 95% de percentiles de México, réplicas de esta figura")
p2 <- ggplot(tibble(r = rep_mx), aes(r)) + geom_histogram(bins = 40, fill = "grey60", color = "white") +
  geom_vline(xintercept = b_mx, color = "firebrick") + geom_vline(xintercept = q_mx, linetype = 2) +
  labs(x = "Elasticidad de México (2,000 réplicas)", y = "Réplicas") + tema
fig("ext_mexico_dispersion.png", p1, w = 3.1, h = 2.5)
fig("ext_mexico_bootstrap.png", p2, w = 3.1, h = 2.5)

# Cifras de México
m <- filter(pa, iso3c == "MEX"); g <- filter(gp, iso3c == "MEX")
guarda("mx_dlog_co2", m$dlog_co2, "cambio log del CO2 de México 2000-2022")
guarda("mx_dlog_pib", m$dlog_pib, "cambio log del PIB de México 2000-2022")
guarda("mx_dlog_intensidad", m$dlog_intensidad, "cambio log de la intensidad de México")
guarda("mx_rango_intensidad", sum(pa$dlog_intensidad < m$dlog_intensidad), "países con mayor reducción de intensidad que México")
guarda("mx_co2_pc_2000", 1e6 * mx$co2[1] / mx$poblacion[1], "CO2 per cápita de México 2000 (t)")
guarda("mx_co2_pc_2022", m$co2_pc_2022, "CO2 per cápita de México 2022 (t)")
guarda("mx_pico_anio", mx$year[which.max(mx$co2)], "año de máximo CO2 territorial de México")
guarda("mx_pico_co2", max(mx$co2), "CO2 territorial máximo de México (Mt)")
guarda("mx_co2_2022", tail(mx$co2, 1), "CO2 territorial de México 2022 (Mt)")
guarda("mx_dlog_consumo", log(tail(mx$co2_consumo, 1) / mx$co2_consumo[1]), "cambio log del CO2 de consumo de México")
guarda("mx_fosil_2000", mx$fosil_pct[1], "mezcla fósil de México 2000 (%)")
guarda("mx_fosil_2022", tail(mx$fosil_pct, 1), "mezcla fósil de México 2022 (%)")
guarda("mx_pib_pc_ppa", m$pib_pc_ppa, "PIB per cápita PPA promedio de México")
guarda("mx_q_ing", match(as.character(m$q_ing), cuartos), "cuarto de ingreso de México (1 = más pobre)")
guarda("mx_beta_post", g$beta_post, "media posterior de la elasticidad de México")
guarda("mx_post_ic_inf", g$ic_inf, "IC creíble de México, inferior")
guarda("mx_post_ic_sup", g$ic_sup, "IC creíble de México, superior")
guarda("mx_p_menor_1", g$p_menor_1, "P(beta < 1) de México")
guarda("mx_contraccion", g$contraccion, "contracción de México")
guarda("mx_ee", g$ee, "error estándar bootstrap de México (tabla de 03)")
pares <- pa |> filter(abs(log_pib_pc_ppa - m$log_pib_pc_ppa) < 0.3) |>
  left_join(select(gp, iso3c, beta_post), by = "iso3c") |>
  transmute(iso3c, pais, pib_pc_ppa, co2_pc_2022, cambio_pib_pct = 100 * (exp(dlog_pib) - 1),
            cambio_co2_pct = 100 * (exp(dlog_co2) - 1), intensidad_anual = 100 * dlog_intensidad / 22,
            clase, beta_post) |> arrange(intensidad_anual)
write_csv(pares, "output/tables/ext_mexico_pares.csv")

# 6. Elasticidades: directas contra posteriores ------------------------------------------------
el <- gp |> select(iso3c, beta, beta_post) |> pivot_longer(-iso3c) |>
  mutate(name = recode(name, beta = "Directa (MCO por país)", beta_post = "Media posterior (Gibbs)"))
p <- ggplot(el, aes(value, fill = name)) +
  geom_histogram(binwidth = .1, position = "identity", alpha = .6, color = "white") +
  geom_vline(xintercept = 1, linetype = 2) +
  scale_fill_manual(values = c("grey50", "#0072B2")) + coord_cartesian(xlim = c(-1, 3)) +
  labs(x = "Elasticidad", y = "Número de países", fill = NULL) + tema + theme(legend.position = "bottom")
fig("ext_elasticidades_hist.png", p, w = 6.3, h = 2.5)
guarda("beta_directa_negativas", sum(gp$beta < 0), "países con elasticidad directa negativa")
guarda("beta_post_min", min(gp$beta_post), "mínima media posterior")
guarda("beta_post_max", max(gp$beta_post), "máxima media posterior")
guarda("beta_directa_sd", sd(gp$beta), "desviación estándar de las elasticidades directas")
guarda("beta_post_sd", sd(gp$beta_post), "desviación estándar de las medias posteriores")
guarda("beta_directa_mediana", median(gp$beta), "mediana de las elasticidades directas")
guarda("beta_directa_menor_0_ic", sum(ep$ic_sup[ep$caso == "todos"] < 0), "países con IC bootstrap entero bajo 0")
guarda("beta_directa_ic_inf_mayor_1", sum(ep$ic_inf[ep$caso == "todos"] > 1), "países con IC bootstrap entero sobre 1")
guarda("ee_mediano", median(gp$ee), "error estándar bootstrap mediano")
guarda("ee_min", min(gp$ee), "error estándar bootstrap mínimo")
guarda("ee_max", max(gp$ee), "error estándar bootstrap máximo")

# Bosque de las 164 medias posteriores con su intervalo creíble (apéndice)
bos <- gp |> left_join(select(pa, iso3c, q_ing), by = "iso3c") |> mutate(pais = fct_reorder(pais, beta_post))
p <- ggplot(bos, aes(beta_post, pais)) +
  geom_vline(xintercept = 1, linetype = 2, color = "grey50") +
  geom_errorbarh(aes(xmin = ic_inf, xmax = ic_sup), height = 0, color = "grey60", linewidth = .3) +
  geom_point(aes(x = beta), shape = 4, size = .7, color = "firebrick") +
  geom_point(size = .8) + coord_cartesian(xlim = c(-1, 3)) +
  labs(x = "Elasticidad: media posterior (punto), IC creíble 95% (línea) y estimación directa (×)", y = NULL) +
  theme_minimal(base_size = 8) + theme(axis.text.y = element_text(size = 4.6), panel.grid.major.y = element_blank())
fig("ext_bosque.png", p, w = 6.3, h = 9)

# Tabla completa de los 164 países (apéndice)
compl <- pa |> select(iso3c, pais, clase, dlog_co2, dlog_pib, q_ing) |>
  left_join(gp, by = c("iso3c", "pais")) |>
  left_join(filter(ep, caso == "todos") |> select(iso3c, ic_b_inf = ic_inf, ic_b_sup = ic_sup), by = "iso3c") |>
  arrange(pais)
write_csv(compl, "output/tables/ext_paises_completo.csv")

# 7. Diagnósticos del Gibbs: se repite exactamente 04 (misma semilla y mismas llamadas) ----------
set.seed(1105)
d <- t_("elasticidad_paises.csv") |> filter(caso == "todos", is.finite(beta), is.finite(ee), ee > 0)
mv <- mv_normal(d$beta, d$ee)
inicios <- list(c(mu = 0, tau = 0.1), c(mu = 1.5, tau = 1), c(mu = -0.5, tau = 0.5), c(mu = 0.7, tau = 2))
cad <- map(inicios, \(ini) gibbs_normal(d$beta, d$ee, 6000, 1000, ini))
mu_s <- unlist(map(cad, "mu")); tau_s <- unlist(map(cad, "tau"))
stopifnot(abs(mean(mu_s) - t_("mv_vs_gibbs.csv")$media_posterior[1]) < 1e-12)   # mismas cadenas que 04
rhat <- function(lista) { n <- length(lista[[1]]); W <- mean(map_dbl(lista, var))
  Bn <- n * var(map_dbl(lista, mean)); sqrt(((n - 1) / n * W + Bn / n) / W) }
ess <- \(lista) unname(coda::effectiveSize(coda::mcmc.list(map(lista, coda::mcmc))))
# R-hat dividido: cada cadena se parte en dos mitades (8 medias cadenas); detecta tendencias dentro de una cadena
rhat_div <- \(lista) rhat(flatten(map(lista, \(x) list(x[1:(length(x) / 2)], x[(length(x) / 2 + 1):length(x)]))))
beta_l <- map(seq_len(nrow(d)), \(j) map(cad, \(c) c$beta[, j]))
rh_b <- map_dbl(beta_l, rhat); es_b <- map_dbl(beta_l, ess)
diag_g <- tibble(
  parametro = c("mu", "tau", "beta_i (máximo o mínimo de los 164)"),
  rhat = c(rhat(map(cad, "mu")), rhat(map(cad, "tau")), max(rh_b)),
  rhat_dividido = c(rhat_div(map(cad, "mu")), rhat_div(map(cad, "tau")), max(map_dbl(beta_l, rhat_div))),
  ess = c(ess(map(cad, "mu")), ess(map(cad, "tau")), min(es_b)),
  media = c(mean(mu_s), mean(tau_s), NA), sd_posterior = c(sd(mu_s), sd(tau_s), NA)) |>
  mutate(ee_montecarlo = sd_posterior / sqrt(ess))
write_csv(diag_g, "output/tables/ext_gibbs_diagnosticos.csv")
guarda("gibbs_beta_rhat_mayor_1.01", sum(rh_b > 1.01), "países cuyo beta_i tiene R-hat mayor que 1.01")
guarda("gibbs_beta_ess_mediano", median(es_b), "ESS mediano de los 164 beta_i")

# Autocorrelación de las cadenas (promedio de las cuatro) hasta el rezago 30
acf_c <- \(lista, nombre) tibble(rezago = 0:30, acf = rowMeans(sapply(lista, \(x) acf(x, 30, plot = FALSE)$acf[, 1, 1])), parametro = nombre)
ac <- bind_rows(acf_c(map(cad, "mu"), "mu"), acf_c(map(cad, "tau"), "tau"))
write_csv(ac, "output/tables/ext_gibbs_acf.csv")
p1 <- ggplot(ac, aes(rezago, acf)) + geom_hline(yintercept = 0, color = "grey60") +
  geom_segment(aes(xend = rezago, yend = 0)) + facet_wrap(~parametro, labeller = label_parsed) +
  labs(x = "Rezago (iteraciones)", y = "Autocorrelación") + tema
fig("ext_gibbs_acf.png", p1, h = 2.2)
# Media acumulada de cada cadena
run <- map_dfr(seq_along(cad), \(i) tibble(it = seq_along(cad[[i]]$mu), cadena = factor(i),
                                            mu = cumsum(cad[[i]]$mu) / it, tau = cumsum(cad[[i]]$tau) / it)) |>
  pivot_longer(c(mu, tau), names_to = "parametro")
p2 <- ggplot(run, aes(it, value, color = cadena)) + geom_line(linewidth = .4) +
  facet_wrap(~parametro, scales = "free_y", labeller = label_parsed) +
  labs(x = "Iteración (después del calentamiento)", y = "Media acumulada", color = "Cadena") + tema
fig("ext_gibbs_media_acumulada.png", p2, h = 2.2)
# Primeras iteraciones sin calentamiento desde los mismos inicios dispersos (cuánto tarda en llegar)
set.seed(3003)
arr <- map_dfr(seq_along(inicios), \(i) { g <- gibbs_normal(d$beta, d$ee, 60, 0, inicios[[i]])
  tibble(it = c(0, seq_along(g$mu)), cadena = factor(i), mu = c(inicios[[i]][["mu"]], g$mu),
         tau = c(inicios[[i]][["tau"]], g$tau)) }) |> pivot_longer(c(mu, tau), names_to = "parametro")
p3 <- ggplot(arr, aes(it, value, color = cadena)) + geom_line(linewidth = .5) + geom_point(size = .5) +
  facet_wrap(~parametro, scales = "free_y", labeller = label_parsed) +
  labs(x = "Iteración (sin calentamiento)", y = NULL, color = "Cadena") + tema
fig("ext_gibbs_arranque.png", p3, h = 2.2)

# 8. Máxima verosimilitud: verosimilitud perfil de tau, errores estándar e intervalos ---------------
# Para tau fijo, el mu que maximiza es la media ponderada con pesos 1/(s_i^2 + tau^2).
ll <- \(mu, tau) sum(dnorm(d$beta, mu, sqrt(d$ee^2 + tau^2), log = TRUE))
mu_hat <- \(tau) { w <- 1 / (d$ee^2 + tau^2); sum(w * d$beta) / sum(w) }
rej <- seq(0.10, 0.45, by = 0.001)
perfil <- tibble(tau = rej, mu = map_dbl(rej, mu_hat), logv = map2_dbl(mu, tau, ll)) |> mutate(rel = logv - max(logv))
tau_mv <- rej[which.max(perfil$logv)]
ic_perfil <- range(perfil$tau[perfil$rel >= -qchisq(.95, 1) / 2])
# Errores estándar por la información observada (hessiano numérico de -log L en (mu, tau))
nll <- \(th) -ll(th[1], th[2])
H <- optimHess(c(mv[["mu"]], mv[["tau"]]), nll)
ee_mv <- sqrt(diag(solve(H)))
mvx <- tibble(parametro = c("mu", "tau"), estimado = unname(mv), ee_informacion = ee_mv,
              wald_inf = unname(mv) - 1.96 * ee_mv, wald_sup = unname(mv) + 1.96 * ee_mv,
              perfil_inf = c(NA, ic_perfil[1]), perfil_sup = c(NA, ic_perfil[2]))
# Intervalo de verosimilitud perfil para mu (maximizando tau para cada mu)
rej_mu <- seq(0.55, 0.85, by = 0.001)
pmu <- map_dbl(rej_mu, \(m) -optimize(\(t) -ll(m, t), c(0.01, 1))$objective)
ic_mu <- range(rej_mu[pmu - max(pmu) >= -qchisq(.95, 1) / 2])
mvx$perfil_inf[1] <- ic_mu[1]; mvx$perfil_sup[1] <- ic_mu[2]
write_csv(mvx, "output/tables/ext_mv.csv")
write_csv(perfil, "output/tables/ext_mv_perfil_tau.csv")
dens_tau <- density(tau_s)
p <- ggplot() +
  geom_line(data = perfil, aes(tau, exp(rel), color = "Verosimilitud perfil (relativa)"), linewidth = .8) +
  geom_line(data = tibble(x = dens_tau$x, y = dens_tau$y / max(dens_tau$y)), aes(x, y, color = "Posterior de Gibbs (escalada)"),
            linewidth = .8, linetype = 2) +
  geom_hline(yintercept = exp(-qchisq(.95, 1) / 2), linetype = 3, color = "grey40") +
  scale_color_manual(values = c("#0072B2", "grey20")) + coord_cartesian(xlim = c(.12, .42)) +
  labs(x = expression(tau), y = "Relativa al máximo", color = NULL) + tema + theme(legend.position = "bottom")
fig("ext_mv_perfil.png", p, w = 4.2, h = 2.6)

# Posteriores marginales de mu y tau con el estimador de MV marcado
pt <- tibble(valor = c(mu_s, tau_s), parametro = rep(c("mu", "tau"), each = length(mu_s)))
p <- ggplot(pt, aes(valor)) + geom_histogram(bins = 60, fill = "grey65", color = "white") +
  geom_vline(data = tibble(parametro = c("mu", "tau"), v = unname(mv)), aes(xintercept = v), color = "firebrick") +
  facet_wrap(~parametro, scales = "free", labeller = label_parsed) +
  labs(x = NULL, y = "Extracciones") + tema
fig("ext_posteriores.png", p, h = 2.2)

# 9. Sensibilidad a la distribución a priori de tau ---------------------------------------------
# Con a priori p(tau^2) ∝ (tau^2)^(-a), la condicional de tau^2 es Gamma-inversa con forma
# k/2 + a - 1 y la misma tasa. a = 1/2 es la plana en tau (la de 04), a = 0 la plana en tau^2,
# a = 1 la de Jeffreys para una varianza. También una Gamma-inversa propia IG(1, 1) en tau^2.
gibbs_prior <- function(b, s, a = 0.5, ig = NULL, n_iter = 6000, cal = 1000) {
  k <- length(b); mu <- mean(b); tau2 <- var(b); K <- n_iter - cal; out <- matrix(NA_real_, K, 2)
  for (it in seq_len(n_iter)) {
    prec <- 1 / s^2 + 1 / tau2
    beta <- rnorm(k, (b / s^2 + mu / tau2) / prec, sqrt(1 / prec))
    mu <- rnorm(1, mean(beta), sqrt(tau2 / k))
    S <- sum((beta - mu)^2) / 2
    tau2 <- if (is.null(ig)) 1 / rgamma(1, k / 2 + a - 1, rate = S) else 1 / rgamma(1, k / 2 + ig[1], rate = S + ig[2])
    if (it > cal) out[it - cal, ] <- c(mu, sqrt(tau2))
  }
  out
}
set.seed(3004)
prs <- list(`Plana en tau (la del informe)` = list(a = .5), `Plana en tau^2` = list(a = 0),
            `Jeffreys, 1/tau^2` = list(a = 1), `Gamma-inversa(1, 1) en tau^2` = list(ig = c(1, 1)))
sens <- imap_dfr(prs, \(pr, nm) { o <- do.call(gibbs_prior, c(list(d$beta, d$ee), pr))
  tibble(a_priori = nm, mu = mean(o[, 1]), mu_inf = quantile(o[, 1], .025), mu_sup = quantile(o[, 1], .975),
         tau = mean(o[, 2]), tau_inf = quantile(o[, 2], .025), tau_sup = quantile(o[, 2], .975)) })
write_csv(sens, "output/tables/ext_gibbs_priors.csv")

# 10. Pruebas de permutación: distribución nula de dos correlaciones ------------------------------
set.seed(3005)
pb <- pa |> left_join(select(gp, iso3c, beta_post), by = "iso3c")
nul <- function(x, y, nombre) { ok <- is.finite(x) & is.finite(y); x <- x[ok]; y <- y[ok]
  tibble(par = nombre, rho_obs = cor(x, y, method = "spearman"),
         rho = replicate(10000, cor(x, sample(y), method = "spearman"))) }
nl <- bind_rows(nul(pb$log_pib_pc_ppa, pb$dlog_intensidad, "Ingreso y cambio en intensidad"),
                nul(pb$capital_humano, pb$beta_post, "Educación y elasticidad"))
write_csv(nl |> group_by(par) |> summarise(rho_obs = first(rho_obs), sd_nula = sd(rho),
                                           q975_nula = quantile(abs(rho), .95),
                                           p = (1 + sum(abs(rho) >= abs(first(rho_obs)))) / (n() + 1)),
          "output/tables/ext_permutacion.csv")
p <- ggplot(nl, aes(rho)) + geom_histogram(bins = 50, fill = "grey65", color = "white") +
  geom_vline(aes(xintercept = rho_obs), color = "firebrick") +
  geom_vline(aes(xintercept = -rho_obs), color = "firebrick", linetype = 3) +
  facet_wrap(~par) + labs(x = expression("Correlación de Spearman con la variable permutada (" * rho * "*)"), y = "Permutaciones") + tema
fig("ext_permutacion.png", p, h = 2.3)

cifras <- bind_rows(cifras)
write_csv(cifras, "output/tables/ext_cifras.csv")
print(cifras, n = 80, width = 200)
print(diag_g, width = 200); print(mvx); print(sens); print(tab_q |> select(-total), n = 20)
