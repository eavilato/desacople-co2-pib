---
title: "Propuesta de proyecto: ¿Se desacopla el CO2 del crecimiento económico? Un análisis de panel de países, 2000 a 2022"
author: "Enrique Avila Torres"
date: "27 de noviembre de 2026"
---

**Curso:** Estadística Aplicada, Maestría en Ciencias Computacionales (MCD). **Modalidad:** individual.

## Motivación

Las emisiones de CO2 provienen sobre todo de quemar petróleo, gas y carbón, y crecen junto con la actividad económica. La transición hacia energías renovables busca romper esa relación, pero no todos los países avanzan igual: en unos las emisiones ya bajan mientras el PIB crece, y en otros siguen subiendo casi al mismo ritmo. Medir esta diferencia con rigor, y no con comparaciones de dos años, ayuda a entender qué países han logrado el desacople y qué papel juega la mezcla energética.

**Pregunta central:** ¿cuánto aumentan las emisiones de CO2 de un país cuando crece su economía, en cuántos países hay desacople y qué lo explica?

## Alcance

- Panel anual de países entre 2000 y 2022 con emisiones de CO2, PIB y población. Un subconjunto de unos 79 países, que suma cerca del 80% de la población mundial, incluye además consumo de petróleo, gas y carbón y proporción de fósiles en la energía.
- Se usan tasas de crecimiento anuales y no niveles, porque comparar niveles que crecen con el tiempo produce relaciones engañosas.
- El análisis es descriptivo y no establece causalidad. No se hacen proyecciones a futuro. México se destaca como caso de estudio.

## Resultados esperados

1. Tabla resumen y análisis univariado de CO2 per cápita, crecimiento del PIB y proporción de fósiles.
2. La elasticidad CO2-PIB de cada país (cuánto crece el CO2 por cada 1% de crecimiento del PIB) y su clasificación en desacople absoluto, relativo o acoplado.
3. Un análisis bivariado de la elasticidad contra la mezcla energética y el ingreso.
4. Una evaluación de qué tan confiable es el método, con un estudio de simulación y la comparación entre modelos.
5. Un informe de 4 a 6 páginas con 5 visualizaciones interpretadas, código en R reproducible y una presentación de 20 minutos.

## Actividades

1. **Datos.** Descarga y limpieza del panel, y construcción de tasas de crecimiento.
2. **Análisis exploratorio.** Medidas descriptivas, distribuciones y relaciones entre variables.
3. **Estimación.** Elasticidad por país, elasticidad agrupada con bootstrap y modelo bayesiano jerárquico.
4. **Explicación.** Relación de las elasticidades con la mezcla energética y comparación entre grupos de países.
5. **Validación.** Simulación con elasticidades conocidas y análisis de sensibilidad.
6. **Informe y presentación,** con la interpretación en el contexto económico y de política energética.

## Metodología

- **Estadística descriptiva y exploratoria** (Chihara y Hesterberg, cap. 2 y 9): medidas de resumen, correlación y regresión.
- **Bootstrap por país** (Chihara y Hesterberg, cap. 5; Wasserman, cap. 8): intervalos para la elasticidad agrupada, remuestreando países completos porque las observaciones de un mismo país no son independientes.
- **Modelo bayesiano jerárquico** (Chihara y Hesterberg, cap. 11 y 13; Robert): la elasticidad de cada país se trata como una extracción de una distribución común. Con solo 22 observaciones por país las estimaciones individuales son ruidosas, y este modelo las estabiliza. Se calcula con un muestreador de Gibbs.
- **Pruebas de permutación** (Chihara y Hesterberg, cap. 3): comparación de elasticidades entre grupos, por ejemplo países ricos y emergentes.
- **Estudio de simulación:** se generan datos con elasticidades conocidas para comprobar que el modelo jerárquico reduce el error frente a estimar cada país por separado.
- **Limitaciones previstas:** el diseño es observacional y 2020 (pandemia) es un año atípico, por lo que se hace un análisis de sensibilidad que lo excluye.

## Fuentes de datos

Our World in Data, *Energy dataset* y *CO2 and Greenhouse Gas Emissions dataset* (github.com/owid/energy-data y github.com/owid/co2-data). Consolidan datos del Energy Institute (Statistical Review of World Energy), el Global Carbon Project, Ember y la U.S. Energy Information Administration, que también se citan.

## Referencias

- Chihara, L. y Hesterberg, T. *Mathematical Statistics with Resampling and R.* Wiley.
- Wasserman, L. (2004). *All of Statistics.* Springer. Casella, G. y Berger, R. *Statistical Inference.* Duxbury. Robert, C. (2007). *The Bayesian Choice.* Springer.
