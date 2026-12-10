# Análisis univariado y desacople en niveles.
# Entrada: data/processed/panel.rds, output/tables/paises.csv.
# Salida: output/tables/descriptivas.csv, desacople_niveles.csv,
# output/figures/fig1_histogramas.png, fig2_desacople.png

suppressPackageStartupMessages(library(tidyverse))
dir.create("output/figures", showWarnings = FALSE, recursive = TRUE)
panel <- readRDS("data/processed/panel.rds")
paises <- read_csv("output/tables/paises.csv", show_col_types = FALSE)
# Las figuras se guardan al tamaño en que se imprimen en el informe (pulgadas), con letra de
# 9 pt, para que el texto se lea igual que el cuerpo. CO2 se escribe con subíndice (plotmath).
tema <- theme_minimal(base_size = 10) + theme(axis.text = element_text(size = 9))

# 1. Tabla de variables con medidas descriptivas ---------------------------------------
vars <- c(co2_2022 = "CO₂ total 2022 (Mt)",
          co2_pc_2022 = "CO₂ per cápita 2022 (t)",
          pib_pc_ppa = "PIB per cápita PPA (USD 2021, prom. 2000-22)",
          capital_humano = "Capital humano, PWT (índice 1-4, prom. 2000-22)",
          fosil_pct = "Fósiles en la energía primaria (%, prom. 2000-22)",
          esperanza_vida = "Esperanza de vida (años, 2020-22)",
          mortalidad_5 = "Mortalidad de menores de 5 (por mil, 2020-22)",
          idh = "IDH (0-1, 2020-22)",
          cantril = "Escalera de Cantril (0-10, 2015-22)",
          dlog_pib = "Cambio log del PIB, 2000-22",
          dlog_co2 = "Cambio log del CO₂, 2000-22")
desc <- paises |> select(all_of(names(vars))) |>
  pivot_longer(everything(), names_to = "v") |> group_by(v) |>
  summarise(n = sum(is.finite(value)), media = mean(value, na.rm = TRUE),
            sd = sd(value, na.rm = TRUE), min = min(value, na.rm = TRUE),
            q1 = quantile(value, .25, na.rm = TRUE), mediana = median(value, na.rm = TRUE),
            q3 = quantile(value, .75, na.rm = TRUE), max = max(value, na.rm = TRUE)) |>
  mutate(variable = vars[v], .before = 1) |> arrange(match(v, names(vars)))
write_csv(desc, "output/tables/descriptivas.csv")
print(desc, width = 200)

# Figura 1: histogramas (CO2 y PIB per cápita en escala logarítmica por su asimetría).
# Las etiquetas de los paneles son expresiones plotmath y el orden de los paneles es fijo.
paneles <- c(co2_pc_2022 = 'CO[2]~"per cápita 2022 (t, log"[10]*")"',
             pib_pc_ppa = '"PIB per cápita PPA (USD, log"[10]*")"',
             capital_humano = '"Capital humano (PWT)"',
             fosil_pct = '"Fósiles en la energía (%)"',
             esperanza_vida = '"Esperanza de vida 2020-22 (años)"',
             cantril = '"Escalera de Cantril (0-10)"')
h <- paises |> select(all_of(names(paneles))) |>
  pivot_longer(everything()) |> filter(is.finite(value)) |>
  mutate(value = ifelse(name %in% c("co2_pc_2022", "pib_pc_ppa"), log10(value), value),
         name = factor(paneles[name], levels = paneles))
p <- ggplot(h, aes(value)) +
  geom_histogram(bins = 25, fill = "grey55", color = "white") +
  facet_wrap(~name, scales = "free", ncol = 3, labeller = label_parsed) +
  labs(x = NULL, y = "Número de países") + tema
ggsave("output/figures/fig1_histogramas.png", p, width = 6.3, height = 2.7, dpi = 300)

