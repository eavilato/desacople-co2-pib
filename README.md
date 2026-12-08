# ¿Se desacopla el CO2 del crecimiento económico? Panel de países, 2000 a 2022

Proyecto individual del curso **Estadística Aplicada**, Maestría en Ciencias Computacionales. Autor: Enrique Avila Torres. Entrega: 11 de diciembre de 2026.

**Pregunta:** ¿cuánto aumentan las emisiones de CO2 de un país cuando crece su economía, en cuántos países hay desacople y qué lo explica?

**Métodos:** elasticidad CO2-PIB con tasas de crecimiento, MCO por país, bootstrap por país, modelo bayesiano jerárquico con muestreador de Gibbs, pruebas de permutación y estudio de simulación. Libro principal: Chihara y Hesterberg, *Mathematical Statistics with Resampling and R*.

## Estructura

```
data/raw/          Datos crudos de 11 fuentes (copia del 27 y 28 nov 2026)
data/processed/    Panel limpio (se regenera, no se versiona)
R/                 Funciones reutilizables (Gibbs, bootstrap)
scripts/           Análisis en orden: 00 descarga ... 06 explicación, 07 sensibilidad, 08 desacople en niveles, 09 extras exploratorios, 10 figuras, 11 tablas y figuras principales del informe, 12 años influyentes y diagnóstico de residuos, 13 cribado de covariables
output/            Figuras y tablas (se regeneran)
report/            Informe final en Quarto (informe.qmd)
slides/            Presentación en Quarto revealjs (20 min, presentacion.qmd)
docs/              Propuesta, diseño, hipótesis fijadas (hipotesis.md) y diccionario de datos (fuentes-datos.md)
PLAN.md            Plan día a día
USO-IA.md          Registro de uso de herramientas de IA
```

## Informe final

`report/informe.qmd` sigue la estructura de la versión simplificada del 7 de diciembre (introducción y contexto, datos y variables, métodos, resultados, conclusiones y limitaciones, declaración de IA, referencias y apéndices) e incorpora el contenido de la versión ampliada: hipótesis H1 a H5 con REML, Holm y robustez, simulación, sensibilidad a la fuente y análisis exploratorios. Los detalles largos (cobertura, diagnósticos, simulación completa, cribado, robustez y código) van en los apéndices. La presentación sigue el mismo esquema.

## Cómo reproducir

Requisitos: R 4.3.3 (la versión fijada en `renv.lock`; con versiones más recientes también corre) y Quarto.

```r
install.packages("renv")
renv::restore()                       # instala las versiones de renv.lock
# 01 a 13, en orden; cada script corre en su propio entorno para que ningún objeto de uno tape a otro
for (s in sort(list.files("scripts", "^(0[1-9]|1[0-3])_.*\\.R$", full.names = TRUE))) source(s, local = new.env())
```

Corre R desde una terminal en UTF-8 (por ejemplo `LANG=en_US.UTF-8`); con el idioma "C" las tablas salen con los acentos rotos.

```bash
quarto render report/informe.qmd        # informe final (PDF y HTML)
quarto render slides/presentacion.qmd
```

## Datos y citas

`scripts/00_descargar_datos.R` descarga todo sin clave (no repite lo que ya existe) y `scripts/01_limpieza.R` arma el panel. Muestras: 164 países para estimar la elasticidad, 160 con la mezcla energética de la EIA para explicarla y 79 con datos del Energy Institute como comprobación. El diccionario, las licencias y la cobertura están en [`docs/fuentes-datos.md`](docs/fuentes-datos.md). Las cinco covariables que explican la elasticidad y sus pruebas se fijaron de antemano en [`docs/hipotesis.md`](docs/hipotesis.md); los resultados son asociaciones entre países, no efectos causales.

| Fuente | Qué aporta | Licencia |
|---|---|---|
| Our World in Data (Global Carbon Budget, Maddison, Energy Institute, Ember) | CO2, PIB, población, mezcla energética de 79 países, CO2 de consumo | CC BY 4.0 |
| EIA, International Energy Data | Mezcla de energía primaria de 160 países, CO2 alternativo | Dominio público |
| Banco Mundial, WDI y WGI | Covariables, gobernanza, PIB y CO2 alternativos | CC BY 4.0 |
| Penn World Table 11.0 | PIB real para sensibilidad, capital humano | CC BY 4.0 |
| EDGAR 2026 (JRC) | CO2 fósil total y por sector | CC BY-NC-ND 4.0 |
| FMI, World Economic Outlook | Crecimiento del PIB | Uso libre con cita |
| OWID grapher (Dolphin y Merkle, ERA5, V-Dem, UNEP) | Precio del carbono, temperatura, democracia, subsidios | CC BY 4.0 (V-Dem CC BY-SA) |
| Climate Watch (WRI) | CO2 por sector y metas de las NDC | CC BY 4.0 |
| Banco Mundial WDI (réplica de open-numbers en GitHub) y PNUD (vía Gapminder) | Importaciones de energía, PM2.5, esperanza de vida, mortalidad de menores de 5, IDH | CC BY 4.0 |
