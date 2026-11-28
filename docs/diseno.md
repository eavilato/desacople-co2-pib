# Opción 2: ¿Se desacopla el CO2 del crecimiento económico? Panel de países, 2000 a 2022

Diseño, 2026-11-27; actualizado el 2026-11-28 con las fuentes nuevas y las covariables elegidas. Estado: **opción elegida por Enrique el 2026-11-27; panel decidido el 28 nov; Enrique pidió incorporar las fuentes de prioridad A y B el 28 nov**. Comparativo en `comparativo.md`; diccionario de datos en `docs/fuentes-datos.md`; **hipótesis fijadas de antemano en `docs/hipotesis.md`**.

## Intención y por qué
Mismo curso y rúbrica que la opción 1 (informe de 4 a 6 páginas, entrega el 11 de dic., trabajo individual). Enrique quiere que el proyecto siga siendo de energía (petróleo y gas, renovables, emisiones de CO2) y que la prioridad sea tener los mejores datos posibles.

Pregunta: **¿cuánto crecen las emisiones de CO2 cuando crece la economía de un país, y en cuántos países ya hay desacople?** Se mide con la elasticidad del CO2 respecto al PIB, país por país, y se explica con la mezcla energética (proporción de fósiles, petróleo, gas, carbón).

## Metas
- Estimar la elasticidad CO2-PIB de cada país y clasificar: desacople absoluto (CO2 baja con PIB sube), relativo (CO2 sube menos que el PIB) o acoplado.
- Mostrar que compartir información entre países (modelo jerárquico) da estimaciones más confiables que país por país.
- Comparar el modelo jerárquico con el panel agrupado y con las estimaciones individuales.
- Explicar las diferencias entre países con cinco covariables fijadas de antemano (mezcla energética, rentas de recursos, democracia, servicios e ingreso), con México como caso destacado.
- Como pregunta aparte y descriptiva, ver si los países que se desacoplan también mejoraron en bienestar (esperanza de vida, mortalidad infantil, IDH).
- Comprobar que las conclusiones no dependen de la fuente de datos (CO2 y PIB de varias fuentes).

## Fuera de alcance
Causalidad (el diseño es observacional y las comparaciones son entre países), proyecciones a futuro, modelos de series de tiempo avanzados y precios de energía (no hay datos gratuitos con cobertura suficiente).

## Anti-metas
- Regresar niveles de CO2 contra niveles de PIB: ambos suben con el tiempo y da una relación espuria. **Siempre se usan tasas de crecimiento.**
- Interpretar como "causa" una elasticidad o una asociación entre países.
- Buscar covariables hasta encontrar una significativa: el modelo principal queda fijo en `docs/hipotesis.md`.

## Datos (en `data/raw/`, detalle en `docs/fuentes-datos.md`)
Base: Our World in Data, conjuntos *energy-data* y *co2-data* (CO2 del Global Carbon Budget, PIB de Maddison, mezcla del Energy Institute). Se agregan, por decisión de Enrique del 28 nov, las fuentes de prioridad A y B de la revisión de fuentes:
- **A, para la explicación:** EIA International (proporción de fósiles, carbón, gas y petróleo en la energía primaria para 160 países), Banco Mundial WDI (PIB per cápita PPA, industria, manufactura, urbanización, comercio, intensidad energética, rentas de recursos) y WGI (gobernanza), y columnas de OWID que no se usaban (electricidad fósil, CO2 de consumo).
- **A, para sensibilidad:** PIB del Banco Mundial (hasta 2024) y CO2 de EDGAR.
- **B:** CO2 de consumo (GCB), EDGAR 2026 por sector, FMI WEO, Penn World Table 11.0, anomalía de temperatura (ERA5), precio del carbono ponderado por emisiones, Climate Watch (sectores y NDC), V-Dem y subsidios a fósiles.

Muestras:
- **Panel principal:** 164 países con CO2, PIB y población completos de 2000 a 2022.
- **Subpanel de explicación:** 160 de esos países con mezcla energética de la EIA (faltan Afganistán, Gambia, Montenegro y Serbia). La proporción de fósiles de la EIA tiene correlación de 0.94 con la del Energy Institute en los 79 países comunes (diferencia media de 5.4 puntos).
- **Subpanel de robustez:** los 79 países con la mezcla del Energy Institute (cerca del 80% de la población mundial), que era el subpanel original.
- Limitación: el PIB de Maddison llega a 2022 y 2020 (pandemia) es un año atípico. La extensión a 2024 usa el PIB del Banco Mundial.

## Prueba exploratoria (no es resultado; sirve para dimensionar)
Con tasas de crecimiento de 164 países y 3,608 observaciones: elasticidad agrupada cercana a 0.64; elasticidades por país entre −0.62 y 2.96 con mediana 0.73; **error estándar mediano de 0.37 y para el 52% de los países el intervalo del 95% incluye el cero**; en 42 de 164 países el CO2 baja mientras el PIB sube. México: elasticidad 0.72, error 0.18. Es decir, cada país por separado es muy ruidoso, lo que justifica el modelo jerárquico.