# 2. Desacople en niveles: base y tres variantes de sensibilidad ----------------------------
clasificar <- function(dlog_co2, dlog_pib) {
  case_when(dlog_pib <= 0 ~ "PIB no crece", dlog_co2 < 0 ~ "absoluto",
            dlog_co2 < dlog_pib ~ "relativo", TRUE ~ "sin desacople")
}
niveles <- function(variable, fin, nombre) {
  panel |> filter(year %in% c(2000, fin)) |> group_by(iso3c) |>
    summarise(dlog_co2 = log(.data[[variable]][year == fin] / .data[[variable]][year == 2000]),
              dlog_pib = log(pib[year == fin] / pib[year == 2000]), .groups = "drop") |>
    filter(is.finite(dlog_co2), is.finite(dlog_pib)) |>
    mutate(variante = nombre, clase = clasificar(dlog_co2, dlog_pib))
}
niv <- bind_rows(niveles("co2", 2022, "base"),
                 niveles("co2", 2019, "hasta_2019"),
                 niveles("co2_consumo", 2022, "consumo"))
# Para comparar territorial y consumo con los mismos países: territorial en la submuestra
# con CO2 de consumo.
con_consumo <- niv$iso3c[niv$variante == "consumo"]
niv <- bind_rows(niv, niveles("co2", 2022, "base_mismos_consumo") |> filter(iso3c %in% con_consumo))
resumen <- niv |> count(variante, clase) |> group_by(variante) |>
  mutate(total = sum(n), pct = 100 * n / total) |> ungroup()
write_csv(resumen, "output/tables/desacople_niveles.csv")
print(resumen)

# Figura 2: cambio acumulado del CO2 contra el del PIB
orden <- c("absoluto", "relativo", "sin desacople", "PIB no crece")
dest <- c("USA", "CHN", "IND", "MEX", "DEU", "BRA", "GBR", "IDN", "JPN")
etiquetas <- if (requireNamespace("ggrepel", quietly = TRUE)) {
  # halo blanco y más separación para que IND, IDN, MEX y BRA no se enciman
  ggrepel::geom_text_repel(data = filter(paises, iso3c %in% dest), aes(label = iso3c),
                           color = "black", size = 3.1, fontface = "bold", min.segment.length = 0,
                           bg.color = "white", bg.r = .15, box.padding = .5, point.padding = .2,
                           force = 3, max.overlaps = Inf,
                           segment.color = "grey30", segment.size = .3, seed = 1)
} else {
  geom_text(data = filter(paises, iso3c %in% dest), aes(label = iso3c),
            color = "black", size = 3.1, vjust = -.7, check_overlap = TRUE)
}
p <- ggplot(mutate(paises, clase = factor(clase, levels = orden)), aes(dlog_pib, dlog_co2)) +
  geom_abline(slope = 1, intercept = 0, linetype = 2, color = "grey50") +
  geom_hline(yintercept = 0, color = "grey70") +
  geom_point(aes(color = clase, shape = clase), alpha = .75, size = 1.3) +
  etiquetas +
  # paleta Okabe-Ito (apta para daltónicos) y forma distinta por clase
  scale_color_manual(values = c(absoluto = "#0072B2", relativo = "#56B4E9",
                                `sin desacople` = "#D55E00", `PIB no crece` = "grey50"),
                     breaks = orden) +
  scale_shape_manual(values = c(absoluto = 16, relativo = 17, `sin desacople` = 15, `PIB no crece` = 4),
                     breaks = orden) +
  labs(x = "Cambio log del PIB, 2000-2022",   # el periodo del eje vertical va en el pie de figura
       y = expression("Cambio log del " * CO[2]), color = NULL, shape = NULL) +
  tema + theme(legend.position = "bottom", legend.margin = margin(0, 0, 0, 0),
               legend.text = element_text(size = 9), legend.key.size = unit(9, "pt")) +
  guides(color = guide_legend(nrow = 2, override.aes = list(size = 2)))
# Se guarda al ancho en que se imprime (3.3 in en el informe), así la letra sale en 8-9 pt
ggsave("output/figures/fig2_desacople.png", p, width = 3.3, height = 2.5, dpi = 300)
