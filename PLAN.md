# Plan de trabajo, 28 de noviembre a 10 de diciembre de 2026

Recalendarizado el 6 de diciembre: el proyecto va atrasado y la meta pasa a ser **terminar el jueves 10 de diciembre**, un día antes de la entrega del 11. Al 6 de diciembre están hechos la descarga de las 11 fuentes, el panel (`01_limpieza.R`), las covariables por país, el cribado y las hipótesis fijadas (`docs/hipotesis.md`) y el prototipo de sensibilidad a la fuente (`07_sensibilidad_fuentes.R`). Falta todo el análisis (02 a 06), el informe y la presentación.

Para recuperar tiempo, H1 a H5 se corren primero con la meta-regresión REML (la holgura que ya preveía el plan) y la versión bayesiana se agrega en cuanto el Gibbs esté listo.

**Decisión del 8 de diciembre:** la versión simplificada del informe (7 dic) es la plantilla del informe final. `report/informe.qmd` y `slides/presentacion.qmd` ya siguen su estructura e incorporan el contenido de la versión ampliada (H1 a H5, simulación, sensibilidad, extras); los archivos `*-simplificado/a.qmd` se eliminaron. Falta: renderizar en la Mac, revisar la extensión (el cuerpo supera las 6 páginas si se cuentan las tablas; recortar si la rúbrica lo exige), ensayar y etiquetar `v1.0` el jueves 10.

Cada día termina con un commit. Las tareas marcadas con **(clave)** son las que no deben recortarse.

| Día | Tarea | Entregable |
|---|---|---|
| 28 nov a 5 dic (hecho) | Fuentes descargadas, panel unido, muestras 164/160/79, covariables y cribado, hipótesis H1 a H5 fijadas, prototipo de sensibilidad | `data/raw/`, `01_limpieza.R`, `covariables_pais.csv`, `docs/hipotesis.md`, `sensibilidad_fuentes.csv` |
| Dom 6 dic | **(clave)** H1 a H5 con meta-regresión REML de los β_i de MCO, Holm y las cuatro robusteces. MCO por país, elasticidad agrupada y bootstrap por país. Exploratorio: validación del panel, univariado y bivariado | `06_explicacion.R` (parte REML), `03_mco_bootstrap.R`, `02_exploratorio.R`, tabla de γ, figuras |
| Lun 7 dic | **(clave)** Muestreador de Gibbs jerárquico con covariables (β_i ~ Normal(γ'z_i, τ²)); diagnósticos con `coda`, contracción, probabilidad de desacople por país; H1 a H5 bayesianas y reducción de τ² | `R/funciones.R::gibbs_jerarquico()`, `04_jerarquico_gibbs.R`, figura de contracción, tabla de clasificación |
| Mar 8 dic | **(clave)** Estudio de simulación (MCO contra jerárquico). Sensibilidad final a la fuente, a excluir 2020 y a 2024; México contra pares; figura de bienestar. Borrador del informe: Introducción, Datos, Exploratorio, Elasticidad | `05_simulacion.R`, tabla de errores, `report/informe.qmd` (borrador) |
| Mié 9 dic | Informe completo (4 a 6 páginas, 5 figuras interpretadas), render limpio desde cero, citas y declaración de IA; armar la presentación | PDF del informe, `slides/presentacion.qmd` |
| **Jue 10 dic** | Ensayar la presentación de 20 minutos, pulir y **dejar todo terminado** | Tag `v1.0` en GitHub |
| Vie 11 dic | Entrega (sin trabajo pendiente) | |

**Qué se recorta si hay atraso, en este orden:** (1) los extras exploratorios (importaciones de energía, PM2.5, permutación, CO2 de consumo, sectores y NDC); (2) extensión a 2024; (3) la pregunta de bienestar se reduce a una figura. Lo que no se recorta: las hipótesis H1 a H5 con sus robusteces y la tabla de sensibilidad a la fuente.

**Holgura:** H1 a H5 ya se corren primero con REML (mismas variables y regla de Holm). Si el Gibbs con covariables no queda el lunes 7, la versión bayesiana pasa al martes 8 y el informe reporta REML como principal hasta tenerla.

**Panel (decidido el 28 nov, ampliado el mismo día):** 164 países para estimar la elasticidad; 152 (de los 160 con mezcla de la EIA) con las cinco covariables para explicarla; los 79 del Energy Institute quedan como robustez.

**Covariables (decididas el 28 nov):** proporción de fósiles, rentas de recursos, democracia liberal, servicios % PIB y PIB per cápita (control). Importaciones de energía y PM2.5 son extras opcionales. Calidad de vida es una pregunta aparte y no una covariable.
