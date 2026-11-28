---
title: "Propuesta de proyecto: ¿Se desacopla el CO2 del crecimiento económico? Un análisis de panel de países, 2000 a 2022"
author: "Enrique Avila Torres"
date: "27 de noviembre de 2026 (actualizada el 28 de noviembre)"
---

**Curso:** Estadística Aplicada, Maestría en Ciencias Computacionales (MCD). **Modalidad:** individual. **Entrega:** 11 de diciembre de 2026.

## Motivación

Las emisiones de CO2 provienen sobre todo de quemar petróleo, gas y carbón, y crecen junto con la actividad económica. La transición hacia energías renovables busca romper esa relación, pero no todos los países avanzan igual: en unos las emisiones ya bajan mientras el PIB crece, y en otros siguen subiendo casi al mismo ritmo. Medir esta diferencia con rigor, y no con comparaciones de dos años, ayuda a entender qué países han logrado el desacople y qué se asocia con lograrlo.

**Pregunta central:** ¿cuánto aumentan las emisiones de CO2 de un país cuando crece su economía, en cuántos países hay desacople y qué lo explica?

**Pregunta aparte, descriptiva:** ¿los países que se desacoplan también mejoraron en calidad de vida?

## Alcance

- **Estimación:** panel anual de 164 países entre 2000 y 2022 con CO2 (Global Carbon Budget), PIB (Maddison) y población completos.
- **Explicación:** 160 de esos países tienen además la mezcla energética de la EIA (faltan Afganistán, Gambia, Montenegro y Serbia). El modelo principal usa los 152 que tienen las cinco covariables completas.
- **Robustez:** los 79 países con la mezcla del Energy Institute, que suman cerca del 80% de la población mundial y eran la muestra original.
- Se usan tasas de crecimiento anuales y no niveles, porque comparar niveles que crecen con el tiempo produce relaciones engañosas.
- El análisis es observacional y compara países entre sí: sus resultados son asociaciones, no efectos causales. No se hacen proyecciones a futuro. México se destaca como caso de estudio.

## Hipótesis fijadas de antemano

Las diferencias entre países se explican con un solo modelo jerárquico en el que la elasticidad de cada país depende de cinco covariables, fijadas el 28 de noviembre antes de estimarlo (detalle en `docs/hipotesis.md`). Cada covariable es el promedio de 2000 a 2022 de cada país, estandarizado.

| Hipótesis | Covariable | Fuente | Signo esperado |
|---|---|---|---|
| H1 | Proporción de petróleo, gas y carbón en la energía primaria | EIA | Positivo |
| H2 | Rentas de recursos naturales, % del PIB | Banco Mundial | Negativo |
| H3 | Índice de democracia liberal | V-Dem | Positivo |
| H4 | Servicios, % del PIB | Banco Mundial | Sin signo previo |
| H5 | Log del PIB per cápita PPA (también es control) | Banco Mundial | Negativo |

Se eligió servicios y no industria porque la industria incluye la extracción de petróleo y minerales, que se traslapa con las rentas de H2. Las cinco salieron de un cribado de 38 variables candidatas, que se declara en el informe. Para no buscar hasta encontrar algo significativo:

- El modelo y sus variables no cambian según los resultados, y las pruebas se corren una sola vez.
- Una hipótesis se considera apoyada solo si se cumplen tres condiciones: su intervalo creíble del 95% excluye el cero con el signo esperado, su valor p corregido por Holm en la familia de cinco es menor que 0.05, y el signo se mantiene en al menos tres de cuatro comprobaciones de robustez.
- Las cuatro comprobaciones son: los 79 países del Energy Institute, otras fuentes de CO2 y PIB, sin el año 2020 y sin los 10 países más ruidosos.
- Un resultado nulo también se reporta.
- Las importaciones netas de energía (% del uso, 139 países) y el cambio en PM2.5 quedan como extras exploratorios, cada uno por separado.

## Resultados esperados

1. Tabla resumen y análisis univariado de CO2 per cápita, crecimiento del PIB y del CO2, y proporción de fósiles.
2. La elasticidad CO2-PIB de cada país (cuánto crece el CO2 por cada 1% de crecimiento del PIB), con su probabilidad de desacople absoluto, relativo o acoplamiento.
3. La prueba de H1 a H5: coeficientes del modelo jerárquico con sus intervalos, contraste con Holm y cuánto de la diferencia entre países explican juntas las cinco covariables.
4. La comparación descriptiva entre el desacople y el cambio en esperanza de vida, mortalidad de menores de 5 años e IDH entre 2000-02 y 2020-22. No entra al modelo y no se interpreta como efecto.
5. Una evaluación de qué tan confiable es el método, con un estudio de simulación y una tabla de sensibilidad a la fuente de datos.
6. Un informe de 4 a 6 páginas con 5 visualizaciones interpretadas, código en R reproducible y una presentación de 20 minutos.

## Metodología

