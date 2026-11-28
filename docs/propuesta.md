---
title: "Propuesta de proyecto: ¿Se desacopla el CO2 del crecimiento económico? Un análisis de panel de países, 2000 a 2022"
author: "Enrique Avila Torres"
date: "27 de noviembre de 2026 (actualizada el 28 de noviembre)"
---

**Curso:** Estadística Aplicada, Maestría en Ciencias Computacionales (MCD). **Modalidad:** individual.

## Motivación

Las emisiones de CO2 provienen sobre todo de quemar petróleo, gas y carbón, y crecen junto con la actividad económica. La transición hacia energías renovables busca romper esa relación, pero no todos los países avanzan igual: en unos las emisiones ya bajan mientras el PIB crece, y en otros siguen subiendo casi al mismo ritmo. Medir esta diferencia con rigor, y no con comparaciones de dos años, ayuda a entender qué países han logrado el desacople y qué papel juega la mezcla energética.

**Pregunta central:** ¿cuánto aumentan las emisiones de CO2 de un país cuando crece su economía, en cuántos países hay desacople y qué lo explica?

## Alcance

- Panel anual de 164 países entre 2000 y 2022 con emisiones de CO2, PIB y población. Para explicar las diferencias, 160 de ellos tienen además la proporción de petróleo, gas y carbón en la energía primaria (EIA) y variables de estructura económica, gobernanza y política climática. Los 79 países con datos del Energy Institute, que suman cerca del 80% de la población mundial, sirven como comprobación.
- Se usan tasas de crecimiento anuales y no niveles, porque comparar niveles que crecen con el tiempo produce relaciones engañosas.
- El análisis es descriptivo y no establece causalidad. No se hacen proyecciones a futuro. México se destaca como caso de estudio.

## Resultados esperados

1. Tabla resumen y análisis univariado de CO2 per cápita, crecimiento del PIB y proporción de fósiles.
2. La elasticidad CO2-PIB de cada país (cuánto crece el CO2 por cada 1% de crecimiento del PIB) y su clasificación en desacople absoluto, relativo o acoplado.
3. Un análisis de qué se asocia con la elasticidad entre países, con cinco hipótesis fijadas de antemano: mezcla energética, rentas de recursos naturales, democracia, peso de los servicios e ingreso.
4. Una comparación descriptiva entre el desacople y la evolución del bienestar (esperanza de vida, mortalidad infantil, IDH).
5. Una evaluación de qué tan confiable es el método, con un estudio de simulación y la comparación entre modelos.
6. Un informe de 4 a 6 páginas con 5 visualizaciones interpretadas, código en R reproducible y una presentación de 20 minutos.

## Actividades

1. **Datos.** Descarga y limpieza del panel, y construcción de tasas de crecimiento.
2. **Análisis exploratorio.** Medidas descriptivas, distribuciones y relaciones entre variables.
3. **Estimación.** Elasticidad por país, elasticidad agrupada con bootstrap y modelo bayesiano jerárquico.
4. **Explicación.** Modelo jerárquico con cinco covariables fijadas de antemano y comparación entre grupos de países. Comparación descriptiva con indicadores de bienestar.
5. **Validación.** Simulación con elasticidades conocidas y análisis de sensibilidad: a excluir 2020, a la fuente del CO2 y del PIB, a extender el periodo a 2024 y a medir el CO2 por consumo en lugar de por producción.
6. **Informe y presentación,** con la interpretación en el contexto económico y de política energética.

## Metodología

- **Estadística descriptiva y exploratoria** (Chihara y Hesterberg, cap. 2 y 9): medidas de resumen, correlación y regresión.
- **Bootstrap por país** (Chihara y Hesterberg, cap. 5; Wasserman, cap. 8): intervalos para la elasticidad agrupada, remuestreando países completos porque las observaciones de un mismo país no son independientes.
- **Modelo bayesiano jerárquico** (Chihara y Hesterberg, cap. 11 y 13; Robert): la elasticidad de cada país se trata como una extracción de una distribución común. Con solo 22 observaciones por país las estimaciones individuales son ruidosas, y este modelo las estabiliza. Se calcula con un muestreador de Gibbs.
- **Pruebas de permutación** (Chihara y Hesterberg, cap. 3): comparación de elasticidades entre grupos, por ejemplo países ricos y emergentes, o con y sin precio al carbono.
- **Estudio de simulación:** se generan datos con elasticidades conocidas para comprobar que el modelo jerárquico reduce el error frente a estimar cada país por separado.
- **Pruebas múltiples:** las hipótesis se fijan antes de estimar el modelo, con corrección de Holm y comprobaciones de robustez del signo.
- **Limitaciones previstas:** el diseño es observacional y compara países entre sí, por lo que los resultados son asociaciones y no efectos causales; 2020 (pandemia) es un año atípico, por lo que se hace un análisis de sensibilidad que lo excluye. Las elasticidades por país cambian según la fuente de datos, por lo que se comparan varias fuentes.

## Fuentes de datos

- **Base:** Our World in Data, *Energy dataset* y *CO2 and Greenhouse Gas Emissions dataset* (github.com/owid/energy-data y github.com/owid/co2-data), que consolidan el Global Carbon Project, el Maddison Project, el Energy Institute, Ember y la EIA.
- **Mezcla energética:** U.S. Energy Information Administration, *International Energy Data*.
- **Economía e instituciones:** Banco Mundial (World Development Indicators y Worldwide Governance Indicators), Penn World Table 11.0 y FMI (World Economic Outlook).
- **Emisiones alternativas y por sector:** EDGAR 2026 (Joint Research Centre) y Climate Watch (WRI).
- **Bienestar y contaminación:** esperanza de vida, mortalidad de menores de 5 años y PM2.5 (Banco Mundial); Índice de Desarrollo Humano (PNUD).
- **Política y clima:** precio del carbono (Dolphin y Merkle), temperatura (Copernicus ERA5), democracia (V-Dem), subsidios a fósiles (UNEP) y metas climáticas (NDC, Climate Watch).

Todas son públicas y se descargan sin registro. El detalle de variables, licencias y cobertura está en el repositorio (`docs/fuentes-datos.md`).

## Referencias

- Chihara, L. y Hesterberg, T. *Mathematical Statistics with Resampling and R.* Wiley.
- Wasserman, L. (2004). *All of Statistics.* Springer. Casella, G. y Berger, R. *Statistical Inference.* Duxbury. Robert, C. (2007). *The Bayesian Choice.* Springer.
