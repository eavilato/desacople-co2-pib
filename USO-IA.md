# Registro de uso de herramientas de IA

Registro detallado del uso de herramientas de IA. En el informe la declaración es un párrafo breve de los Apéndices (Código y material complementario); el detalle está aquí.

## Resumen

Claude (Anthropic) escribió, a partir de mis instrucciones, la mayor parte del código R, de los documentos y de la redacción del informe y las diapositivas. Lo hizo en ramas `claude/*` que fusioné en `main` como los PR 1 a 32 (los commits llevan «Co-Authored-By: Claude»). Usé agentes de Claude (el «revisor estadístico» de Vera) y una revisión con Codex (OpenAI) para auditar el proyecto contra la rúbrica del curso; los hallazgos que elegí aplicar se corrigieron en los PR 14 a 32. Soy responsable de todo el contenido.

## Decisiones del autor

- Tema y enfoque: elegí estudiar el desacople entre CO₂ y PIB por país entre las opciones comparadas (27 nov).
- Fuentes y muestras: pedí incorporar las fuentes A y B y fijé el panel de 164 países para estimar y 79 para explicar (28 nov).
- Covariables: elegí las cinco covariables del cribado y dejé el bienestar como pregunta aparte (28 nov).
- Calendario: fijé la entrega para el jueves 10 de diciembre y recalendaricé el plan (PR 4).
- Formato: elegí la versión simplificada como plantilla del informe final (PR 12 y 13).
- Alcance: decidí descartar las versiones previas y rehacer el proyecto solo con métodos del temario, quitando REML, Holm, meta-regresión, el modelo jerárquico con covariables y los análisis extra (PR 15).
- Auditorías: encargué cada auditoría y decidí qué hallazgos aplicar y en qué orden (PR 14, 16 a 19, 21 a 30 y 32).
- Bootstrap por bloques: pedí agregarlo como análisis de sensibilidad en un apéndice y no como análisis principal (PR 22).
- Cada cambio entró a `main` solo cuando yo fusioné el PR.

## Registro

| Fecha | Herramienta | Para qué | Qué revisé o cambié yo |
|---|---|---|---|
| 2026-11-27 | Claude (Anthropic) | Comparar opciones de proyecto, diseño, propuesta y estructura inicial del repositorio | Elegí la opción y el enfoque |
| 2026-11-28 | Claude (Anthropic) | Revisión de fuentes de datos adicionales; descarga de 8 fuentes nuevas; scripts de descarga, limpieza y sensibilidad; diccionario de datos; actualización del plan, el diseño y la propuesta | Pedí incorporar las fuentes A y B y aprobé el PR |
| 2026-11-28 | Claude (Anthropic) | Cribado de 38 covariables candidatas; hipótesis fijadas de antemano; datos de bienestar y contaminación; actualización de documentos | Elegí las cinco covariables y dejé bienestar como pregunta aparte |
| 2026-12-01 a 2026-12-08 | Claude (Anthropic) | Versiones previas del análisis, del informe y de las diapositivas (descartadas el 8 de diciembre por salirse del temario) | Revisé los resultados y decidí rehacer el proyecto |
| 2026-12-08 | Claude (Anthropic) | Rehacer el proyecto desde cero solo con métodos del temario y la rúbrica del profesor: se eliminaron los análisis fuera del temario, se reescribieron los scripts 01 a 05, el informe, las diapositivas y los documentos | Pedí quitar todo lo fuera del temario; corrí los scripts en mi Mac y revisé el render |
| 2026-12-08 y 09 | Claude (Anthropic) | Corregir hallazgos de tres auditorías (PRs 16 a 19): proporción de fósiles mayor a 100 %, regla de limpieza de salud, educación y pruebas exploratorias, comparación territorial contra consumo en los mismos países, legibilidad de las figuras, CO₂ con subíndice, bienestar 2015-2022, tabla de economías excluidas, declaración de IA a los Apéndices y aclaración de que la elasticidad agrupada no tiene efectos fijos | Aprobé cada corte de correcciones y revisé el render |
| 2026-12-09 | Claude (Anthropic) | Correlaciones entre ingreso, educación, salud y bienestar (script 05 y tabla del informe), propuesta actualizada con lo que se hizo y retoques de redacción (IDH, economías, cita de Chihara, pendiente agrupada) | Pedí estos cambios y aprobé el PR |
| 2026-12-09 | Claude (Anthropic) | Bootstrap por bloques móviles para la elasticidad por país como sensibilidad (script 06, Apéndice C), con autocorrelación de residuos y simulación de cobertura | Pedí integrarlo como apéndice y aprobé el PR |
| 2026-12-09 | Claude (Anthropic) | Correcciones de la cuarta auditoría: Figuras 2 y 5 guardadas al ancho impreso, código R en un documento aparte (`report/codigo.qmd`), correlaciones con la elasticidad directa, elasticidad con efectos fijos de país y año, tamaño efectivo de muestra del Gibbs y Tabla 6 dentro del margen | Pedí estas correcciones y aprobé el PR |
| 2026-12-06 a 2026-12-09 | Claude (agente «revisor estadístico» de Vera) y Codex (OpenAI) | Auditorías del proyecto contra la rúbrica del curso: revisiones del 6 de diciembre, revisión del PR 15 el 8 de diciembre, cuatro auditorías desde cero el 8 y 9 de diciembre, una revisión de redacción el 9 de diciembre y una auditoría con Codex el 9 de diciembre | Encargué cada auditoría y elegí qué hallazgos corregir |
| 2026-12-09 | Claude (Anthropic) | Cuatro preguntas en el informe y ajustes de la auditoría de rúbrica (PR 21); correcciones de la auditoría final y de la segunda y tercera auditorías finales, con el material complementario en un documento aparte (PR 23, 24 y 26); mejoras en la interpretación de resultados (PR 25) | Pedí estas correcciones y aprobé cada PR |
| 2026-12-09 | Claude (Anthropic) | Redacción del informe para un lector nuevo a partir de la revisión de redacción: hallazgos de prioridad alta (PR 28), media (PR 29) y baja (PR 30) | Pedí estas correcciones y aprobé cada PR |
| 2026-12-10 | Claude (Anthropic) | Quinta auditoría y correcciones de prioridad media: figuras más legibles y cifras del informe calculadas en un script (PR 32) | Pedí estas correcciones y aprobé el PR |
| 2026-12-10 | Claude (Anthropic) | Revisión de esta declaración contra el historial del repositorio y redacción del párrafo de uso de IA del informe | Pedí la revisión y aprobé el texto |
