# Signos esperados (pruebas exploratorias)

Los signos esperados vienen de la propuesta del 27-28 de noviembre. Este documento reemplaza al plan de hipótesis H1-H5 del 28 de noviembre (otras covariables y métodos fuera del temario), que se descartó el 8 de diciembre al rehacer el proyecto. El 28 de noviembre, antes de las pruebas, un cribado de 38 variables contra las elasticidades MCO por país (`output/tables/cribado_covariables.csv` en el commit f1b2eb8) ya había correlacionado con la elasticidad cinco de las seis variables (todas menos la escalera de Cantril; la de fósiles, con signo contrario; el cambio en intensidad no se cribó), así que las 12 pruebas son **exploratorias** y sus valores p no se ajustan por multiplicidad. Se reportan todas, sean o no distintas de cero. Son asociaciones entre países, no efectos causales.

Dos medidas de desacople por país: la **elasticidad** β (media posterior del modelo de dos niveles) y el **cambio en la intensidad de carbono** (cambio log del CO₂ menos cambio log del PIB, 2000-2022; más negativo, más desacople).

| Variable | Signo esperado con β | Signo esperado con el cambio en intensidad |
|---|---|---|
| Ingreso (log PIB per cápita PPA) | negativo | negativo |
| Educación (capital humano, PWT) | negativo | negativo |
| Mezcla fósil (% de la energía primaria, EIA) | positivo | positivo |
| Esperanza de vida, IDH, escalera de Cantril | negativo | negativo |

Método: correlación de Spearman, valor p por permutación (10 000) e intervalo bootstrap de percentiles (2 000 remuestras de países).