## Enfoques considerados
- **A. Panel agrupado:** una regresión con bootstrap por país. Simple, pero esconde diferencias.
- **B. País por país** más pruebas de permutación entre grupos. Interpretable, pero ruidoso con 22 datos por país.
- **C. B más modelo bayesiano jerárquico (elegido por Enrique).** Las elasticidades de cada país se tratan como extraídas de una distribución común; se compara con A y con B.

## Diseño
Decisiones mías (propuestas) salvo C.
1. **Variables:** crecimiento anual del CO2 y del PIB (diferencias de logaritmos). Excluir países sin los 23 años.
2. **Modelo jerárquico (ajustado tras el prototipo):** g_CO2(i,t) = α_i + β_i · g_PIB(i,t) + ε, con β_i ~ Normal(μ, τ²) y priors poco informativos. Se resuelve con un muestreador de Gibbs, que es parte del temario (Chihara, cap. 13). La salida es la posterior de cada β_i y de μ y τ. El prototipo mostró que un estimador de momentos de τ da cero por culpa de países con errores muy grandes (hasta 2.28), por eso se estima τ con su posterior (prior débil, p. ej. half-Cauchy o uniforme acotada) y no con momentos. Con máxima verosimilitud el prototipo dio μ ≈ 0.73 y τ ≈ 0.30.
3. **Cautela con la clasificación:** el encogimiento acerca a todos los países a μ, así que el 96% de los intervalos jerárquicos excluye el cero (frente a 48% individual) por el efecto del promedio y no por diferencias entre países. La clasificación en desacople absoluto, relativo o acoplado se hace con la posterior de cada β_i y se reporta como probabilidad, no como etiqueta tajante.
4. **Comparación:** elasticidades individuales (MCO), jerárquicas y agrupada; gráfico de "contracción" y tabla con ancho de intervalos.
5. **Bootstrap por país** (Chihara, cap. 5 y 9) para la elasticidad agrupada y para una posible curva que se aplana con el ingreso.
6. **Explicación (152 países, hipótesis H1 a H5 fijadas en `docs/hipotesis.md`):** las covariables entran a la media del modelo jerárquico, β_i ~ Normal(γ0 + γ'z_i, τ²). Son la proporción de fósiles (EIA), las rentas de recursos % PIB, la democracia liberal (V-Dem), los servicios % PIB y el log del PIB per cápita PPA. Todas son promedios 2000-2022 estandarizados. El paso del Gibbs que muestrea μ pasa a muestrear γ como una regresión bayesiana. Se reporta la posterior de cada γ, P(γ > 0) y la reducción de τ². El contraste frecuentista es una meta-regresión por REML con Holm. Las cuatro comprobaciones de robustez son: los 79 del Energy Institute, otras fuentes, sin 2020 y sin los países más ruidosos. La evidencia es **correlacional entre países**.
   - Exploratorio: importaciones netas de energía y cambio en PM2.5, cada una por separado, y permutación por grupos (ricos y emergentes; con y sin precio al carbono, que solo tienen 25 países en 2022).
   - Se eligió servicios y no industria porque la industria incluye la extracción de petróleo y minerales, que se traslapa con las rentas.
   - El cribado de 38 candidatas (`output/tables/cribado_covariables.csv`) se reporta en el informe para transparencia.
6b. **Pregunta aparte, desacople y bienestar (descriptiva):** se cruza la probabilidad posterior de desacople de cada país con el cambio en esperanza de vida, mortalidad de menores de 5 años e IDH entre 2000-02 y 2020-22. No entra al modelo y no se interpreta como efecto.
7. **Validación:** simulación con β_i conocidos para verificar que el modelo jerárquico reduce el error frente a MCO; chequeo predictivo; sensibilidad a excluir 2020.
8. **Sensibilidad a la fuente** (`scripts/07_sensibilidad_fuentes.R`): repetir la elasticidad con CO2 de EDGAR y de la EIA, PIB del Banco Mundial, de la Penn World Table y del FMI, el periodo extendido a 2024 y el CO2 de consumo. Se reporta en una tabla: elasticidad agrupada, mediana, porcentaje en desacople absoluto y acoplado, correlación de los β_i con el caso base, y México.
9. **Herramienta:** R, reporte en Quarto en español.

## Cribado de covariables (28 nov; sirvió para elegir, no es resultado)
Se probaron 38 variables con una meta-regresión por REML sobre los β_i de MCO. Sin covariables, τ = 0.29.
- **Señales más fuertes:** rentas de recursos (z = −5.3, explica 33% de τ²) y democracia liberal (z = +4.8, 33%). Ambas se mantienen al controlar por ingreso.
- **Proporción de fósiles:** es débil (z = −2.6) y se diluye con controles.
- **Juntas:** rentas, democracia, fósiles e ingreso explican cerca de 64% de τ².
- **Bienestar:** el IDH y la esperanza de vida casi no explican por sí solos porque se mueven con el ingreso. Por eso quedaron como pregunta aparte.
- **Detalle:** `output/tables/cribado_covariables.csv` y, en la carpeta del proyecto, `variables-candidatas/ranking-variables.md`.

## Prototipo con las fuentes nuevas (28 nov; no es resultado)
Sensibilidad a la fuente (MCO por país, al menos 18 años con datos):

| Caso | Agrupada | Mediana | Países | Correlación de β_i con la base | % desacople absoluto | % acoplado | México |
|---|---|---|---|---|---|---|---|
| Base: CO2 GCB y PIB Maddison | 0.64 | 0.73 | 164 | 1 | 6.7 | 26.2 | 0.72 |
| PIB Banco Mundial | 0.73 | 0.78 | 161 | 0.70 | 8.1 | 29.8 | 0.66 |
| PIB Penn World Table | 0.73 | 0.77 | 160 | 0.80 | 8.8 | 28.8 | 0.66 |
| PIB FMI | 0.69 | 0.76 | 159 | 0.64 | 8.8 | 29.6 | 0.65 |
| CO2 EDGAR 2026, PIB Maddison | 0.62 | 0.73 | 161 | 0.78 | 11.2 | 25.5 | 0.85 |
| CO2 EIA, PIB Maddison | 0.61 | 0.79 | 161 | 0.41 | 13.0 | 39.1 | 0.77 |
| CO2 de consumo, PIB Maddison | 0.79 | 1.08 | 118 | 0.34 | 5.1 | 55.9 | 1.06 |
| PIB Banco Mundial, 2001-2024 | 0.73 | 0.76 | 161 | 0.66 | 7.5 | 30.4 | 0.67 |

Lectura: la elasticidad promedio es estable (0.61 a 0.73 con CO2 territorial), pero el β_i de cada país cambia bastante según la fuente (correlaciones de 0.41 a 0.80). Esto refuerza el modelo jerárquico y obliga a reportar la clasificación por país con cautela. Con CO2 de consumo la elasticidad sube a 0.79 y la mitad de los países queda acoplada, lo que sugiere que parte del desacople territorial se explica por importar emisiones. En la explicación, la proporción de fósiles tiene pendiente negativa con t = −2.97 en 77 países y t = −1.78 en 158; deja de ser significativa al agregar industria y gobernanza.

## Mapa a la rúbrica
Univariado: distribución de CO2 per cápita, crecimiento y proporción de fósiles. Bivariado: crecimiento de CO2 contra PIB y β_i contra mezcla energética. Visualizaciones: mapa o dispersión de elasticidades, contracción, desacople por grupo, México contra pares, mezcla energética. Interpretación: relación con política energética y desarrollo.

## Bibliografía
Chihara y Hesterberg (cap. 2, 5, 9, 11, 13), Robert (jerárquico y priors), Casella y Berger (estimación), Wasserman (bootstrap).

## Riesgos y lo abierto
- Más trabajo de cálculo que la opción 1 (Gibbs jerárquico y simulación): 14 días alcanzan, pero sin margen holgado.
- La elasticidad con 22 datos es ruidosa; el modelo jerárquico lo mitiga pero no lo elimina. Se dice explícitamente.
- El cribado previo vuelve optimistas los valores p de H1 a H5. Se mitiga con un modelo único fijado de antemano, la corrección de Holm, el requisito de robustez del signo y la declaración del cribado en el informe.
- La democracia y las rentas pueden estar captando calidad de las estadísticas del PIB más que diferencias reales en el uso de energía. Se dice explícitamente.
- Más fuentes significa más limpieza: se mitiga con un solo script de unión (`01_limpieza.R`) y con la regla de recortar primero lo opcional (ver `PLAN.md`).
- La elasticidad por país depende de la fuente; se reporta la tabla de sensibilidad y no se afirma la clasificación de un país con una sola fuente.
- Licencias: EDGAR (IEA-EDGAR CO2) es CC BY-NC-ND, se permite el uso académico sin modificar el archivo; V-Dem es CC BY-SA. El resto es CC BY 4.0 o dominio público.

## Comparación con la opción 1
| Criterio | Opción 1: volatilidad | Opción 2: desacople |
|---|---|---|
| Datos | EIA, 2,741 días, descarga ya probada | OWID y 10 fuentes más, 164 países (160 con mezcla energética de la EIA), descarga ya probada |
| Calidad de la fuente | Primaria y diaria | Compilada, citar fuentes originales |
| Univariado y bivariado (45 pts con visualizaciones) | Bien, pero bivariado es solo WTI contra Henry Hub | Muy bien, bivariado es el centro |
| Rigor estadístico | Cambio de punto, bootstrap por bloques, simulación | Jerárquico bayesiano, bootstrap por país, simulación |
| Contexto económico y social | Eventos de precios | Desarrollo, política energética, CO2 y México |
| Tema (petróleo, gas, renovables, CO2) | Solo precios de petróleo y gas | Cubre consumo, renovables y CO2 |
| Riesgo principal | Normalidad y dependencia temporal | Ruido por país y tiempo de cálculo |
