# Análisis univariado y desacople en niveles.
# Entrada: data/processed/panel.rds, output/tables/paises.csv.
# Salida: output/tables/descriptivas.csv, desacople_niveles.csv,
# output/figures/fig1_histogramas.png, fig2_desacople.png

suppressPackageStartupMessages(library(tidyverse))
dir.create("output/figures", showWarnings = FALSE, recursive = TRUE)
panel <- readRDS("data/processed/panel.rds")
paises <- read_csv("output/tables/paises.csv", show_col_types = FALSE)
tema <- theme_minimal(base_size = 12)

# 1. Tabla de variables con medidas descriptivas ---------------------------------------
vars <- c(co2_2022 = "CO2 total 2022 (Mt)",
          co2_pc_2022 = "CO2 per cápita 2022 (t)",
          pib_pc_ppa = "PIB per cápita PPA (USD 2021, prom. 2000-22)",
          capital_humano = "Capital humano, PWT (índice 1-4, prom. 2000-22)",
          fosil_pct = "Fósiles en la energía primaria (%, prom. 2000-22)",
          esperanza_vida = "Esperanza de vida (años, 2020-22)",
          mortalidad_5 = "Mortalidad de menores de 5 (por mil, 2020-22)",
          idh = "IDH (0-1, 2020-22)",
          cantril = "Escalera de Cantril (0-10, 2015-24)",
          dlog_pib = "Cambio log del PIB, 2000-22",
          dlog_co2 = "Cambio log del CO2, 2000-22")
desc <- paises |> select(all_of(names(vars))) |>
  pivot_longer(everything(), names_to = "v") |> group_by(v) |>
  summarise(n = sum(is.finite(value)), media = mean(value, na.rm = TRUE),
            sd = sd(value, na.rm = TRUE), min = min(value, na.rm = TRUE),
            q1 = quantile(value, .25, na.rm = TRUE), mediana = median(value, na.rm = TRUE),
            q3 = quantile(value, .75, na.rm = TRUE), max = max(value, na.rm = TRUE)) |>
  mutate(variable = vars[v], .before = 1) |> arrange(match(v, names(vars)))
write_csv(desc, "output/tables/descriptivas.csv")
print(desc, width = 200)

# Figura 1: histogramas (CO2 y PIB per cápita en escala logarítmica por su asimetría)
h <- paises |>
  transmute(`CO2 per cápita 2022 (t, escala log)` = co2_pc_2022,
            `PIB per cápita PPA (USD, escala log)` = pib_pc_ppa,
            `Capital humano (PWT)` = capital_humano,
            `Fósiles en la energía (%)` = fosil_pct,
            `Esperanza de vida 2020-22 (años)` = esperanza_vida,
            `Escalera de Cantril (0-10)` = cantril) |>
  pivot_longer(everything()) |> filter(is.finite(value)) |>
  mutate(value = ifelse(grepl("escala log", name), log10(value), value))
p <- ggplot(h, aes(value)) +
  geom_histogram(bins = 25, fill = "grey55", color = "white") +
  facet_wrap(~name, scales = "free", ncol = 3) +
  labs(x = "Valor (en las dos primeras, log10)", y = "Número de países") + tema
ggsave("output/figures/fig1_histogramas.png", p, width = 9, height = 5, dpi = 200)

# 2. Desacople en niveles: base y dos variantes de sensibilidad -----------------------------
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
resumen <- niv |> count(variante, clase) |> group_by(variante) |>
  mutate(total = sum(n), pct = 100 * n / total) |> ungroup()
write_csv(resumen, "output/tables/desacople_niveles.csv")
print(resumen)

# Figura 2: cambio acumulado del CO2 contra el del PIB
dest <- c("USA", "CHN", "IND", "MEX", "DEU", "BRA", "GBR", "IDN", "JPN")
p <- ggplot(paises, aes(dlog_pib, dlog_co2, color = clase)) +
  geom_abline(slope = 1, intercept = 0, linetype = 2, color = "grey50") +
  geom_hline(yintercept = 0, color = "grey70") +
  geom_point(alpha = .75, size = 2) +
  geom_text(data = filter(paises, iso3c %in% dest), aes(label = iso3c),
            vjust = -.8, size = 3.2, show.legend = FALSE) +
  scale_color_manual(values = c(absoluto = "#1b7837", relativo = "#7fbf7b",
                                `sin desacople` = "#d6604d", `PIB no crece` = "grey50")) +
  labs(x = "Cambio acumulado del PIB, 2000-2022 (diferencia de logaritmos)",
       y = "Cambio acumulado del CO2 (diferencia de logaritmos)", color = "Desacople") +
  tema + theme(legend.position = "bottom")
ggsave("output/figures/fig2_desacople.png", p, width = 7.5, height = 5.5, dpi = 200)
