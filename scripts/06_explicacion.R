# Explicación de beta_i entre países: modelo jerárquico con las covariables H1 a H5
# fijadas en docs/hipotesis.md (no cambiar sin actualizar ese documento), contraste
# REML con Holm, cuatro comprobaciones de robustez, extras exploratorios, permutación
# por grupos, México y la pregunta aparte de desacople y bienestar.
# Evidencia correlacional entre países.
# Entrada: data/processed/panel.rds, output/tables/covariables_pais.csv. Salida: output/.

library(tidyverse)
