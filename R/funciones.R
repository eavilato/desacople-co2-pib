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

# Muestreador de Gibbs para el modelo jerárquico de dos etapas:
#   b_hat_i ~ Normal(beta_i, se_i^2)         (se_i conocido, de MCO)
#   beta_i  ~ Normal(z_i' gamma, tau^2)      (z_i incluye el intercepto)
#   gamma   ~ Normal(0, sd_gamma^2 I)        (prior normal difusa)
#   tau     ~ half-Cauchy(0, escala_tau)     (prior débil; expansión de parámetros:
#                                             tau2 | a ~ IG(1/2*(n+1), SS/2 + 1/a),
#                                             a | tau2 ~ IG(1, 1/tau2 + 1/escala^2))
# `Z` es la matriz n x p (primera columna de unos para el intercepto).
# Devuelve una lista con arreglos de iteraciones: gamma (iter x p), tau2, beta (iter x n).
gibbs_jerarquico <- function(b_hat, se, Z = matrix(1, length(b_hat), 1),
                             n_iter = 6000, burn = 1000, sd_gamma = 100,
                             escala_tau = 1, semilla = NULL, disperso = FALSE) {
  # semilla = NULL no toca el generador (para simulaciones con una semilla global)
  if (!is.null(semilla)) set.seed(semilla)
  n <- length(b_hat); p <- ncol(Z)
  v <- se^2
  gam <- solve(crossprod(Z), crossprod(Z, b_hat)) |> drop()
  tau2 <- var(b_hat - drop(Z %*% gam)); a <- 1
  beta <- b_hat
  # disperso = TRUE: inicios dispersos alrededor de MCO (para que R-hat compare cadenas que
  # arrancan en puntos distintos): gamma +/- 0.5, tau2 multiplicado por un factor lognormal
  # y beta_i con ruido del tamaño de su error estándar.
  if (disperso) {
    gam <- gam + rnorm(p, 0, 0.5)
    tau2 <- tau2 * exp(rnorm(1, 0, 1))
    beta <- b_hat + rnorm(n, 0, se)
  }
  K <- n_iter - burn
  out_g <- matrix(NA_real_, K, p, dimnames = list(NULL, colnames(Z)))
  out_t <- numeric(K); out_b <- matrix(NA_real_, K, n)
  rinvgamma <- function(shape, rate) 1 / rgamma(1, shape = shape, rate = rate)
  for (it in seq_len(n_iter)) {
    mu <- drop(Z %*% gam)
    # beta_i | resto
    prec <- 1 / v + 1 / tau2
    beta <- rnorm(n, (b_hat / v + mu / tau2) / prec, sqrt(1 / prec))
    # gamma | resto
    P <- crossprod(Z) / tau2 + diag(1 / sd_gamma^2, p)
    Sig <- solve(P)
    gam <- drop(Sig %*% crossprod(Z, beta) / tau2) + drop(base::t(chol(Sig)) %*% rnorm(p))
    # tau2 y variable auxiliar a
    SS <- sum((beta - drop(Z %*% gam))^2)
    tau2 <- rinvgamma((n + 1) / 2, SS / 2 + 1 / a)
    a <- rinvgamma(1, 1 / tau2 + 1 / escala_tau^2)
    if (it > burn) {
      k <- it - burn
      out_g[k, ] <- gam; out_t[k] <- tau2; out_b[k, ] <- beta
    }
  }
  list(gamma = out_g, tau2 = out_t, beta = out_b)
}
