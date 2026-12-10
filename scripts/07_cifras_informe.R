# Cifras del texto del informe que no salen directamente de las tablas de 02 a 06:
# sensibilidad de tau, correlaciones con la elasticidad directa, cota de atenuación, cuartos de
# ingreso, países de ingreso parecido al de México, salud con promedio 2000-2022 y el bootstrap
# de la diferencia entre la elasticidad agrupada con y sin 2020 (mismos países en cada remuestra).
# Entrada: data/processed/panel.rds, output/tables/paises.csv, gibbs_paises.csv, relaciones.csv.
# Salida: output/tables/cifras_informe.csv (cifra, valor, descripcion)

suppressPackageStartupMessages(library(tidyverse))
source("R/funciones.R")
set.seed(2028)
B <- 2000
t_ <- \(f) read_csv(file.path("output", "tables", f), show_col_types = FALSE)
gp <- t_("gibbs_paises.csv"); rel <- t_("relaciones.csv")
pa <- t_("paises.csv") |> left_join(select(gp, iso3c, beta_d = beta, ee), by = "iso3c")
sp <- \(x, y) cor(x, y, method = "spearman", use = "complete.obs")
cifras <- list()
guarda <- \(cifra, valor, descripcion) cifras[[cifra]] <<- tibble(cifra, valor, descripcion)

# 1. Sensibilidad de tau: máxima verosimilitud si los errores estándar fueran k veces los usados
tau_k <- \(k) { s <- gp$ee * k
  o <- optim(c(0.7, log(0.25)), \(q) -sum(dnorm(gp$beta, q[1], sqrt(s^2 + exp(2 * q[2])), log = TRUE)))
  exp(o$par[2]) }
guarda("tau_ee_x1.25", tau_k(1.25), "tau de MV con errores estándar 25% mayores")
guarda("tau_ee_x0.8", tau_k(0.8), "tau de MV con errores estándar 20% menores")

# 2. Correlaciones de Spearman con la elasticidad directa (sin contracción hacia la media)
for (v in c("log_pib_pc_ppa", "capital_humano", "fosil_pct"))
  guarda(paste0("rho_directa_", v), sp(pa$beta_d, pa[[v]]), paste("Spearman de la elasticidad directa con", v))
guarda("rho_ee_ingreso", sp(pa$ee, pa$log_pib_pc_ppa), "Spearman entre error estándar e ingreso")
guarda("rho_ingreso_dlog_pib", sp(pa$log_pib_pc_ppa, pa$dlog_pib), "Spearman ingreso con cambio log del PIB")
guarda("rho_ingreso_dlog_co2", sp(pa$log_pib_pc_ppa, pa$dlog_co2), "Spearman ingreso con cambio log del CO2")

# 3. Cota por atenuación: el extremo del IC del ingreso dividido entre la raíz de la fiabilidad
fiab <- median(1 - gp$contraccion)
ic_ing <- filter(rel, x == "log_pib_pc_ppa", y == "beta_post")
guarda("fiabilidad_mediana", fiab, "fiabilidad mediana de la elasticidad (1 - contracción)")
guarda("cota_atenuacion_ingreso", max(abs(c(ic_ing$ic_inf, ic_ing$ic_sup))) / sqrt(fiab),
       "cota de la correlación ingreso-elasticidad corregida por atenuación")

# 4. Desacople por cuartos de ingreso y CO2 per cápita mediano
pa <- pa |> mutate(q_ing = cut(log_pib_pc_ppa, quantile(log_pib_pc_ppa, 0:4 / 4, na.rm = TRUE),
                               labels = FALSE, include.lowest = TRUE))
cu <- \(c, q = 1:4) sum(pa$clase == c & pa$q_ing %in% q)
guarda("absoluto_total", cu("absoluto"), "países con desacople absoluto y dato de ingreso")
guarda("absoluto_cuarto_rico", cu("absoluto", 4), "de ellos, en el cuarto más rico")
guarda("absoluto_cuarto_pobre", cu("absoluto", 1), "de ellos, en el cuarto más pobre")
guarda("sin_desacople_total", cu("sin desacople"), "países sin desacople y con dato de ingreso")
guarda("sin_desacople_cuarto_pobre", cu("sin desacople", 1), "de ellos, en el cuarto más pobre")
guarda("co2_pc_cuarto_pobre", median(pa$co2_pc_2022[pa$q_ing %in% 1]), "CO2 per cápita mediano, cuarto más pobre")
guarda("co2_pc_cuarto_rico", median(pa$co2_pc_2022[pa$q_ing %in% 4]), "CO2 per cápita mediano, cuarto más rico")

# 5. México y los países con ingreso entre 0.74 y 1.35 veces el suyo (diferencia log < 0.3)
mx <- pa[pa$iso3c == "MEX", ]
par <- pa |> filter(abs(log_pib_pc_ppa - mx$log_pib_pc_ppa) < 0.3, iso3c != "MEX")
guarda("pares_mexico", nrow(par), "países con ingreso entre 0.74 y 1.35 veces el de México")
guarda("pares_mexico_reducen_mas", sum(par$dlog_intensidad < mx$dlog_intensidad),
       "de ellos, los que redujeron más su intensidad de carbono")

# 6. Salud con el promedio 2000-2022 en vez de 2020-2022
panel <- readRDS("data/processed/panel.rds")
ev00 <- panel |> filter(between(year, 2000, 2022)) |> group_by(iso3c) |>
  summarise(ev00 = if (all(is.na(esperanza_vida))) NA_real_ else mean(esperanza_vida, na.rm = TRUE)) |>
  right_join(pa, by = "iso3c")
guarda("rho_ev_2000_2022_intensidad", sp(ev00$ev00, ev00$dlog_intensidad),
       "Spearman de la esperanza de vida 2000-2022 con el cambio en intensidad")

# 7. Diferencia de la elasticidad agrupada con y sin 2020, remuestreando los mismos países
d <- panel |> filter(between(year, 2001, 2022), is.finite(crec_co2), is.finite(crec_pib))
sumas <- \(z) z |> group_by(iso3c) |>
  summarise(n = n(), sx = sum(crec_pib), sy = sum(crec_co2), sxx = sum(crec_pib^2),
            sxy = sum(crec_pib * crec_co2), .groups = "drop")
s1 <- sumas(d); s2 <- sumas(filter(d, year != 2020))
stopifnot(identical(s1$iso3c, s2$iso3c))
pool <- \(s, i) { N <- sum(s$n[i]); (sum(s$sxy[i]) - sum(s$sx[i]) * sum(s$sy[i]) / N) /
                  (sum(s$sxx[i]) - sum(s$sx[i])^2 / N) }
todo <- seq_len(nrow(s1))
dif <- replicate(B, { i <- sample.int(nrow(s1), replace = TRUE); pool(s1, i) - pool(s2, i) })
guarda("dif_2020", pool(s1, todo) - pool(s2, todo), "elasticidad agrupada con 2020 menos sin 2020")
guarda("dif_2020_ee", sd(dif), "error estándar bootstrap de la diferencia")
guarda("dif_2020_ic_inf", quantile(dif, .025, names = FALSE), "IC 95% de la diferencia, extremo inferior")
guarda("dif_2020_ic_sup", quantile(dif, .975, names = FALSE), "IC 95% de la diferencia, extremo superior")

cifras <- bind_rows(cifras)
write_csv(cifras, "output/tables/cifras_informe.csv")
print(cifras, n = 40, width = 200)
