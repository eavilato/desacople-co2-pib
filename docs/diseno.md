# Opción 2: ¿Se desacopla el CO2 del crecimiento económico? Panel de países, 2000 a 2022

Diseño, 2026-11-27. Estado: **opción elegida por Enrique el 2026-11-27; falta su aprobación del diseño para pasar al plan**. Comparativo en `comparativo.md`.

## Intención y por qué
Mismo curso y rúbrica que la opción 1 (informe de 4 a 6 páginas, entrega el 11 de dic., trabajo individual). Enrique quiere que el proyecto siga siendo de energía (petróleo y gas, renovables, emisiones de CO2) y que la prioridad sea tener los mejores datos posibles.

Pregunta: **¿cuánto crecen las emisiones de CO2 cuando crece la economía de un país, y en cuántos países ya hay desacople?** Se mide con la elasticidad del CO2 respecto al PIB, país por país, y se explica con la mezcla energética (proporción de fósiles, petróleo, gas, carbón).

## Metas
- Estimar la elasticidad CO2-PIB de cada país y clasificar: desacople absoluto (CO2 baja con PIB sube), relativo (CO2 sube menos que el PIB) o acoplado.
- Mostrar que compartir información entre países (modelo jerárquico) da estimaciones más confiables que país por país.
- Comparar el modelo jerárquico con el panel agrupado y con las estimaciones individuales.
- Explicar las diferencias entre países con la mezcla energética, con México como caso destacado.

## Fuera de alcance
Causalidad (el diseño es observacional), proyecciones a futuro, modelos de series de tiempo avanzados y precios de energía.

## Anti-metas
- Regresar niveles de CO2 contra niveles de PIB: ambos suben con el tiempo y da una relación espuria. **Siempre se usan tasas de crecimiento.**
- Interpretar como "causa" una elasticidad.

## Datos (descargados en `datos-owid/`)
Our World in Data, conjuntos *energy-data* y *co2-data*, que consolidan el Statistical Review del Energy Institute, Global Carbon Project, Ember y la EIA. Hay que citar OWID y las fuentes originales.
- **Panel principal:** países con CO2, PIB y población completos de 2000 a 2022.
- **Subpanel:** unos 79 países (cerca del 80% de la población mundial) con además consumo de petróleo, gas y carbón y proporción de fósiles, para explicar diferencias.
- Limitación: el PIB de OWID llega a 2022, y 2020 (pandemia) es un año atípico.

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
6. **Explicación:** regresar β_i (posterior) contra proporción de fósiles, PIB per cápita y carbón; pruebas de permutación entre grupos (ricos y emergentes).
7. **Validación:** simulación con β_i conocidos para verificar que el modelo jerárquico reduce el error frente a MCO; chequeo predictivo; sensibilidad a excluir 2020.
8. **Herramienta:** R, reporte en Quarto en español.

## Mapa a la rúbrica
Univariado: distribución de CO2 per cápita, crecimiento y proporción de fósiles. Bivariado: crecimiento de CO2 contra PIB y β_i contra mezcla energética. Visualizaciones: mapa o dispersión de elasticidades, contracción, desacople por grupo, México contra pares, mezcla energética. Interpretación: relación con política energética y desarrollo.

## Bibliografía
Chihara y Hesterberg (cap. 2, 5, 9, 11, 13), Robert (jerárquico y priors), Casella y Berger (estimación), Wasserman (bootstrap).

## Riesgos y lo abierto
- Más trabajo de cálculo que la opción 1 (Gibbs jerárquico y simulación): 14 días alcanzan, pero sin margen holgado.
- La elasticidad con 22 datos es ruidosa; el modelo jerárquico lo mitiga pero no lo elimina. Se dice explícitamente.
- Propuesta mía, pendiente de confirmar: panel principal de 164 países para la elasticidad y subpanel de 79 para explicarla con la mezcla energética.

## Comparación con la opción 1
| Criterio | Opción 1: volatilidad | Opción 2: desacople |
|---|---|---|
| Datos | EIA, 2,741 días, descarga ya probada | OWID, 164 países (79 con mezcla energética), descarga ya probada |
| Calidad de la fuente | Primaria y diaria | Compilada, citar fuentes originales |
| Univariado y bivariado (45 pts con visualizaciones) | Bien, pero bivariado es solo WTI contra Henry Hub | Muy bien, bivariado es el centro |
| Rigor estadístico | Cambio de punto, bootstrap por bloques, simulación | Jerárquico bayesiano, bootstrap por país, simulación |
| Contexto económico y social | Eventos de precios | Desarrollo, política energética, CO2 y México |
| Tema (petróleo, gas, renovables, CO2) | Solo precios de petróleo y gas | Cubre consumo, renovables y CO2 |
| Riesgo principal | Normalidad y dependencia temporal | Ruido por país y tiempo de cálculo |
