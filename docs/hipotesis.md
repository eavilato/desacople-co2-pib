# Hipótesis fijadas de antemano

Fijadas el 28 de noviembre de 2026, antes de programar el modelo jerárquico con covariables. Las pruebas que se describen aquí se corren una sola vez, con las definiciones de abajo, y se reportan todas aunque no sean significativas. Cualquier análisis que no esté en esta lista se presenta en el informe como **exploratorio**.

## Qué tipo de evidencia es

Todas las pruebas comparan **países entre sí**: preguntan si los países con más de X tienen, en promedio, una elasticidad CO2-PIB distinta. Es evidencia **correlacional entre países**. No dice qué pasaría con la elasticidad de un país si cambiara X, y no controla factores que no se observan. En el informe se escribe "se asocia con", nunca "causa", "reduce" o "aumenta".

## Transparencia sobre lo que ya se vio

Antes de fijar estas hipótesis se hizo un cribado de 38 variables candidatas contra las elasticidades MCO del caso base (`output/tables/cribado_covariables.csv`). Por eso estas pruebas no son independientes de los datos que las sugirieron, y sus valores p son optimistas. Se mitiga de cuatro formas:

1. Se fija un solo modelo principal con cinco variables, en lugar de elegir el mejor de muchos.
2. Se corrige por pruebas múltiples (Holm).
3. Se exige que el signo se mantenga en las comprobaciones de robustez.
4. El informe dice explícitamente que hubo un cribado previo.

## Modelo principal

El crecimiento del CO2 del país *i* en el año *t* se modela como

g_CO2(i,t) = α_i + β_i · g_PIB(i,t) + ε(i,t), con β_i ~ Normal(γ0 + γ1·z1i + … + γ5·z5i, τ²).

- **Estimación:** muestreador de Gibbs, con prior normal difusa para γ y prior débil para τ, igual que en el modelo sin covariables.
- **Muestra:** los 152 países de la muestra de 160 que tienen las cinco covariables (`muestra_principal` en `output/tables/covariables_pais.csv`).
- **Datos:** CO2 del Global Carbon Budget y PIB de Maddison, de 2001 a 2022.
- **Covariables:** un valor por país, el promedio de 2000 a 2022 con los años disponibles, estandarizado (media 0, desviación 1). Así cada γ es el cambio en β_i esperado por una desviación estándar de la covariable.

| Hipótesis | Covariable (`covariables_pais.csv`) | Fuente | Signo esperado | Por qué |
|---|---|---|---|---|
| H1 | `fosil_pct_eia`: proporción de fósiles en la energía primaria | EIA | Positivo | Es la hipótesis original: si la energía es fósil, crecer exige quemar más. El cribado sugirió lo contrario, y la prueba es bilateral |
| H2 | `rentas_recursos_pct`: rentas de recursos naturales, % del PIB | WDI | Negativo | En economías de materias primas, el PIB se mueve con los precios internacionales más que con el uso de energía |
| H3 | `democracia_liberal`: índice de democracia liberal | V-Dem | Positivo | Las democracias tienden a tener estadísticas de PIB más confiables (Martínez, 2022) y más presión ciudadana. Ambos mecanismos predicen el mismo signo, así que la prueba no los distingue |
| H4 | `servicios_pct`: servicios, % del PIB | WDI | Sin signo previo | Más servicios puede significar crecimiento menos intensivo en energía (β menor) o economías maduras con energía ya estable (β mayor) |
| H5 | `log_pib_pc_ppa`: log del PIB per cápita PPA | WDI | Negativo | Es la idea de que los países ricos se desacoplan más. También sirve de control para H1 a H4 |

Se usa servicios y no industria porque la industria incluye la minería y el petróleo, lo que la haría casi una copia de H2.

## Regla de decisión

- **Para cada γ_k se reporta:** la media posterior, el intervalo creíble del 95% y P(γ_k > 0).
- **Contraste frecuentista**, para la rúbrica: meta-regresión por REML de los β_i de MCO con las mismas cinco variables, con el valor p de cada γ_k corregido por Holm en la familia de cinco.
- **Una hipótesis se considera apoyada** solo si cumple tres condiciones:
  1. El intervalo creíble del 95% excluye el cero y tiene el signo esperado. En H4 basta con que excluya el cero.
  2. El valor p de Holm es menor que 0.05.
  3. El signo se mantiene en al menos tres de las cuatro comprobaciones de robustez.
- **Un resultado nulo también se reporta como resultado.** En particular, si H1 no se apoya, la mezcla energética no explica las diferencias entre países una vez que se considera la composición del PIB.
- **Varianza explicada:** se reporta la reducción de τ² frente al modelo sin covariables. Es la medida de cuánto de la heterogeneidad entre países explican juntas.

## Comprobaciones de robustez (fijadas)

1. Muestra de 79 países, cambiando H1 a la proporción de fósiles del Energy Institute (`fosil_pct_ei`).
2. Elasticidades con CO2 de EDGAR y PIB del Banco Mundial.
3. Sin el año 2020.
4. Sin los 10 países con mayor error estándar de β_i.

## Análisis exploratorios (se etiquetan así en el informe)

- **Extras, si hay tiempo:**
  - Importaciones netas de energía, % del uso (139 países).
  - Cambio en PM2.5 entre 2000-02 y 2020-22 (162 países).
  - Cada una se agrega por separado al modelo principal.
- **Grupos con prueba de permutación:** con y sin precio al carbono, y ricos contra emergentes.
- **Pregunta aparte, desacople y bienestar:** ¿los países con desacople también mejoraron en bienestar?
  - Se cruza la probabilidad posterior de desacople absoluto o relativo de cada país con el cambio en esperanza de vida, en log de la mortalidad de menores de 5 años y en el IDH, de 2000-02 a 2020-22.
  - Es descriptivo: no entra al modelo de β_i y no se interpreta como efecto en ninguna dirección.

## Qué no se hará

- Agregar o quitar covariables del modelo principal según los resultados.
- Usar el crecimiento medio o la volatilidad del PIB como explicación, porque su relación con β_i es en parte mecánica.
- Usar el cambio en la proporción de fósiles, porque es casi tautológico con el cambio en el CO2.
