# Fuentes de datos y diccionario

Actualizado el 28 de noviembre de 2026 (covariables y bienestar agregados el mismo día). Todas las fuentes se descargan con `scripts/00_descargar_datos.R` y se unen en `scripts/01_limpieza.R`. La revisión completa de fuentes (incluidas las que se descartaron) está en la carpeta del proyecto, `fuentes-adicionales/revision-fuentes-datos.md`.

## Muestras

| Muestra | Países | Criterio | Uso |
|---|---|---|---|
| Principal | 164 | CO2 (Global Carbon Budget) y PIB (Maddison) completos y positivos de 2000 a 2022 | Elasticidad por país, modelo jerárquico, simulación |
| Explicación | 160 | Las 164 con proporción de fósiles de la EIA completa de 2000 a 2022 (faltan Afganistán, Gambia, Montenegro y Serbia) | Explicar β_i con la mezcla energética y covariables |
| Robustez | 79 | Las 164 con mezcla del Energy Institute completa (cerca del 80% de la población mundial) | Repetir la explicación con la fuente original del diseño |

La lista de países de cada muestra se guarda en `output/tables/paises_muestras.csv`, y la cobertura de cada variable en `output/tables/cobertura_fuentes.csv`.

## Fuentes

| Archivo en `data/raw/` | Fuente | Licencia | Años | Para qué se usa |
|---|---|---|---|---|
| `owid-co2-data.csv` | Our World in Data, CO2 and GHG (Global Carbon Budget, Maddison Project) | CC BY 4.0 | 1750-2024 | CO2 territorial y de consumo, PIB, población (base) |
| `owid-energy-data.csv`, `owid-energy-codebook.csv` | Our World in Data, Energy (Energy Institute, Ember, EIA) | CC BY 4.0 | 1900-2025 | Mezcla energética del subpanel de 79, electricidad fósil |
| `eia-intl-energia.csv` | U.S. EIA, International Energy Data (descarga masiva `INTL.zip`) | Dominio público | 1949-2024 | Mezcla de energía primaria para 160 países; CO2 alternativo |
| `wb-wdi-wgi.csv`, `wb-paises.csv` | Banco Mundial, World Development Indicators y Worldwide Governance Indicators | CC BY 4.0 | 1990-2025 | Covariables estructurales e institucionales; PIB y CO2 (EDGAR) alternativos |
| `pwt110.csv` | Penn World Table 11.0 (Groningen Growth and Development Centre) | CC BY 4.0 | 1990-2023 | PIB real `rgdpna` para sensibilidad; capital humano |
| `edgar-co2-fosil-totales.csv`, `edgar-co2-fosil-por-sector.csv` | EDGAR 2026, Joint Research Centre (IEA-EDGAR CO2) | CC BY-NC-ND 4.0 (uso académico permitido, sin modificar el archivo original) | 1970-2025 | CO2 alternativo y por sector IPCC |
| `imf-weo.csv` | FMI, World Economic Outlook (DataMapper) | Uso libre con cita | 1980-2031 (desde 2026 son proyecciones, no se usan) | Tercera fuente de crecimiento del PIB |
| `owid-grapher-politica-clima.csv` | OWID grapher: Dolphin y Merkle (precio del carbono), Copernicus ERA5 (temperatura), V-Dem (democracia), UNEP (subsidios) | CC BY 4.0 (V-Dem CC BY-SA 4.0) | 1990-2025 | Política climática, clima, instituciones |
| `climatewatch-emisiones-sector.csv` | Climate Watch (WRI), emisiones históricas, fuente 274 | CC BY 4.0 | 1990-2023 | Participación de sectores en el CO2 |
| `climatewatch-ndc.csv` | Climate Watch, contenido de las NDC | CC BY 4.0 | Corte 2026 | Tipo y año de la meta climática (grupos) |
| `extras-bienestar.csv` | WDI (réplica de open-numbers en GitHub, 18 oct 2026): `EG.IMP.CONS.ZS`, `EN.ATM.PM25.MC.M3`, `SP.DYN.LE00.IN`, `SH.DYN.MORT`; IDH del PNUD (réplica de Gapminder) | CC BY 4.0 | 1990-2024 | Extras exploratorios y pregunta de bienestar |
| `cribado-wdi.csv` | WDI (réplica de open-numbers en GitHub, descargada el 8 dic 2026): `EG.ELC.RNEW.ZS`, `SP.POP.65UP.TO.ZS`, `EN.POP.DNST`, `EG.CFT.ACCS.ZS`, `SH.XPD.CHEX.PC.CD`, `SI.POV.GINI`, `EN.GHG.CH4.MT.CE.AR5`, `EN.GHG.ALL.MT.CE.AR5`, `AG.LND.FRST.ZS` | CC BY 4.0 | 2000-2022 | Solo el cribado de covariables (`scripts/13_cribado_covariables.R`) |

