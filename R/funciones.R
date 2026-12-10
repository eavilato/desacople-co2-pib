# Funciones del proyecto. Todo lo que hay aquí son métodos del curso: estimadores por
# sustitución (plug-in), bootstrap, pruebas de permutación, máxima verosimilitud y
# muestreo de Gibbs.

# Porcentaje con denominador cero o ausente -> NA
pct_seguro <- function(num, den) ifelse(is.finite(den) & den > 0, 100 * num / den, NA_real_)

# Tasa de crecimiento como diferencia de logaritmos respecto al año anterior.
# Devuelve NA si falta el año anterior o algún valor no es positivo.
dif_log <- function(x, year) {
  x <- ifelse(is.finite(x) & x > 0, x, NA_real_)
  out <- log(x) - log(dplyr::lag(x))
  ifelse(year - dplyr::lag(year) == 1, out, NA_real_)
}

# Elasticidad CO2-PIB: pendiente de mínimos cuadrados de y sobre x, cov(x, y) / var(x).
# Es el estimador por sustitución de la pendiente; su incertidumbre se mide con bootstrap.
pendiente <- function(x, y) sum((x - mean(x)) * (y - mean(y))) / sum((x - mean(x))^2)

# Bootstrap no paramétrico de la pendiente de un país: remuestrea años con reemplazo.
# Devuelve el estimado, el error estándar bootstrap y el intervalo de percentiles al 95%.
bootstrap_pendiente <- function(x, y, B = 2000) {
  n <- length(x)
  reps <- replicate(B, { i <- sample.int(n, n, replace = TRUE); pendiente(x[i], y[i]) })
  reps <- reps[is.finite(reps)]   # una remuestra con x constante no define pendiente
  c(beta = pendiente(x, y), ee = sd(reps),
    ic_inf = unname(quantile(reps, .025)), ic_sup = unname(quantile(reps, .975)))
}

# Bootstrap por bloques móviles de la pendiente de un país (Künsch, 1989). Es el mismo
# bootstrap de arriba, pero la unidad que se remuestrea es un bloque de l años consecutivos:
# se eligen con reemplazo ceiling(n/l) bloques entre los n - l + 1 posibles, se pegan y se
# recorta a n años. Así cada remuestra conserva la dependencia entre años vecinos.
# Con l = 1 es exactamente el bootstrap de años independientes.
bootstrap_pendiente_bloques <- function(x, y, l = 3, B = 2000) {
  n <- length(x); k <- ceiling(n / l); inicios <- seq_len(n - l + 1)
  # Fila b = remuestra b: inicio de cada bloque, repetido l veces, más 0, 1, ..., l - 1
  S <- matrix(inicios[sample.int(length(inicios), B * k, replace = TRUE)], B, k)
  I <- (S[, rep(seq_len(k), each = l), drop = FALSE] +
          matrix(rep(0:(l - 1), k), B, k * l, byrow = TRUE))[, seq_len(n), drop = FALSE]
  X <- matrix(x[I], B); Y <- matrix(y[I], B)
  X <- X - rowMeans(X); Y <- Y - rowMeans(Y)
  reps <- rowSums(X * Y) / rowSums(X^2)   # pendiente() de cada remuestra, todas a la vez
  reps <- reps[is.finite(reps)]
  c(beta = pendiente(x, y), ee = sd(reps),
    ic_inf = unname(quantile(reps, .025)), ic_sup = unname(quantile(reps, .975)))
}

# Autocorrelación de orden h de una serie (estimador por sustitución, como acf() de R).
autocor <- function(e, h = 1) {
  e <- e - mean(e); n <- length(e)
  sum(e[(1 + h):n] * e[1:(n - h)]) / sum(e^2)
}

# Correlación de Spearman con prueba de permutación (bilateral) e intervalo bootstrap.
# p = (1 + #{|rho*| >= |rho|}) / (B + 1), donde rho* se calcula con y permutada al azar.
cor_permutacion <- function(x, y, B_perm = 10000, B_boot = 2000) {
  ok <- is.finite(x) & is.finite(y); x <- x[ok]; y <- y[ok]; n <- length(x)
  r <- cor(x, y, method = "spearman")
  nula <- replicate(B_perm, cor(x, sample(y), method = "spearman"))
  boot <- replicate(B_boot, { i <- sample.int(n, n, replace = TRUE); cor(x[i], y[i], method = "spearman") })
  tibble::tibble(n = n, rho = r, p_perm = (1 + sum(abs(nula) >= abs(r))) / (B_perm + 1),
                 ic_inf = unname(quantile(boot, .025, na.rm = TRUE)),
                 ic_sup = unname(quantile(boot, .975, na.rm = TRUE)))
}

# Máxima verosimilitud del modelo normal de dos niveles (Wasserman, ejemplo 24.11):
#   b_i | beta_i ~ N(beta_i, s_i^2),  beta_i ~ N(mu, tau^2)  =>  b_i ~ N(mu, s_i^2 + tau^2).
# Se maximiza la log-verosimilitud de (mu, log tau) con optim().
mv_normal <- function(b, s) {
  nll <- function(th) -sum(dnorm(b, th[1], sqrt(s^2 + exp(th[2])^2), log = TRUE))
  th <- optim(c(median(b), log(sd(b))), nll)$par
  c(mu = th[1], tau = exp(th[2]))
}

# Muestreador de Gibbs del mismo modelo (Wasserman, ejemplo 24.11), con s_i conocidos
# (aquí, los errores estándar bootstrap) y prior plana para mu y para tau.
# Las condicionales completas son:
#   beta_i | resto ~ N( (b_i/s_i^2 + mu/tau^2) / (1/s_i^2 + 1/tau^2),  1 / (1/s_i^2 + 1/tau^2) )
#   mu     | resto ~ N( promedio de beta_i,  tau^2 / k )
#   tau^2  | resto ~ Gamma-inversa( (k - 1)/2,  sum((beta_i - mu)^2) / 2 )
# Wasserman fija tau = 1; aquí tau se estima con la tercera condicional.
# Devuelve las iteraciones después del calentamiento: mu, tau y la matriz de beta_i.
gibbs_normal <- function(b, s, n_iter = 6000, calentamiento = 1000, inicio = NULL) {
  k <- length(b)
  mu <- if (is.null(inicio)) mean(b) else inicio[["mu"]]
  tau2 <- if (is.null(inicio)) var(b) else inicio[["tau"]]^2
  K <- n_iter - calentamiento
  out_mu <- numeric(K); out_tau <- numeric(K); out_beta <- matrix(NA_real_, K, k)
  for (it in seq_len(n_iter)) {
    prec <- 1 / s^2 + 1 / tau2
    beta <- rnorm(k, (b / s^2 + mu / tau2) / prec, sqrt(1 / prec))
    mu <- rnorm(1, mean(beta), sqrt(tau2 / k))
    tau2 <- 1 / rgamma(1, shape = (k - 1) / 2, rate = sum((beta - mu)^2) / 2)
    if (it > calentamiento) {
      j <- it - calentamiento
      out_mu[j] <- mu; out_tau[j] <- sqrt(tau2); out_beta[j, ] <- beta
    }
  }
  list(mu = out_mu, tau = out_tau, beta = out_beta)
}
