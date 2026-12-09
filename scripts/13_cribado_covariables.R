# Cribado de 38 covariables candidatas contra la elasticidad MCO por país (Apéndice E).
# Es el paso que se hizo ANTES de fijar H1 a H5 en docs/hipotesis.md (28-29 nov 2026); este
# script lo reproduce para que la tabla del apéndice salga del código del repositorio.
# Para cada candidata: correlación con beta_i, meta-regresión REML con la variable
# estandarizada (pendiente, z y reducción de tau^2) y lo mismo controlando por el ingreso.
# Entrada: data/processed/panel.rds (script 01) y data/raw/cribado-wdi.csv (se descarga
# aquí si no existe: nueve series de la réplica open-numbers de los WDI que solo usa el cribado).
# Salida: output/tables/cribado_covariables.csv
# Nota: usa el panel ya limpio, así que la esperanza de vida, la mortalidad y el IDH de
# República Centroafricana quedan fuera (script 01); por eso esas tres filas pueden diferir
# en el último decimal del cribado original.

suppressPackageStartupMessages(library(tidyverse))

# 1. Series extra de los WDI (réplica open-numbers, misma fuente que extras-bienestar.csv) --
f_extra <- "data/raw/cribado-wdi.csv"
if (!file.exists(f_extra)) {
  wdi <- "https://raw.githubusercontent.com/open-numbers/ddf--open_numbers--world_development_indicators/master/datapoints/ddf--datapoints--%s--by--geo--time.csv"
  ids <- c("eg_elc_rnew_zs", "sp_pop_65up_to_zs", "en_pop_dnst", "eg_cft_accs_zs", "sh_xpd_chex_pc_cd",
           "si_pov_gini", "en_ghg_ch4_mt_ce_ar5", "en_ghg_all_mt_ce_ar5", "ag_lnd_frst_zs")
  map(ids, function(id) {
    d <- read_csv(sprintf(wdi, id), show_col_types = FALSE)
    tibble(iso3c = toupper(d$geo), serie = id, year = as.integer(d$time), value = d[[id]])
  }) |> bind_rows() |> filter(between(year, 2000, 2022), !is.na(value)) |> write_csv(f_extra)
}
extra <- read_csv(f_extra, show_col_types = FALSE) |> pivot_wider(names_from = serie, values_from = value)

# Como en el cribado original, el panel completo (2000-2024): las candidatas que no son
# cambios 2000-02 a 2020-22 promedian todos los años disponibles.
p <- readRDS("data/processed/panel.rds") |> filter(muestra_164)
pp <- p |> left_join(extra, by = c("iso3c", "year"))

# 2. Elasticidad MCO y su error estándar por país (caso base) ---------------------------
bt <- p |> filter(between(year, 2001, 2022), is.finite(crec_co2), is.finite(crec_pib)) |>
  group_by(iso3c) |> group_modify(\(d, k) {
    m <- summary(lm(crec_co2 ~ crec_pib, data = d))$coefficients
    tibble(b = m[2, 1], se = m[2, 2])
  }) |> ungroup()

