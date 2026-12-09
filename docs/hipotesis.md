# Hipótesis fijadas antes del análisis

Fijadas antes de calcular las correlaciones del informe. Se reportan todas, sean o no distintas de cero. Son asociaciones entre países, no efectos causales.

Dos medidas de desacople por país: la **elasticidad** β (media posterior del modelo de dos niveles) y el **cambio en la intensidad de carbono** (cambio log del CO2 menos cambio log del PIB, 2000-2022; más negativo, más desacople).

| Variable | Signo esperado con β | Signo esperado con el cambio en intensidad |
|---|---|---|
| Ingreso (log PIB per cápita PPA) | negativo | negativo |
| Educación (capital humano, PWT) | negativo | negativo |
| Mezcla fósil (% de la energía primaria, EIA) | positivo | positivo |
| Esperanza de vida, IDH, escalera de Cantril | negativo | negativo |

Método: correlación de Spearman, valor p por permutación (10 000) e intervalo bootstrap de percentiles (2 000 remuestras de países).
