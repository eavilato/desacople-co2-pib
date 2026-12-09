---
title: "Propuesta de proyecto: ¿se desacopla el CO₂ del crecimiento económico?"
author: "Enrique Avila Torres"
date: "Propuesta del 27 y 28 de noviembre de 2026; versión final actualizada el 9 de diciembre de 2026"
lang: es
---

**Curso:** Estadística Aplicada, Maestría en Ciencias Computacionales. **Modalidad:** individual. **Entrega:** 10 de diciembre de 2026.

**Nota sobre esta versión.** La propuesta del 27 y 28 de noviembre planteaba explicar la elasticidad CO₂-PIB con cinco covariables fijadas de antemano (mezcla fósil, rentas de recursos, democracia, servicios e ingreso), con una meta-regresión por REML, corrección de Holm, un estudio de simulación y sensibilidad a varias fuentes de CO₂ y PIB. El 8 de diciembre el alcance se redujo a los métodos del temario del curso y a lo que pide la descripción del proyecto. Esta versión describe lo que de verdad se hizo; la original está en el historial del repositorio.

## Motivación

Bajo el Acuerdo de París los países se comprometen a reducir emisiones mientras buscan crecer. La idea de crecimiento verde supone que la economía puede *desacoplarse* de las emisiones. Para México, con metas de reducción y necesidad de crecer, importa saber cuánto CO₂ adicional implica crecer y qué países ya lograron separar ambas variables. Como pide la descripción del proyecto, se analizan además las relaciones entre ingreso, educación, salud y bienestar, y cómo se asocian con el desacople.

## Alcance y preguntas

Panel de 164 economías (161 países y tres territorios: Hong Kong, Palestina y Taiwán) con CO₂ territorial y PIB completos de 2000 a 2022:

1. ¿En cuántos países el CO₂ bajó mientras el PIB crecía (desacople absoluto) o creció menos que el PIB (relativo)?
2. ¿Cuánto crece el CO₂ cuando el PIB crece 1%? (elasticidad por país y agrupada).
3. ¿Cómo se relacionan entre sí el ingreso, la educación, la salud y el bienestar, y se relaciona el desacople con ellos y con la mezcla de energía fósil?

**Signos esperados:** los países con más ingreso, educación y bienestar se desacoplan más; más energía fósil implica menos desacople. Como versiones previas del análisis ya habían calculado algunas correlaciones, las pruebas se tratan como exploratorias (`docs/hipotesis.md`). Son asociaciones entre países, no efectos causales.

## Datos

CO₂ territorial y de consumo (Global Carbon Budget) y PIB y población (Maddison Project), vía Our World in Data. Mezcla de energía: U.S. Energy Information Administration. PIB per cápita PPA, esperanza de vida y mortalidad de menores de 5 años: Banco Mundial. Educación: índice de capital humano de la Penn World Table 11.0. IDH: PNUD. Satisfacción con la vida: escalera de Cantril del World Happiness Report (promedio 2015-2022). Las 59 economías de OWID sin PIB de Maddison se excluyen y se describen en el Apéndice B del informe. Detalle en `docs/fuentes-datos.md`.

## Metodología (solo temario del curso)

- **Medidas descriptivas** de cada variable, con tabla resumen e histogramas.
- **Bootstrap** para la elasticidad de cada país (años del país) y para la elasticidad agrupada y la mediana (países completos), con y sin 2020.
- **Máxima verosimilitud** y **modelo bayesiano de dos niveles con muestreador de Gibbs** (Wasserman, ejemplo 24.11) para la elasticidad media entre países y su variación, con diagnóstico de convergencia de Gelman-Rubin.
- **Correlación de Spearman con pruebas de permutación e intervalos bootstrap**, entre las variables de desarrollo y entre cada una y dos medidas de desacople (la elasticidad y el cambio en la intensidad de carbono).
- **Sensibilidad** del desacople en niveles al año final (2019 contra 2022) y al CO₂ de consumo.

Quedaron fuera, por no ser del temario: la meta-regresión por REML con las cinco covariables, la corrección de Holm (la multiplicidad se declara como limitación), el estudio de simulación y la sensibilidad a otras fuentes de CO₂ y PIB.

## Resultados entregados

Informe de 6 páginas con tabla de variables, 5 figuras interpretadas, conclusiones y código R en el Apéndice C; scripts reproducibles `01` a `05` con sus tablas en `output/tables`; y una presentación de 20 minutos.

## Cronograma real

| Fechas | Actividad |
|---|---|
| 27 y 28 nov | Elección del tema, propuesta original, descarga de las fuentes y panel de 164 economías |
| 6 dic | Primer análisis completo con las cinco covariables, REML con Holm, Gibbs jerárquico y simulación; borradores del informe y las diapositivas |
| 7 dic | Versión simplificada del informe como plantilla |
| 8 dic | El proyecto se rehízo solo con métodos del temario: scripts `01` a `05`, informe y diapositivas, corridos en la Mac |
| 8 y 9 dic | Tres auditorías del análisis y correcciones: proporción de fósiles, regla de limpieza de salud, economías excluidas, bienestar 2015-2022, correlaciones entre ingreso, educación, salud y bienestar, y redacción |
| 10 dic | Entrega |
