# Sensibilidad: bootstrap por bloques móviles para la elasticidad de cada país.
# El bootstrap de 03 remuestrea los 22 años de cada país como si fueran independientes
# (Chihara y Hesterberg, sec. 9.5: ese bootstrap supone datos i.i.d.). Aquí se revisa si
# los residuos tienen autocorrelación y se repite el análisis remuestreando bloques de años
# consecutivos. Longitud de bloque: l = 3, cercana a n^(1/3) = 22^(1/3) = 2.8 (Hall, Horowitz
# y Jing, 1995); se reportan también l = 2, 4 y 5. Una simulación con n = 22 compara la
# cobertura de los dos bootstraps.
# Entrada: data/processed/panel.rds, output/tables/elasticidad_paises.csv.
# Salida: output/tables/bloques_autocorrelacion.csv, bloques_comparacion.csv, bloques_paises.csv,
#         bloques_agrupada.csv, bloques_gibbs.csv, bloques_simulacion.csv

suppressPackageStartupMessages(library(tidyverse))
source("R/funciones.R")
set.seed(2027)
B <- 2000
panel <- readRDS("data/processed/panel.rds") |>
  filter(between(year, 2001, 2022), is.finite(crec_co2), is.finite(crec_pib)) |>
  arrange(iso3c, year)                                   # los bloques necesitan años en orden
stopifnot(all(tapply(panel$year, panel$iso3c, \(a) all(diff(a) == 1))))
paises <- split(panel, panel$iso3c)

# 1. Autocorrelación de los residuos de cada país -------------------------------------------
# Residuo del país i en el año t: crecimiento del CO2 menos la recta ajustada por mínimos cuadrados.
residuos <- \(x, y) { b <- pendiente(x, y); y - mean(y) - b * (x - mean(x)) }
r_res <- \(z, h = 1) autocor(residuos(z$crec_pib, z$crec_co2), h)
ac <- tibble(iso3c = names(paises),
             r1 = map_dbl(paises, r_res), r2 = map_dbl(paises, r_res, h = 2),
             r1_pib = map_dbl(paises, \(z) autocor(z$crec_pib)))
# Prueba de permutación de la autocorrelación media: si los años de cada país fueran
# intercambiables, reordenarlos al azar no cambiaría la distribución de la media de r1.
nula <- replicate(2000, mean(map_dbl(paises, \(z) r_res(z[sample.int(nrow(z)), ]))))
banda <- 2 / sqrt(22)
autoc <- tibble(
  medida = c("r1 media de los residuos", "r1 media esperada sin dependencia (permutación)",
             "p de permutación bilateral, r1 media", "r2 media de los residuos",
             "países con r1 > 2/sqrt(n)", "países con r1 < -2/sqrt(n)",
             "r1 media del crecimiento del PIB", "países"),
  valor = c(mean(ac$r1), mean(nula),
            (1 + sum(abs(nula - mean(nula)) >= abs(mean(ac$r1) - mean(nula)))) / (length(nula) + 1),
            mean(ac$r2), sum(ac$r1 > banda), sum(ac$r1 < -banda), mean(ac$r1_pib), nrow(ac)))
write_csv(autoc, "output/tables/bloques_autocorrelacion.csv")
print(autoc)

# 2. Elasticidad por país: bootstrap de años (l = 1) contra bloques (l = 2 a 5) ---------------
# Sin 2020, los bloques unen 2019 con 2021 (años consecutivos de la serie que queda).
por_pais <- function(d, l) {
  map_dfr(split(d, d$iso3c), \(z) as_tibble_row(bootstrap_pendiente_bloques(z$crec_pib, z$crec_co2, l, B)),
          .id = "iso3c")
}
casos <- list(todos = panel, sin_2020 = filter(panel, year != 2020))
res <- expand_grid(caso = names(casos), l = 1:5) |>
  mutate(tabla = map2(caso, l, \(c, l) por_pais(casos[[c]], l))) |> unnest(tabla)
write_csv(filter(res, l == 3) |> mutate(metodo = "bloques_l3"), "output/tables/bloques_paises.csv")

