# Plan de trabajo, 28 de noviembre a 11 de diciembre de 2026

Reorganizado el 28 de noviembre al incorporar las fuentes nuevas (EIA, Banco Mundial, Penn World Table, EDGAR, FMI, Climate Watch y series de OWID). La descarga, la limpieza y un prototipo de la sensibilidad a la fuente ya quedaron hechos, lo que adelanta un día el bloque de estimación y libera dos días para la explicación con 160 países y la sensibilidad.

Cada día termina con un commit. Las tareas marcadas con **(clave)** son las que no deben recorrerse.

| Día | Tarea | Entregable |
|---|---|---|
| Sáb 28 nov | Instalar R, Quarto y paquetes; `renv::init()`. Fuentes nuevas descargadas, panel unido y prototipo de sensibilidad (hecho). Revisar y aceptar el PR; correr `00` y `01` en la Mac | `renv.lock`, `data/raw/` completo, `panel.rds`, `cobertura_fuentes.csv` |
| Dom 29 nov | **(clave)** Validar el panel: valores atípicos, cortes de serie, comparar fuentes (fósiles EIA contra Energy Institute, CO2 GCB contra EDGAR y EIA). Univariado: CO2 per cápita, crecimiento del PIB y del CO2, proporción de fósiles | `02_exploratorio.R`, 2 figuras, tabla resumen |
| Lun 30 nov | Bivariado: crecimiento CO2 contra PIB; MCO por país y elasticidad agrupada | `03_mco_bootstrap.R` (parte MCO), figura de dispersión |
| Mar 1 dic | Bootstrap por país (remuestrear países completos) para la elasticidad agrupada | IC bootstrap, histograma |
| Mié 2 dic | **(clave)** Programar el muestreador de Gibbs jerárquico (β_i ~ Normal(μ, τ²), prior débil para τ) | `R/funciones.R::gibbs_jerarquico()` |
| Jue 3 dic | Diagnósticos (trazas, `coda`), gráfico de contracción, probabilidad de desacople por país | Figura de contracción, tabla de clasificación |
| Vie 4 dic | **(clave)** Estudio de simulación: β_i conocidos, error de MCO contra jerárquico | `05_simulacion.R`, tabla de errores |
| Sáb 5 dic | **(clave)** Explicación con 160 países: β_i contra proporción de fósiles (EIA), carbón, PIB per cápita, industria y gobernanza; robustez con los 79 del Energy Institute | `06_explicacion.R`, 1 o 2 figuras |
| Dom 6 dic | Permutación (con y sin precio al carbono, ricos contra emergentes); México contra pares; sensibilidad a la fuente de datos, a excluir 2020, a extender a 2024 y al CO2 de consumo | `07_sensibilidad_fuentes.R`, tabla de sensibilidad |
| Lun 7 dic | Borrador del informe: Introducción, Datos, Exploratorio | `report/informe.qmd` |
| Mar 8 dic | Borrador completo (4 a 6 páginas, 5 figuras interpretadas) | PDF del informe |
| Mié 9 dic | Revisión: render limpio desde cero, citas de todas las fuentes, declaración de IA; armar presentación | `slides/presentacion.qmd` |
| Jue 10 dic | Ensayar la presentación de 20 minutos y pulir | Versión final |
| Vie 11 dic | **Entrega** del informe y la presentación | Tag `v1.0` en GitHub |

**Qué se recorta si hay atraso, en este orden:** (1) sectores de Climate Watch y metas de las NDC como grupo; (2) extensión a 2024; (3) CO2 de consumo; (4) control de temperatura. Lo que no se recorta: sensibilidad a la fuente del CO2 y del PIB (una tabla), y la explicación con 160 países.

**Holgura:** si el Gibbs se atrasa, el 5 de diciembre se reduce a la regresión con la proporción de fósiles y el PIB per cápita, y la permutación pasa al 9.

**Panel (decidido el 28 nov, ampliado el mismo día):** 164 países para estimar la elasticidad; 160 para explicarla con la mezcla energética de la EIA (antes 79); los 79 del Energy Institute quedan como robustez.
