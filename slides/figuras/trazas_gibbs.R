suppressPackageStartupMessages(library(tidyverse))
source("R/funciones.R")
set.seed(1105)
d <- read_csv("output/tables/elasticidad_paises.csv", show_col_types = FALSE) |>
  filter(caso == "todos", is.finite(beta), is.finite(ee), ee > 0)
mv <- mv_normal(d$beta, d$ee)
inicios <- list(c(mu = 0, tau = 0.1), c(mu = 1.5, tau = 1), c(mu = -0.5, tau = 0.5), c(mu = 0.7, tau = 2))
cad <- map(inicios, \(ini) gibbs_normal(d$beta, d$ee, 6000, 1000, ini))
mu_s <- unlist(map(cad, "mu")); tau_s <- unlist(map(cad, "tau"))
cat(sprintf("mu %.4f tau %.4f n %d\n", mean(mu_s), mean(tau_s), length(mu_s)))
tema <- theme_minimal(base_size = 18) + theme(legend.position = "top", legend.margin = margin(0,0,0,0), legend.box.spacing = unit(2, "pt"), panel.grid.minor = element_blank(), strip.text = element_text(size = 22, face = "bold"))
tr <- map_dfr(seq_along(cad), \(i) tibble(it = seq_along(cad[[i]]$mu), cadena = factor(i),
                                          mu = cad[[i]]$mu, tau = cad[[i]]$tau)) |>
  pivot_longer(c(mu, tau), names_to = "parametro", values_to = "valor")
p <- ggplot(tr, aes(it, valor, color = cadena)) + geom_line(linewidth = .15, alpha = .5) +
  facet_wrap(~parametro, scales = "free_y", labeller = label_parsed) + scale_y_continuous(n.breaks = 4) + scale_x_continuous(breaks = c(0, 2500, 5000)) +
  scale_color_manual(values = c("#0072B2", "#D55E00", "#009E73", "#CC79A7")) +
  guides(color = guide_legend(override.aes = list(linewidth = 1.5, alpha = 1))) +
  labs(x = "Iteración (después del calentamiento)", y = NULL, color = "Cadena") + tema
ggsave("output/figures/trazas_gibbs.png", p, width = 7, height = 3.2, dpi = 200)