# Para comparar con 03 se usa también la tabla publicada (bootstrap de años con otra semilla):
# la diferencia entre l = 1 y esa tabla muestra cuánto cambia solo por el azar del bootstrap.
publicada <- read_csv("output/tables/elasticidad_paises.csv", show_col_types = FALSE) |>
  transmute(caso, l = 0L, iso3c, beta, ee, ic_inf, ic_sup)
comp <- bind_rows(publicada, res) |>
  group_by(caso, l) |>
  summarise(metodo = if (first(l) == 0) "Años independientes (tabla de 03)" else
                       if (first(l) == 1) "Años independientes (otra semilla)" else
                         sprintf("Bloques de %d años", first(l)),
            ee_mediana = median(ee), ancho_medio = mean(ic_sup - ic_inf),
            ic_sup_menor_1 = sum(ic_sup < 1), ic_inf_mayor_1 = sum(ic_inf > 1),
            ic_inf_mayor_0 = sum(ic_inf > 0),
            mex = sprintf("[%.2f, %.2f]", ic_inf[iso3c == "MEX"], ic_sup[iso3c == "MEX"]),
            .groups = "drop") |>
  arrange(desc(caso), l)
# Cuántos países cambian de clasificación (IC entero bajo 1) entre años independientes y l = 3
cambia <- res |> filter(l %in% c(1, 3)) |> select(caso, l, iso3c, ic_sup) |>
  pivot_wider(names_from = l, values_from = ic_sup, names_prefix = "l") |>
  group_by(caso) |> summarise(cambian = sum((l1 < 1) != (l3 < 1)),
                              cambian_lejos = sum((l1 < 1) != (l3 < 1) & pmin(abs(l1 - 1), abs(l3 - 1)) > 0.1))
comp <- left_join(comp, cambia, by = "caso") |>
  mutate(across(c(cambian, cambian_lejos), \(v) ifelse(l == 3, v, NA_integer_)))
write_csv(comp, "output/tables/bloques_comparacion.csv")
print(comp, width = Inf)
razon <- res |> filter(caso == "todos", l %in% c(1, 3)) |> select(l, iso3c, ee) |>
  pivot_wider(names_from = l, values_from = ee, names_prefix = "l") |> mutate(r = l3 / l1)
print(quantile(razon$r, c(.1, .25, .5, .75, .9)))

# 3. Elasticidad agrupada -------------------------------------------------------------------
# El bootstrap de 03 remuestra países completos: cada país lleva sus 22 años juntos, así que ya
# respeta cualquier dependencia entre los años de un mismo país. Lo que no cubre son los choques
# comunes a todos los países en un mismo año (2009, 2020). Como comprobación se remuestran
# años del calendario, los mismos para todos los países: sueltos (l = 1, solo choques comunes)
# y en bloques de 3 (choques comunes y dependencia entre años vecinos).
agrupada_bloques_anios <- function(d, l = 3) {
  s <- d |> group_by(year) |>
    summarise(n = n(), sx = sum(crec_pib), sy = sum(crec_co2),
              sxx = sum(crec_pib^2), sxy = sum(crec_pib * crec_co2), .groups = "drop")
  pool <- \(i) { N <- sum(s$n[i]); (sum(s$sxy[i]) - sum(s$sx[i]) * sum(s$sy[i]) / N) /
                   (sum(s$sxx[i]) - sum(s$sx[i])^2 / N) }
  m <- nrow(s); k <- ceiling(m / l); ini <- seq_len(m - l + 1)
  bs <- replicate(B, { st <- ini[sample.int(length(ini), k, replace = TRUE)]
                       pool(as.vector(outer(0:(l - 1), st, `+`))[seq_len(m)]) })
  c(estimado = pool(seq_len(m)), ee = sd(bs), ic_inf = unname(quantile(bs, .025)),
    ic_sup = unname(quantile(bs, .975)))
}
agr03 <- read_csv("output/tables/elasticidad_agrupada.csv", show_col_types = FALSE) |>
  filter(estadistico == "agrupada") |> transmute(caso, metodo = "Países completos (03)", estimado, ee, ic_inf, ic_sup)
