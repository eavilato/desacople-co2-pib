---
title: "Propuesta de proyecto: ¿se desacopla el CO₂ del crecimiento económico?"
author: "Enrique Avila Torres"
lang: es
---

**Curso:** Estadística Aplicada, Maestría en Ciencias Computacionales. **Entrega:** 10 de diciembre de 2026.

## Motivación

Bajo el Acuerdo de París los países se comprometen a reducir emisiones mientras buscan crecer. La idea de crecimiento verde supone que la economía puede *desacoplarse* de las emisiones. Para México, con metas de reducción y necesidad de crecer, importa saber cuánto CO₂ adicional implica crecer y qué países ya lograron separar ambas variables. El proyecto analiza relaciones entre ingreso, educación, salud y bienestar, como pide el profesor, con el CO₂ como medida ambiental.

## Alcance y preguntas

Panel de países, 2000 a 2022 (unos 160 con datos completos):

1. ¿En cuántos países el CO₂ bajó mientras el PIB crecía (desacople absoluto) o creció menos que el PIB (relativo)?
2. ¿Cuánto crece el CO₂ cuando el PIB crece 1%? (elasticidad por país).
3. ¿Se relaciona el desacople con el ingreso, la educación, la mezcla de energía fósil y el bienestar?

**Signos esperados:** los países con más ingreso, educación y bienestar se desacoplan más; más energía fósil implica menos desacople. Las pruebas se tratan como exploratorias (ver `docs/hipotesis.md`).

## Datos

CO₂ territorial, PIB (Maddison) y población: Global Carbon Budget vía Our World in Data. Mezcla de energía: U.S. Energy Information Administration. PIB per cápita PPA y salud: Banco Mundial. Educación: Penn World Table 11.0. IDH: PNUD. Satisfacción con la vida: World Happiness Report. Detalle en `docs/fuentes-datos.md`.

## Metodología (temario del curso)

- **Exploración y medidas descriptivas** de cada variable, con histogramas y una tabla resumen.
- **Bootstrap** para la elasticidad por país y la elasticidad agrupada, con y sin 2020.
- **Máxima verosimilitud** y **modelo bayesiano de dos niveles con muestreador de Gibbs** para la elasticidad media y su variación entre países.
- **Correlaciones, pruebas de permutación y bootstrap** para las relaciones entre variables.

## Actividades y resultados esperados

Limpieza de datos y tabla de variables; desacople en niveles con sensibilidad a la fecha final y al CO₂ de consumo; elasticidades con intervalos; modelo bayesiano; relaciones entre variables. Entregables: informe de 4 a 6 páginas con 3 a 5 figuras y código R en apéndice, y una presentación de 20 minutos.

## Cronograma

Datos y limpieza hasta el 5 de diciembre; análisis del 6 al 8; informe y presentación el 9; ensayo y cierre el 10 de diciembre.