**Control de calidad.** La esperanza de vida de República Centroafricana en la réplica tiene saltos imposibles (14.7 años en 2009, 18.8 en 2022); `scripts/01_limpieza.R` descarta para ese país la esperanza de vida, la mortalidad de menores de 5 años y el IDH (regla: tres o más años a más de 10 años de la mediana de sus vecinos).

## Diccionario del panel (`data/processed/panel.rds`)

Una fila por país y año, de 2000 a 2024. Las tasas `crec_*` son diferencias de logaritmos respecto al año anterior (0.05 ≈ 5%).

| Variable | Descripción | Unidad | Fuente |
|---|---|---|---|
| `iso3c`, `pais`, `year` | Código ISO, nombre, año | | OWID |
| `muestra_164`, `muestra_160`, `muestra_79` | Pertenencia a cada muestra | lógico | Calculado |
| `poblacion` | Población | personas | OWID |
| `pib_maddison` | PIB real (PPA, dólares internacionales de 2011) | USD | Maddison vía OWID |
| `pib_wdi` | PIB a precios constantes de 2015 | USD | WDI `NY.GDP.MKTP.KD` |
| `pib_pwt` | PIB real con tasas de cuentas nacionales | millones USD constantes | PWT `rgdpna` |
| `pib_pc_ppa` | PIB per cápita PPA, constante 2021 | USD | WDI `NY.GDP.PCAP.PP.KD` |
| `crec_pib_fmi` | Crecimiento real del PIB (convertido a log) | | FMI `NGDP_RPCH` |
| `co2_gcb` | CO2 fósil territorial | Mt | Global Carbon Budget vía OWID |
| `co2_consumo` | CO2 basado en consumo | Mt | Global Carbon Budget vía OWID |
| `co2_carbon`, `co2_petroleo`, `co2_gas` | CO2 por combustible | Mt | OWID |
| `co2_eia` | CO2 por consumo de energía | Mt | EIA |
| `co2_edgar` | CO2 fósil total | Mt | EDGAR 2026 |
| `co2_edgar_wdi` | CO2 (EDGAR, AR5) publicado por el Banco Mundial | Mt CO2e | WDI `EN.GHG.CO2.MT.CE.AR5` |
| `co2_cw` | CO2 total sin uso de suelo | Mt | Climate Watch |
| `fosil_pct_eia`, `carbon_pct_eia`, `gas_pct_eia`, `petroleo_pct_eia`, `nuclear_pct_eia`, `renov_pct_eia` | Proporción en la energía primaria | % | EIA |
| `energia_eia_qbtu` | Consumo de energía primaria | cuatrillones de Btu | EIA |
| `exportador_energia` | Producción entre consumo de energía (más de 1 es exportador neto) | razón | EIA |
| `fosil_pct_ei`, `carbon_pct_ei`, `renov_pct_ei`, `nuclear_pct_ei` | Proporción en la energía primaria | % | Energy Institute vía OWID |
| `fosil_elec_pct`, `carbon_intens_elec` | Electricidad de fósiles; intensidad de carbono de la electricidad | %, gCO2/kWh | Ember y Energy Institute vía OWID |
| `energia_pc_kwh`, `energia_por_pib_kwh` | Energía per cápita y por unidad de PIB | kWh | OWID |
| `urbano_pct`, `industria_pct`, `manufactura_pct`, `servicios_pct`, `agricultura_pct` | Urbanización y estructura del PIB | % | WDI |
| `comercio_pct`, `export_comb_pct`, `ied_pct` | Comercio, exportación de combustibles, inversión extranjera | % | WDI |
| `rentas_recursos_pct` | Rentas de recursos naturales | % del PIB | WDI |
| `intensidad_energia` | Energía por unidad de PIB PPA | MJ/USD 2021 | WDI |
| `elec_fosil_pct_wdi`, `renov_final_pct` | Electricidad fósil; renovables en el consumo final | % | WDI |
| `empleo_industria_pct` | Empleo en la industria | % | WDI |
| `gob_efectividad`, `gob_regulacion`, `gob_estado_derecho`, `gob_corrupcion`, `gob_voz`, `gob_estabilidad` | Indicadores de gobernanza (estimación, media 0, desv. 1) | índice | WGI |
| `capital_humano` | Índice de capital humano | índice | PWT |
| `precio_carbono` | Precio del carbono ponderado por emisiones | USD 2021/tCO2e | Dolphin y Merkle vía OWID |
| `anomalia_temp` | Anomalía de temperatura anual | °C | Copernicus ERA5 vía OWID |
| `democracia_liberal`, `democracia_electoral` | Índices de democracia | 0 a 1 | V-Dem vía OWID |
| `subsidios_fosiles_pct` | Subsidios a combustibles fósiles (desde 2010) | % del PIB | UNEP vía OWID |
| `sector_electricidad_pct`, `sector_transporte_pct`, `sector_manufactura_pct`, `sector_edificios_pct` | Participación del sector en el CO2 | % | Climate Watch |
| `importaciones_energia_pct` | Importaciones netas de energía (negativo = exportador neto) | % del uso | WDI |
| `pm25` | Exposición media a PM2.5 | µg/m³ | WDI |
| `esperanza_vida`, `mortalidad_menores5` | Esperanza de vida al nacer; mortalidad de menores de 5 | años; por 1,000 nacidos vivos | WDI |
| `idh` | Índice de Desarrollo Humano | 0 a 1 | PNUD |

