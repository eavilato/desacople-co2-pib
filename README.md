# ¿Se desacopla el CO2 del crecimiento económico? Panel de países, 2000 a 2022

Proyecto individual del curso **Estadística Aplicada**, Maestría en Ciencias Computacionales. Autor: Enrique Avila Torres. Entrega: 11 de diciembre de 2026.

**Pregunta:** ¿cuánto aumentan las emisiones de CO2 de un país cuando crece su economía, en cuántos países hay desacople y qué lo explica?

**Métodos:** elasticidad CO2-PIB con tasas de crecimiento, MCO por país, bootstrap por país, modelo bayesiano jerárquico con muestreador de Gibbs, pruebas de permutación y estudio de simulación. Libro principal: Chihara y Hesterberg, *Mathematical Statistics with Resampling and R*.

## Estructura

```
data/raw/          Datos de Our World in Data (copia del 27 nov 2026)
data/processed/    Panel limpio (se regenera, no se versiona)
R/                 Funciones reutilizables (Gibbs, bootstrap)
scripts/           Análisis en orden: 00 descarga ... 06 explicación
output/            Figuras y tablas (se regeneran)
report/            Informe en Quarto (4 a 6 páginas)
slides/            Presentación en Quarto revealjs (20 min)
docs/              Propuesta y diseño
PLAN.md            Plan día a día
USO-IA.md          Registro de uso de herramientas de IA
```

## Cómo reproducir

Requisitos: R 4.4 o más reciente y Quarto.

```r
install.packages("renv")
renv::restore()                       # instala las versiones de renv.lock
for (s in sort(list.files("scripts", "^0[1-6].*\\.R$", full.names = TRUE))) source(s)
```

```bash
quarto render report/informe.qmd
quarto render slides/presentacion.qmd
```

## Datos y citas

Our World in Data, *Energy dataset* (github.com/owid/energy-data) y *CO2 and Greenhouse Gas Emissions dataset* (github.com/owid/co2-data), que consolidan datos del Energy Institute (Statistical Review of World Energy), Global Carbon Project, Ember y la U.S. Energy Information Administration. Licencia CC BY 4.0.