# 3. Candidatas: una fila por país ------------------------------------------------------
prom <- function(x) mean(x, na.rm = TRUE)
ini_fin <- function(d, v) { # cambio entre el promedio 2000-02 y el de 2020-22
  a <- d |> filter(year <= 2002) |> summarise(a = prom(.data[[v]]), .by = iso3c)
  b <- d |> filter(year >= 2020) |> summarise(b = prom(.data[[v]]), .by = iso3c)
  inner_join(a, b, by = "iso3c") |> transmute(iso3c, x = b - a)
}
cand <- list(
  "Proporción de fósiles (EIA)"      = \(d) summarise(d, x = prom(fosil_pct_eia), .by = iso3c),
  "Proporción de carbón (EIA)"       = \(d) summarise(d, x = prom(carbon_pct_eia), .by = iso3c),
  "Cambio en fósiles 2000-2022 (EIA)" = \(d) ini_fin(d, "fosil_pct_eia"),
  "Renovables en electricidad"       = \(d) summarise(d, x = prom(eg_elc_rnew_zs), .by = iso3c),
  "Electricidad fósil"               = \(d) summarise(d, x = prom(fosil_elec_pct), .by = iso3c),
  "Exportador neto de energía (prod/cons)" = \(d) summarise(d, x = log(prom(exportador_energia)), .by = iso3c),
  "Importaciones netas de energía"   = \(d) summarise(d, x = prom(importaciones_energia_pct), .by = iso3c),
  "Intensidad energética (log)"      = \(d) summarise(d, x = log(prom(intensidad_energia)), .by = iso3c),
  "PIB per cápita PPA (log)"         = \(d) summarise(d, x = log(prom(pib_pc_ppa)), .by = iso3c),
  "Crecimiento medio del PIB"        = \(d) summarise(d, x = prom(crec_pib), .by = iso3c),
  "Volatilidad del PIB (desv. est.)" = \(d) summarise(d, x = sd(crec_pib, na.rm = TRUE), .by = iso3c),
  "Industria % PIB"                  = \(d) summarise(d, x = prom(industria_pct), .by = iso3c),
  "Manufactura % PIB"                = \(d) summarise(d, x = prom(manufactura_pct), .by = iso3c),
  "Servicios % PIB"                  = \(d) summarise(d, x = prom(servicios_pct), .by = iso3c),
  "Rentas de recursos % PIB"         = \(d) summarise(d, x = prom(rentas_recursos_pct), .by = iso3c),
  "Comercio % PIB"                   = \(d) summarise(d, x = prom(comercio_pct), .by = iso3c),
  "Brecha CO2 consumo/territorial"   = \(d) summarise(d, x = log(prom(co2_consumo) / prom(co2_gcb)), .by = iso3c),
  "Urbanización"                     = \(d) summarise(d, x = prom(urbano_pct), .by = iso3c),
  "Crecimiento de la población"      = \(d) summarise(d, x = prom(crec_pob), .by = iso3c),
  "Población de 65 y más"            = \(d) summarise(d, x = prom(sp_pop_65up_to_zs), .by = iso3c),
  "Densidad de población (log)"      = \(d) summarise(d, x = log(prom(en_pop_dnst)), .by = iso3c),
  "Efectividad del gobierno (WGI)"   = \(d) summarise(d, x = prom(gob_efectividad), .by = iso3c),
  "Democracia liberal (V-Dem)"       = \(d) summarise(d, x = prom(democracia_liberal), .by = iso3c),
  "Precio al carbono (sí en 2022)"   = \(d) d |> filter(year == 2022) |> transmute(iso3c, x = as.numeric(precio_carbono > 0)),
  "Subsidios fósiles % PIB"          = \(d) summarise(d, x = prom(subsidios_fosiles_pct), .by = iso3c),
  "Capital humano (PWT)"             = \(d) summarise(d, x = prom(capital_humano), .by = iso3c),
  "IDH"                              = \(d) summarise(d, x = prom(idh), .by = iso3c),
  "Esperanza de vida"                = \(d) summarise(d, x = prom(esperanza_vida), .by = iso3c),
  "Mortalidad infantil <5 (log)"     = \(d) summarise(d, x = log(prom(mortalidad_menores5)), .by = iso3c),
  "Acceso a cocina limpia"           = \(d) summarise(d, x = prom(eg_cft_accs_zs), .by = iso3c),
  "Gasto en salud per cápita (log)"  = \(d) summarise(d, x = log(prom(sh_xpd_chex_pc_cd)), .by = iso3c),
  "Gini (promedio disponible)"       = \(d) summarise(d, x = prom(si_pov_gini), .by = iso3c),
  "PM2.5 (log)"                      = \(d) summarise(d, x = log(prom(pm25)), .by = iso3c),
  "Cambio en PM2.5 2000-2022"        = \(d) ini_fin(d, "pm25"),
  "Metano en GEI totales"            = \(d) summarise(d, x = prom(en_ghg_ch4_mt_ce_ar5 / en_ghg_all_mt_ce_ar5), .by = iso3c),
  "Cambio en bosque 2000-2022"       = \(d) ini_fin(d, "ag_lnd_frst_zs"),
  "Variabilidad de temperatura"      = \(d) summarise(d, x = sd(anomalia_temp, na.rm = TRUE), .by = iso3c),
  "Correlación CO2-temperatura"      = \(d) d |> filter(is.finite(crec_co2), is.finite(anomalia_temp)) |>
                                          summarise(x = cor(crec_co2, anomalia_temp), .by = iso3c)
)

# 4. Meta-regresión REML: b_i = X g + u_i + e_i, Var = tau2 + se_i^2 ----------------------
reml <- function(y, s2, X) {
  nll <- function(t2) {
    v <- t2 + s2; W <- diag(1 / v); XtW <- base::t(X) %*% W
    A <- XtW %*% X; g <- solve(A, XtW %*% y); r <- y - X %*% g
    0.5 * (sum(log(v)) + as.numeric(determinant(A)$modulus) + sum(r^2 / v))
  }
  t2 <- optimize(nll, c(0, 4))$minimum
  v <- t2 + s2; W <- diag(1 / v); A <- base::t(X) %*% W %*% X; g <- solve(A, base::t(X) %*% W %*% y)
  list(t2 = t2, g = g, se = sqrt(diag(solve(A))))
}
estd <- \(x) (x - mean(x)) / sd(x)
ingreso <- cand[["PIB per cápita PPA (log)"]](pp) |> rename(lg = x)

res <- imap(cand, function(f, nm) {
  d <- inner_join(bt, f(pp) |> filter(is.finite(x)), by = "iso3c")
  m0 <- reml(d$b, d$se^2, matrix(1, nrow(d)))
  m1 <- reml(d$b, d$se^2, cbind(1, estd(d$x)))
  d2 <- inner_join(d, ingreso, by = "iso3c") |> filter(is.finite(lg))
  mi <- reml(d2$b, d2$se^2, cbind(1, estd(d2$lg)))
  mb <- if (nm == "PIB per cápita PPA (log)") list(g = c(NA, NA, NA), se = c(1, 1, 1), t2 = mi$t2) else
    reml(d2$b, d2$se^2, cbind(1, estd(d2$lg), estd(d2$x)))
  tibble(variable = nm, paises = nrow(d), cor = cor(d$b, d$x),
         pend_sd = m1$g[2], z = m1$g[2] / m1$se[2],
         red_tau2 = 100 * (1 - m1$t2 / m0$t2),
         z_con_ingreso = mb$g[3] / mb$se[3],
         red_tau2_extra = 100 * (1 - mb$t2 / mi$t2), tau0 = sqrt(m0$t2))
}) |> bind_rows() |> arrange(desc(abs(z)))

write_csv(res, "output/tables/cribado_covariables.csv")
print(res |> mutate(across(where(is.double), \(v) round(v, 2))), n = 40, width = 200)
