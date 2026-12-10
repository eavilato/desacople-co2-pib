# Relaciones entre variables: correlación de Spearman con prueba de permutación e intervalo
# bootstrap. Dos medidas de desacople: la elasticidad (media posterior) y el cambio en la
# intensidad de carbono (cambio log del CO2 menos cambio log del PIB). Los signos esperados
# vienen de la propuesta, pero versiones previas del análisis ya habían calculado algunas de
# estas correlaciones: las 12 pruebas (6 variables x 2 medidas) son exploratorias y sus
# valores p no se ajustan por multiplicidad.
# Entrada: output/tables/paises.csv, gibbs_paises.csv.
# Salida: output/tables/relaciones.csv, output/figures/fig5_relaciones.png,
#         output/tables/correlaciones_desarrollo.csv

suppressPackageStartupMessages(library(tidyverse))
source("R/funciones.R")
set.seed(2027)
paises <- read_csv("output/tables/paises.csv", show_col_types = FALSE) |>
  left_join(read_csv("output/tables/gibbs_paises.csv", show_col_types = FALSE) |>
              select(iso3c, beta_post), by = "iso3c")

x_vars <- c(log_pib_pc_ppa = "Ingreso (log PIB per cápita PPA)",
            capital_humano = "Educación (capital humano, PWT)",
            fosil_pct = "Mezcla fósil (% de la energía)",
            esperanza_vida = "Esperanza de vida 2020-22",
            idh = "IDH 2020-22",
            cantril = "Escalera de Cantril 2015-22")
y_vars <- c(beta_post = "Elasticidad", dlog_intensidad = "Cambio en intensidad de carbono")

rel <- expand_grid(x = names(x_vars), y = names(y_vars)) |>
  mutate(res = map2(x, y, \(a, b) cor_permutacion(paises[[a]], paises[[b]]))) |>
  unnest(res) |> mutate(x_lab = x_vars[x], y_lab = y_vars[y])
write_csv(rel, "output/tables/relaciones.csv")
print(rel |> select(x_lab, y_lab, n, rho, p_perm, ic_inf, ic_sup), n = 20, width = 200)

# Figura 5: dos variables clave (ingreso y educación) contra las dos medidas de desacople.
# Etiquetas cortas para que quepan en los paneles; figura al tamaño impreso con letra de 9 a 10 pt.
cortas_x <- c(log_pib_pc_ppa = "Ingreso\n(log PIB pc PPA)", capital_humano = "Educación\n(capital humano)")
cortas_y <- c(beta_post = "Elasticidad", dlog_intensidad = "Cambio en\nintensidad")
pl <- paises |> select(iso3c, beta_post, dlog_intensidad, log_pib_pc_ppa, capital_humano) |>
  pivot_longer(c(log_pib_pc_ppa, capital_humano), names_to = "x", values_to = "xv") |>
  pivot_longer(c(beta_post, dlog_intensidad), names_to = "y", values_to = "yv") |>
  mutate(x = factor(cortas_x[x], levels = cortas_x), y = factor(cortas_y[y], levels = cortas_y))
p <- ggplot(pl, aes(xv, yv)) + geom_point(alpha = .5, size = .9, na.rm = TRUE) +
  geom_smooth(method = "loess", se = FALSE, color = "firebrick", linewidth = .7,
              formula = y ~ x, na.rm = TRUE) +
  facet_grid(y ~ x, scales = "free", switch = "both") +
  labs(x = NULL, y = NULL) + theme_minimal(base_size = 10) +
  theme(strip.placement = "outside", strip.text = element_text(face = "bold", size = 9),
        axis.text = element_text(size = 8.5))
ggsave("output/figures/fig5_relaciones.png", p, width = 3.3, height = 2.6, dpi = 300)   # ancho impreso

# Correlaciones entre las variables de desarrollo (ingreso, educación, salud y bienestar),
# que pide la descripción del proyecto. Se calculan al final para no cambiar la secuencia
# aleatoria de las 12 pruebas anteriores. Spearman con todos los países que tienen el par.
v_des <- c(log_pib_pc_ppa = "Ingreso (log PIB pc PPA)", capital_humano = "Educación (capital humano)",
           esperanza_vida = "Esperanza de vida", mortalidad_5 = "Mortalidad de menores de 5",
           cantril = "Escalera de Cantril")
des <- combn(names(v_des), 2, simplify = FALSE) |>
  map(\(v) tibble(x = v[1], y = v[2], cor_permutacion(paises[[v[1]]], paises[[v[2]]]))) |>
  list_rbind() |> mutate(x_lab = v_des[x], y_lab = v_des[y])
write_csv(des, "output/tables/correlaciones_desarrollo.csv")
print(des |> select(x_lab, y_lab, n, rho, p_perm, ic_inf, ic_sup), width = 200)