## Covariables por país (`output/tables/covariables_pais.csv`)

Una fila por país de los 164, definida en `docs/hipotesis.md`. Son promedios de 2000 a 2022 con los años disponibles, y los cambios se calculan como el promedio 2020-22 menos el promedio 2000-02. `muestra_principal` marca los 152 países con las cinco covariables de H1 a H5.

| Columna | Uso | Países |
|---|---|---|
| `fosil_pct_eia`, `rentas_recursos_pct`, `democracia_liberal`, `servicios_pct`, `log_pib_pc_ppa` | H1 a H5 | 163, 162, 161, 162, 159 |
| `fosil_pct_ei` | Robustez de H1 | 79 |
| `importaciones_energia_pct`, `cambio_pm25` | Extras exploratorios | 139, 162 |
| `esperanza_vida_2000`, `cambio_esperanza_vida`, `cambio_log_mortalidad5`, `idh_2000`, `cambio_idh` | Pregunta de bienestar | 163, 163, 162, 153, 153 |
| `crec_co2`, `crec_co2_cons`, `crec_co2_eia`, `crec_co2_edgar`, `crec_co2_wdi` | Crecimiento del CO2 según cada fuente | log | Calculado |
| `crec_pib`, `crec_pib_wdi`, `crec_pib_pwt`, `crec_pob` | Crecimiento del PIB y de la población | log | Calculado |

`data/processed/ndc.csv` tiene una fila por país con el tipo de contribución, el tipo y año de la meta de GEI y el tipo de compromiso.

## Cobertura en los 164 países

Países con la serie completa en el periodo indicado (de `output/tables/cobertura_fuentes.csv`):

