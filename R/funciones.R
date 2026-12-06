# Funciones reutilizables (p. ej. gibbs_jerarquico(), bootstrap_por_pais()).

# Porcentaje con denominador cero o ausente -> NA
pct_seguro <- function(num, den) ifelse(is.finite(den) & den > 0, 100 * num / den, NA_real_)

# Tasa de crecimiento como diferencia de logaritmos respecto al año anterior.
# Devuelve NA si falta el año anterior o algún valor no es positivo.
dif_log <- function(x, year) {
  x <- ifelse(is.finite(x) & x > 0, x, NA_real_)
  out <- log(x) - log(dplyr::lag(x))
  ifelse(year - dplyr::lag(year) == 1, out, NA_real_)
}

# MCO por país de y ~ x: devuelve beta, error estándar y número de años.
# `y` y `x` son nombres de columnas de `panel`; `excluir` son años a omitir.
betas_mco <- function(panel, y = "crec_co2", x = "crec_pib", desde = 2001, hasta = 2022,
                      excluir = integer(0), min_anios = 18) {
  panel |>
    dplyr::filter(dplyr::between(year, desde, hasta), !year %in% excluir) |>
    dplyr::select(iso3c, yy = dplyr::all_of(y), xx = dplyr::all_of(x)) |>
    dplyr::filter(is.finite(yy), is.finite(xx)) |>
    dplyr::group_by(iso3c) |>
    dplyr::filter(dplyr::n() >= min_anios) |>
    dplyr::summarise(
      n = dplyr::n(),
      beta = unname(coef(lm(yy ~ xx))[2]),
      se = unname(summary(lm(yy ~ xx))$coefficients[2, 2]),
      .groups = "drop")
}

# Estandariza (media 0, desviación 1) las columnas indicadas.
estandarizar <- function(d, vars) {
  d |> dplyr::mutate(dplyr::across(dplyr::all_of(vars), \(v) as.numeric(scale(v))))
}
