# Elasticidad CO2-PIB por país con bootstrap, y elasticidad agrupada con bootstrap de países.
# Cada caso se calcula con todos los años (2001-2022) y sin 2020 (año de la pandemia).
# Entrada: data/processed/panel.rds. Salida: output/tables/elasticidad_paises.csv,
# elasticidad_agrupada.csv, elasticidad_seis_paises.csv, output/figures/fig3_bootstrap.png

suppressPackageStartupMessages(library(tidyverse))
source("R/funciones.R")
set.seed(2026)
dir.create("output/figures", showWarnings = FALSE, recursive = TRUE)
B <- 2000
panel <- readRDS("data/processed/panel.rds") |>
  filter(between(year, 2001, 2022), is.finite(crec_co2), is.finite(crec_pib))
tema <- theme_minimal(base_size = 10) + theme(axis.text = element_text(size = 9))   # figura al tamaño impreso

# 1. Elasticidad de cada país y su error estándar bootstrap (remuestreo de años) -----------
por_pais <- function(d) {
  d |> group_by(iso3c, pais) |>
    summarise(n = n(), res = list(bootstrap_pendiente(crec_pib, crec_co2, B)), .groups = "drop") |>
    mutate(res = map(res, \(r) as_tibble_row(r))) |> unnest(res)
}
el_todos <- por_pais(panel) |> mutate(caso = "todos")
el_sin20 <- por_pais(filter(panel, year != 2020)) |> mutate(caso = "sin_2020")
write_csv(bind_rows(el_todos, el_sin20), "output/tables/elasticidad_paises.csv")

# 2. Elasticidad agrupada y mediana de los países, con bootstrap de países -----------------
# La pendiente agrupada se arma con sumas por país, así cada remuestra de países es rápida.
agrupar <- function(d, nombre) {
  s <- d |> group_by(iso3c) |>
    summarise(n = n(), sx = sum(crec_pib), sy = sum(crec_co2),
              sxx = sum(crec_pib^2), sxy = sum(crec_pib * crec_co2), .groups = "drop")
  beta_pais <- map_dbl(split(d, d$iso3c), \(z) pendiente(z$crec_pib, z$crec_co2))
  pool <- \(i) { N <- sum(s$n[i]); (sum(s$sxy[i]) - sum(s$sx[i]) * sum(s$sy[i]) / N) /
                 (sum(s$sxx[i]) - sum(s$sx[i])^2 / N) }
  est <- c(agrupada = pool(seq_len(nrow(s))), mediana = median(beta_pais))
  bs <- replicate(B, { i <- sample.int(nrow(s), replace = TRUE)
                       c(pool(i), median(beta_pais[i])) })
  rownames(bs) <- names(est)
  list(tabla = tibble(caso = nombre, estadistico = names(est), estimado = est,
                      ee = apply(bs, 1, sd), ic_inf = apply(bs, 1, quantile, .025),
                      ic_sup = apply(bs, 1, quantile, .975)),
       boot = tibble(caso = nombre, agrupada = bs["agrupada", ]))
}
a1 <- agrupar(panel, "Todos los años (2001-2022)")
a2 <- agrupar(filter(panel, year != 2020), "Sin 2020")
agr <- bind_rows(a1$tabla, a2$tabla)
write_csv(agr, "output/tables/elasticidad_agrupada.csv")
print(agr)

# Figura 3: distribución bootstrap de la elasticidad agrupada
bh <- bind_rows(a1$boot, a2$boot)
est <- filter(agr, estadistico == "agrupada")
# Dos curvas de densidad en vez de histogramas encimados; la línea vertical es la estimación
p <- ggplot(bh, aes(agrupada, color = caso, linetype = caso)) +
  geom_density(linewidth = .8, key_glyph = "path") +
  geom_vline(data = est, aes(xintercept = estimado, color = caso, linetype = caso),
             linewidth = .4, show.legend = FALSE) +
  scale_color_manual(values = c("grey25", "firebrick")) +
  scale_linetype_manual(values = c("dashed", "solid")) +
  labs(x = "Elasticidad agrupada (réplicas bootstrap)", y = "Densidad",
       color = NULL, linetype = NULL) +
  tema + theme(legend.position = "bottom")
ggsave("output/figures/fig3_bootstrap.png", p, width = 3.4, height = 2.2, dpi = 300)

# 3. Seis países: elasticidad con intervalo bootstrap (todos los años y sin 2020) ----------
sel <- c("MEX", "USA", "CHN", "IND", "DEU", "BRA")
seis <- bind_rows(el_todos, el_sin20) |> filter(iso3c %in% sel) |>
  select(caso, iso3c, pais, n, beta, ic_inf, ic_sup) |> arrange(match(iso3c, sel), caso)
write_csv(seis, "output/tables/elasticidad_seis_paises.csv")
print(seis)
message(sprintf("Países con elasticidad < 1: %d de %d", sum(el_todos$beta < 1), nrow(el_todos)))

# 4. Comprobación: elasticidad con efectos fijos de país (solo variación dentro de cada país)
#    y con efectos fijos de país y año (quita además los choques comunes, como 2009 y 2020)
fe <- \(d) coef(lm(crec_co2 ~ crec_pib + factor(iso3c), data = d))[["crec_pib"]]
fe2 <- \(d) coef(lm(crec_co2 ~ crec_pib + factor(iso3c) + factor(year), data = d))[["crec_pib"]]
ef <- tibble(caso = c("Todos los años (2001-2022)", "Sin 2020"),
             efectos_fijos = c(fe(panel), fe(filter(panel, year != 2020))),
             efectos_fijos_pais_anio = c(fe2(panel), fe2(filter(panel, year != 2020))))
write_csv(ef, "output/tables/elasticidad_efectos_fijos.csv")
print(ef)