| Variable | Fuente | Años | Países |
|---|---|---|---|
| CO2 y PIB base | GCB y Maddison | 2000-2022 | 164 |
| Proporción de fósiles | EIA | 2000-2022 | 160 |
| Proporción de fósiles | Energy Institute | 2000-2022 | 79 |
| Electricidad fósil | Ember / EI | 2000-2022 | 163 |
| CO2 de consumo | GCB | 2000-2022 | 117 |
| PIB | Banco Mundial | 2000-2022 / 2000-2024 | 160 / 159 |
| PIB | Penn World Table | 2000-2022 | 160 |
| Crecimiento del PIB | FMI | 2000-2024 | 154 |
| CO2 | EDGAR 2026 | 2000-2024 | 161 |
| CO2 | EIA | 2000-2022 | 161 |
| PIB per cápita PPA | Banco Mundial | 2000-2022 | 158 |
| Industria / manufactura | Banco Mundial | 2000-2022 | 146 / 132 |
| Urbanización / comercio | Banco Mundial | 2000-2022 | 163 / 139 |
| Intensidad energética / rentas | Banco Mundial | 2000-2021 | 161 / 153 |
| Efectividad del gobierno / Estado de derecho | WGI | 2002-2022 | 161 / 163 |
| Anomalía de temperatura | ERA5 | 2000-2022 | 158 |
| Precio del carbono | Dolphin y Merkle | 2000-2022 | 164 (solo 25 con precio mayor que cero en 2022) |
| Democracia liberal | V-Dem | 2000-2022 | 160 |
| Subsidios fósiles | UNEP | 2010-2022 | 136 |
| Sectores del CO2 | Climate Watch | 2000-2022 | 159 a 162 |
| Servicios % PIB | Banco Mundial | 2000-2022 | 146 |
| Importaciones netas de energía | Banco Mundial | 2000-2022 | 118 |
| PM2.5 | Banco Mundial | 2000-2022 | 162 |
| Esperanza de vida / mortalidad de menores de 5 | Banco Mundial | 2000-2022 | 163 / 162 |
| IDH | PNUD | 2000-2022 | 152 |

## Acceso y reproducibilidad

- Desde una computadora normal todas las fuentes se descargan sin clave con `scripts/00_descargar_datos.R`. El script no vuelve a descargar lo que ya existe; para forzar, cambiar `FORZAR <- TRUE`.
- Los archivos de `data/raw/` se versionan para que el análisis sea reproducible aunque una fuente cambie o se caiga. Copia del 27 y 28 de noviembre de 2026.
- Avisos: el FMI publica proyecciones (se descartan años después de 2025); los WGI antes de 2002 son bienales; EDGAR trae una fila por país con códigos propios para algunos territorios (se usa el código ISO3).

## Citas

- Our World in Data (2026). *CO2 and Greenhouse Gas Emissions* y *Energy* datasets. github.com/owid/co2-data, github.com/owid/energy-data.
- Friedlingstein, P. et al. Global Carbon Budget (edición usada por OWID). *Earth System Science Data*.
- Bolt, J. y van Zanden, J. L. (2024). Maddison Project Database 2023.
- Energy Institute (2026). *Statistical Review of World Energy*.
- U.S. Energy Information Administration (2026). *International Energy Data*. eia.gov/international.
- World Bank (2026). *World Development Indicators* y *Worldwide Governance Indicators*. data.worldbank.org.
- Feenstra, R. C., Inklaar, R. y Timmer, M. P. (2015). The Next Generation of the Penn World Table. *American Economic Review*, 105(10). Versión 11.0, www.ggdc.net/pwt.
- Crippa, M. et al. (2026). *EDGAR 2026 GHG emissions*. European Commission, Joint Research Centre.
- International Monetary Fund (2026). *World Economic Outlook database* (DataMapper), consulta de noviembre de 2026.
- Dolphin, G. y Merkle, M. (2024). World Carbon Pricing Database, procesado por Our World in Data.
- Copernicus Climate Change Service (2026). ERA5, procesado por Our World in Data.
- Coppedge, M. et al. (2026). V-Dem Dataset (versión 2026), procesado por Our World in Data.
- UNEP (2026). Indicador ODS 12.c.1, subsidios a combustibles fósiles.
- World Resources Institute (2026). Climate Watch, historical emissions y NDC content. climatewatchdata.org.
- UNDP (2025). *Human Development Report*, series del IDH; réplica de Gapminder (github.com/open-numbers/ddf--gapminder--systema_globalis).
- Réplica de los WDI: github.com/open-numbers/ddf--open_numbers--world_development_indicators.
- Martínez, L. R. (2022). How Much Should We Trust the Dictator's GDP Growth Estimates? *Journal of Political Economy*, 130(10).
