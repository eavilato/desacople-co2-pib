# Plan de trabajo, 28 de noviembre a 11 de diciembre de 2026

Cada día termina con un commit. Las tareas marcadas con **(clave)** son las que no deben recorrerse.

| Día | Tarea | Entregable |
|---|---|---|
| Sáb 28 nov | Instalar R, Quarto y paquetes; `renv::init()`; abrir el proyecto; **confirmar panel (164 países vs. 79)** | `renv.lock`, repo funcionando |
| Dom 29 nov | **(clave)** Limpieza: panel 2000-2022, quitar agregados (World, continentes), tasas de crecimiento con diferencias de logaritmos | `scripts/01_limpieza.R`, `data/processed/panel.rds`, tabla de cobertura |
| Lun 30 nov | Univariado: CO2 per cápita, crecimiento del PIB y del CO2, proporción de fósiles | 2 figuras y tabla resumen |
| Mar 1 dic | Bivariado: crecimiento CO2 contra PIB; MCO por país y elasticidad agrupada | `03_mco_bootstrap.R` (parte MCO), figura de dispersión |
| Mié 2 dic | Bootstrap por país (remuestrear países completos) para la elasticidad agrupada | IC bootstrap, histograma |
| Jue 3 dic | **(clave)** Programar el muestreador de Gibbs jerárquico (β_i ~ Normal(μ, τ²), prior débil para τ) | `R/funciones.R::gibbs_jerarquico()` |
| Vie 4 dic | Diagnósticos (trazas, `coda`), gráfico de contracción, probabilidad de desacople por país | Figura de contracción, tabla de clasificación |
| Sáb 5 dic | **(clave)** Estudio de simulación: β_i conocidos, error de MCO contra jerárquico | `05_simulacion.R`, tabla de errores |
| Dom 6 dic | Explicación: β_i contra proporción de fósiles, carbón y PIB per cápita; permutación ricos vs. emergentes; México; sensibilidad sin 2020 | `06_explicacion.R`, 1 o 2 figuras |
| Lun 7 dic | Borrador del informe: Introducción, Datos, Exploratorio | `report/informe.qmd` |
| Mar 8 dic | Borrador completo (4 a 6 páginas, 5 figuras interpretadas) | PDF del informe |
| Mié 9 dic | Revisión: render limpio desde cero, citas, declaración de IA; armar presentación | `slides/presentacion.qmd` |
| Jue 10 dic | Ensayar la presentación de 20 minutos y pulir | Versión final |
| Vie 11 dic | **Entrega** del informe y la presentación | Tag `v1.0` en GitHub |

**Holgura:** si el Gibbs se atrasa, el 6 de diciembre se reduce a la parte de México y la permutación; la sensibilidad a 2020 pasa al 9.

**Punto abierto:** la propuesta usa el panel de 164 países para estimar la elasticidad y el subpanel de 79 para explicarla con la mezcla energética. Confirmar antes del 29 de noviembre.
