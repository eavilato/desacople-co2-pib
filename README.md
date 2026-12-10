# ¿Se desacopla el CO₂ del crecimiento económico? Panel de países, 2000 a 2022

Proyecto individual del curso **Estadística Aplicada**, Maestría en Ciencias Computacionales. Autor: Enrique Avila Torres. Entrega: 9 de diciembre de 2026.

**Preguntas:** ¿en cuántos países el CO₂ bajó con PIB creciente? ¿Cuánto crece el CO₂ cuando crece el PIB? ¿Se relaciona el desacople con ingreso, educación, mezcla fósil y bienestar?

**Métodos (todos del temario):** estadística descriptiva, bootstrap, máxima verosimilitud, modelo bayesiano de dos niveles con muestreador de Gibbs, y correlaciones con pruebas de permutación. Libros: Wasserman, *All of Statistics*; Chihara y Hesterberg, *Mathematical Statistics with Resampling and R*.

## Estructura

```
data/raw/          Datos crudos (copia del 27 y 28 nov 2026)
data/processed/    Panel limpio (se regenera, no se versiona)
R/funciones.R      Bootstrap, permutación, máxima verosimilitud y Gibbs
scripts/           00 descarga, 01 limpieza, 02 descriptivos y desacople, 03 elasticidad con bootstrap,
                   04 modelo bayesiano (Gibbs), 05 relaciones entre variables,
                   06 sensibilidad: bootstrap por bloques (sección C de report/complemento.qmd),
                   07 cifras del texto del informe que no salen de una tabla anterior,
                   08 cifras, tablas y figuras del informe extendido (report/informe-extendido.qmd)
output/            Tablas (versionadas) y figuras (se regeneran)
report/            Informe final (informe.qmd), material complementario (complemento.qmd) y código R (codigo.qmd) en Quarto
slides/            Presentación oral en Quarto revealjs (presentacion.qmd), PDF de la presentación y de las notas, estilo y figuras
docs/              Propuesta, signos esperados (pruebas exploratorias) y diccionario de datos
PLAN.md            Plan y estado
USO-IA.md          Registro de uso de herramientas de IA
```

## Cómo reproducir

Requisitos: R (4.3 o posterior) y Quarto. Paquetes: `tidyverse`, `coda` (tamaño efectivo de muestra del Gibbs) y `ggrepel` (etiquetas de la figura 2; sin él se usan etiquetas simples), y `jsonlite`, `readxl` solo para volver a descargar los datos.

```r
# desde la raíz del repositorio; cada script corre en su propio entorno
for (s in sort(list.files("scripts", "^0[1-8]_.*\\.R$", full.names = TRUE))) source(s, local = new.env())
```

Corre R en UTF-8 (por ejemplo `LANG=en_US.UTF-8`); con el idioma "C" los acentos salen rotos.

```bash
quarto render report/informe.qmd        # informe final (PDF y HTML): cuerpo de 6 páginas y referencias
quarto render report/complemento.qmd    # material complementario (secciones A a C)
quarto render report/codigo.qmd         # código R completo, documento aparte
quarto render report/informe-extendido.qmd   # versión extendida, sin límite de páginas
(cd slides && quarto render presentacion.qmd && node exportar.mjs)   # presentación y PDF (diapositivas y notas)
```

`scripts/00_descargar_datos.R` solo hace falta para actualizar los datos crudos. El diccionario y las licencias están en [`docs/fuentes-datos.md`](docs/fuentes-datos.md) y los signos esperados en [`docs/hipotesis.md`](docs/hipotesis.md). Los resultados son asociaciones entre países, no efectos causales.
