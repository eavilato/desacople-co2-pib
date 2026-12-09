# Fuentes de datos

Copias descargadas el 27 y 28 de noviembre de 2026 en `data/raw/`; `scripts/00_descargar_datos.R` las reproduce sin clave de acceso.

| Archivo | Fuente | Variables usadas | Licencia |
|---|---|---|---|
| `owid-co2-data.csv` | Our World in Data (Global Carbon Budget, Maddison Project) | CO2 territorial y de consumo, PIB, población | CC BY 4.0 |
| `eia-intl-energia.csv` | U.S. EIA, International Energy Data | Energía primaria por combustible (proporción de fósiles) | Dominio público |
| `wb-pib-pc-ppa.csv`, `wb-paises.csv` | Banco Mundial, WDI (`NY.GDP.PCAP.PP.KD`) | PIB per cápita PPA | CC BY 4.0 |
| `pwt110-capital-humano.csv` | Penn World Table 11.0 | Índice de capital humano (`hc`) | CC BY 4.0 |
| `bienestar-wdi-idh.csv` | Réplica de los WDI (open-numbers) y Gapminder | Esperanza de vida, mortalidad de menores de 5, IDH del PNUD | CC BY 4.0 |
| `owid-cantril-ladder.csv` | World Happiness Report (Gallup) vía Our World in Data | Escalera de Cantril | CC BY 4.0 |

**Muestra:** países con CO2 y PIB positivos los 23 años de 2000 a 2022. **Calidad:** la serie de esperanza de vida de República Centroafricana tiene saltos imposibles en la réplica de los WDI; se descartan para ese país las series de esperanza de vida, mortalidad e IDH (`scripts/01_limpieza.R`).