agr_b <- expand_grid(caso = c("Todos los años (2001-2022)", "Sin 2020"), l = c(1, 3)) |>
  mutate(r = map2(caso, l, \(c, l) as_tibble_row(agrupada_bloques_anios(
           if (c == "Sin 2020") filter(panel, year != 2020) else panel, l))),
         metodo = ifelse(l == 1, "Años del calendario sueltos", "Bloques de 3 años del calendario")) |>
  unnest(r) |> select(-l)
agr <- bind_rows(agr03, agr_b) |> arrange(desc(caso), metodo)
write_csv(agr, "output/tables/bloques_agrupada.csv")
print(agr)

# 4. Modelo de dos niveles con los errores estándar de bloques -------------------------------
# Mismo Gibbs y máxima verosimilitud que 04, cambiando s_i por el error estándar con l = 3.
dos_niveles <- function(d) {
  mv <- mv_normal(d$beta, d$ee)
  ini <- list(c(mu = 0, tau = 0.1), c(mu = 1.5, tau = 1), c(mu = -0.5, tau = 0.5), c(mu = 0.7, tau = 2))
  cad <- map(ini, \(i) gibbs_normal(d$beta, d$ee, 6000, 1000, i))
  mu_s <- unlist(map(cad, "mu")); tau_s <- unlist(map(cad, "tau")); bet <- do.call(rbind, map(cad, "beta"))
  p1 <- colMeans(bet < 1)
  tibble(mu_mv = mv[["mu"]], tau_mv = mv[["tau"]], mu_post = mean(mu_s), tau_post = mean(tau_s),
         mu_ic_inf = quantile(mu_s, .025), mu_ic_sup = quantile(mu_s, .975),
         p_menor_1_mayor_09 = sum(p1 > .9), p_menor_1_entre_08_09 = sum(p1 > .8 & p1 <= .9),
         p_menor_1_menor_01 = sum(p1 < .1))
}
gib <- bind_rows(
  dos_niveles(filter(publicada, caso == "todos")) |> mutate(errores = "Años independientes (tabla de 03)"),
  dos_niveles(filter(res, caso == "todos", l == 1)) |> mutate(errores = "Años independientes (otra semilla)"),
  dos_niveles(filter(res, caso == "todos", l == 3)) |> mutate(errores = "Bloques de 3 años")) |>
  relocate(errores)
write_csv(gib, "output/tables/bloques_gibbs.csv")
print(gib, width = Inf)

# 5. Simulación: cobertura de los intervalos con n = 22 ---------------------------------------
# x_t y e_t son AR(1); y_t = 0.7 x_t + e_t. Se mide qué fracción de los intervalos de
# percentiles al 95% contiene la pendiente verdadera 0.7. El escenario "como los datos" usa
# las autocorrelaciones medias observadas del PIB y de los residuos.
ar1 <- function(n, phi) { e <- numeric(n + 50); z <- rnorm(n + 50)
  for (t in 2:(n + 50)) e[t] <- phi * e[t - 1] + z[t]; e[-(1:50)] }
cobertura <- function(phi_x, phi_e, R = 2000, n = 22, beta = 0.7) {
  r <- replicate(R, { x <- ar1(n, phi_x); y <- beta * x + ar1(n, phi_e)
    sapply(1:4, \(l) { b <- bootstrap_pendiente_bloques(x, y, l, 999)
                       c(b[["ic_inf"]] <= beta & beta <= b[["ic_sup"]], b[["ic_sup"]] - b[["ic_inf"]]) }) })
  tibble(phi_pib = phi_x, phi_residuo = phi_e, l = 1:4,
         cobertura = rowMeans(r[1, , ]), ancho_medio = rowMeans(r[2, , ]))
}
esc <- tibble(phi_x = c(0, round(mean(ac$r1_pib), 2), 0.3, 0.5), phi_e = c(0, round(mean(ac$r1), 2), 0.3, 0.5),
              escenario = c("Sin dependencia", "Como los datos", "Dependencia moderada", "Dependencia fuerte"))
sim <- pmap_dfr(esc, \(phi_x, phi_e, escenario) cobertura(phi_x, phi_e) |> mutate(escenario = escenario)) |>
  relocate(escenario)
write_csv(sim, "output/tables/bloques_simulacion.csv")
print(sim, n = Inf)
