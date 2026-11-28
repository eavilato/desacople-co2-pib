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