- **Estadística descriptiva y exploratoria** (Chihara y Hesterberg, cap. 2 y 9): medidas de resumen, correlación y regresión.
- **Bootstrap por país** (Chihara y Hesterberg, cap. 5; Wasserman, cap. 8): intervalos para la elasticidad agrupada, remuestreando países completos porque las observaciones de un mismo país no son independientes.
- **Modelo bayesiano jerárquico** (Chihara y Hesterberg, cap. 11 y 13; Robert): la elasticidad de cada país se trata como una extracción de una distribución común cuya media depende de las covariables. Con solo 22 observaciones por país las estimaciones individuales son ruidosas (para la mitad de los países el intervalo incluye el cero), y este modelo las estabiliza. Se calcula con un muestreador de Gibbs programado en R.
- **Contraste frecuentista:** meta-regresión por REML de las elasticidades individuales con las mismas cinco covariables y corrección de Holm.
- **Pruebas de permutación** (Chihara y Hesterberg, cap. 3), exploratorias: comparación de elasticidades entre países ricos y emergentes, y con y sin precio al carbono.
- **Estudio de simulación:** se generan datos con elasticidades conocidas para comprobar que el modelo jerárquico reduce el error frente a estimar cada país por separado.
- **Sensibilidad a la fuente:** se repite la elasticidad con CO2 de EDGAR y de la EIA; con PIB del Banco Mundial, de la Penn World Table y del FMI; sin 2020; extendida a 2024; y con CO2 de consumo. Un prototipo ya mostró que la elasticidad promedio es estable (0.61 a 0.73 con CO2 territorial), pero que la de cada país cambia según la fuente. Por eso la clasificación por país se reporta con cautela.
- **Limitaciones previstas:**
  - Las asociaciones entre países no son efectos causales, y no controlan factores que no se observan.
  - El cribado previo vuelve optimistas los valores p.
  - La democracia y las rentas podrían reflejar en parte la calidad de las estadísticas del PIB más que diferencias en el uso de energía.
  - 2020 (pandemia) es un año atípico.

## Propuesta opcional: Monte Carlo (pendiente de confirmar)

Si hay tiempo, se agregan dos usos de Monte Carlo. Ninguno cambia la regla de decisión de H1 a H5 de arriba: se reportarían como análisis complementarios.

- **Propagar la incertidumbre de la primera etapa a la segunda.** La meta-regresión usa las elasticidades estimadas de cada país como si fueran datos, aunque tienen error. Se simularían muchas veces elasticidades plausibles para cada país, a partir de su distribución estimada o de un bootstrap de sus años, y se volvería a ajustar la meta-regresión en cada réplica. La dispersión de los coeficientes entre réplicas muestra cuánto cambian las conclusiones por el ruido de la primera etapa. El modelo jerárquico ya incorpora esta incertidumbre, así que la comparación también sirve para validar el contraste frecuentista.
- **Pruebas de permutación para H1 a H5.** Se permutarían los valores de cada covariable entre países, manteniendo las demás fijas, para obtener la distribución del coeficiente cuando no hay asociación. El valor p resultante no depende de suponer normalidad y se compararía con el de REML.

## Plan de trabajo

| Fechas | Actividad |
|---|---|
| 28 nov (hecho) | Descarga de las 11 fuentes, panel unido, muestras de 164, 160 y 79 países, prototipo de sensibilidad, cribado de covariables e hipótesis fijadas |
| 29 nov | Validación del panel y análisis univariado |
| 30 nov a 1 dic | Análisis bivariado, MCO por país, elasticidad agrupada y bootstrap por país |
| 2 a 3 dic | Muestreador de Gibbs jerárquico, con covariables desde el inicio; diagnósticos y probabilidad de desacople por país |
| 4 dic | Estudio de simulación |
| 5 dic | Prueba única de H1 a H5 con 152 países, contraste con Holm y las cuatro comprobaciones de robustez |
| 6 dic | Sensibilidad a la fuente, México contra pares, pregunta de calidad de vida; extras exploratorios si sobra tiempo |
| 7 a 8 dic | Borrador completo del informe |
| 9 a 10 dic | Revisión, presentación y ensayo |
| 11 dic | Entrega |

Si hay atraso, se recortan primero los extras exploratorios (incluida la propuesta de Monte Carlo), después la extensión a 2024, y la pregunta de calidad de vida se reduce a una figura. Las hipótesis H1 a H5 con sus comprobaciones de robustez y la tabla de sensibilidad a la fuente no se recortan. El plan día a día está en `PLAN.md`.

## Fuentes de datos

- **Base:** Our World in Data, *Energy dataset* y *CO2 and Greenhouse Gas Emissions dataset* (github.com/owid/energy-data y github.com/owid/co2-data), que consolidan el Global Carbon Budget, el Maddison Project, el Energy Institute, Ember y la EIA.
- **Mezcla energética:** U.S. Energy Information Administration, *International Energy Data*.
- **Economía e instituciones:** Banco Mundial (World Development Indicators y Worldwide Governance Indicators), Penn World Table 11.0, FMI (World Economic Outlook) y V-Dem.
- **Emisiones alternativas y por sector:** EDGAR 2026 (Joint Research Centre) y Climate Watch (WRI).
- **Calidad de vida y contaminación:** esperanza de vida, mortalidad de menores de 5 años, PM2.5 e importaciones netas de energía (Banco Mundial); Índice de Desarrollo Humano (PNUD).
- **Política y clima:** precio del carbono (Dolphin y Merkle), temperatura (Copernicus ERA5), subsidios a fósiles (UNEP) y metas climáticas (NDC, Climate Watch).

Todas son públicas y se descargan sin registro. El detalle de variables, licencias y cobertura está en el repositorio (`docs/fuentes-datos.md`).

## Referencias

- Chihara, L. y Hesterberg, T. *Mathematical Statistics with Resampling and R.* Wiley.
- Wasserman, L. (2004). *All of Statistics.* Springer.
- Casella, G. y Berger, R. *Statistical Inference.* Duxbury.
- Robert, C. (2007). *The Bayesian Choice.* Springer.
