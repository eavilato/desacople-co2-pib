# Años influyentes en la regresión de cada país (distancia de Cook) y diagnóstico de los
# residuos: autocorrelación de orden 1, heterocedasticidad (Breusch-Pagan, versión de
# Koenker: n * R^2 de e^2 sobre el crecimiento del PIB, chi-cuadrada con 1 gl) y razón entre
# el error estándar robusto HC1 y el de MCO (mayor que 1: el de MCO subestima).
# Entrada: data/processed/panel.rds. Salida: output/tables/simpl_influencia.csv
suppressPackageStartupMessages(library(tidyverse))
panel <- readRDS("data/processed/panel.rds") |> filter(muestra_164, between(year, 2001, 2022), is.finite(crec_co2), is.finite(crec_pib))
r <- panel |> arrange(iso3c, year) |> group_by(iso3c) |> group_modify(\(d, k) {
  m <- lm(crec_co2 ~ crec_pib, d)
  e <- resid(m); x <- d$crec_pib; n <- length(e); xc <- x - mean(x)
  se_mco <- summary(m)$coefficients[2, 2]
  se_hc1 <- sqrt(sum(xc^2 * e^2) / sum(xc^2)^2 * n / (n - 2))
  bp <- n * summary(lm(I(e^2) ~ x))$r.squared
  tibble(max_cook = max(cooks.distance(m)), max_cambio_beta = max(abs(dfbeta(m)[, 2])),
         autocor_1 = cor(e[-1], e[-n]), p_bp = pchisq(bp, 1, lower.tail = FALSE), razon_se = se_hc1 / se_mco)
}) |> ungroup()
res <- tibble(paises = nrow(r), cook_mayor_1 = sum(r$max_cook > 1), cook_mayor_4n = sum(r$max_cook > 4 / 22),
              mediana_max_cambio_beta = round(median(r$max_cambio_beta), 3),
              mediana_autocor_1 = round(median(r$autocor_1), 3),
              autocor_abs_mayor_04 = sum(abs(r$autocor_1) > 0.4),
              bp_p_menor_005 = sum(r$p_bp < 0.05),
              mediana_razon_se_hc1 = round(median(r$razon_se), 3),
              razon_se_hc1_mayor_15 = sum(r$razon_se > 1.5))
write_csv(res, "output/tables/simpl_influencia.csv"); print(res, width = 200)
