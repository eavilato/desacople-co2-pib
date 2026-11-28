# Plan de trabajo, 28 de noviembre a 11 de diciembre de 2026

Reorganizado el 28 de noviembre al incorporar las fuentes nuevas y, el mismo día, las cinco covariables con hipótesis fijadas de antemano (`docs/hipotesis.md`) (EIA, Banco Mundial, Penn World Table, EDGAR, FMI, Climate Watch y series de OWID). La descarga, la limpieza y un prototipo de la sensibilidad a la fuente ya quedaron hechos, lo que adelanta un día el bloque de estimación y libera dos días para la explicación con 160 países y la sensibilidad.

Cada día termina con un commit. Las tareas marcadas con **(clave)** son las que no deben recorrerse.

| Día | Tarea | Entregable |
|---|---|---|
| Sáb 28 nov | Instalar R, Quarto y paquetes; `renv::init()`. Fuentes nuevas descargadas, panel unido y prototipo de sensibilidad (hecho). Revisar y aceptar el PR; correr `00` y `01` en la Mac | `renv.lock`, `data/raw/` completo, `panel.rds`, `cobertura_fuentes.csv` |
| Dom 29 nov | **(clave)** Validar el panel: valores atípicos, cortes de serie, comparar fuentes (fósiles EIA contra Energy Institute, CO2 GCB contra EDGAR y EIA). Univariado: CO2 per cápita, crecimiento del PIB y del CO2, proporción de fósiles | `02_exploratorio.R`, 2 figuras, tabla resumen |
| Lun 30 nov | Bivariado: crecimiento CO2 contra PIB; MCO por país y elasticidad agrupada | `03_mco_bootstrap.R` (parte MCO), figura de dispersión |
| Mar 1 dic | Bootstrap por país (remuestrear países completos) para la elasticidad agrupada | IC bootstrap, histograma |
| Mié 2 dic | **(clave)** Programar el muestreador de Gibbs jerárquico (β_i ~ Normal(μ, τ²), prior débil para τ), con la opción de covariables en la media (β_i ~ Normal(γ'z_i, τ²)) desde el inicio | `R/funciones.R::gibbs_jerarquico()` |
| Jue 3 dic | Diagnósticos (trazas, `coda`), gráfico de contracción, probabilidad de desacople por país | Figura de contracción, tabla de clasificación |
| Vie 4 dic | **(clave)** Estudio de simulación: β_i conocidos, error de MCO contra jerárquico | `05_simulacion.R`, tabla de errores |
| Sáb 5 dic | **(clave)** Explicación con 152 países: correr una sola vez H1 a H5 (fósiles, rentas de recursos, democracia, servicios, ingreso) en el modelo jerárquico y el contraste REML con Holm; las cuatro comprobaciones de robustez fijadas | `06_explicacion.R`, tabla de γ, figura de coeficientes |
| Dom 6 dic | Sensibilidad a la fuente de datos, a excluir 2020 y a extender a 2024; México contra pares; pregunta aparte de desacople y bienestar (descriptiva); exploratorio si sobra tiempo: permutación, importaciones de energía, cambio en PM2.5, CO2 de consumo | `07_sensibilidad_fuentes.R`, tabla de sensibilidad, figura de bienestar |
| Lun 7 dic | Borrador del informe: Introducción, Datos, Exploratorio | `report/informe.qmd` |
| Mar 8 dic | Borrador completo (4 a 6 páginas, 5 figuras interpretadas) | PDF del informe |
| Mié 9 dic | Revisión: render limpio desde cero, citas de todas las fuentes, declaración de IA; armar presentación | `slides/presentacion.qmd` |
| Jue 10 dic | Ensayar la presentación de 20 minutos y pulir | Versión final |
| Vie 11 dic | **Entrega** del informe y la presentación | Tag `v1.0` en GitHub |

**Qué se recorta si hay atraso, en este orden:** (1) los extras exploratorios (importaciones de energía, PM2.5, permutación, CO2 de consumo, sectores y NDC); (2) extensión a 2024; (3) la pregunta de bienestar se reduce a una figura. Lo que no se recorta: las hipótesis H1 a H5 con sus robusteces y la tabla de sensibilidad a la fuente.

**Holgura:** si el Gibbs con covariables se atrasa, el 5 de diciembre se corre H1 a H5 con la meta-regresión REML (mismas variables y regla de Holm) y la versión bayesiana pasa al 9.

**Panel (decidido el 28 nov, ampliado el mismo día):** 164 países para estimar la elasticidad; 152 (de los 160 con mezcla de la EIA) con las cinco covariables para explicarla; los 79 del Energy Institute quedan como robustez.

**Covariables (decididas el 28 nov):** proporción de fósiles, rentas de recursos, democracia liberal, servicios % PIB y PIB per cápita (control). Importaciones de energía y PM2.5 son extras opcionales. Calidad de vida es una pregunta aparte y no una covariable.
