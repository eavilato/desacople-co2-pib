# Fuentes de datos

Copias descargadas el 27 y 28 de noviembre de 2026 en `data/raw/`; `scripts/00_descargar_datos.R` las reproduce sin clave de acceso.

| Archivo | Fuente | Variables usadas | Licencia |
|---|---|---|---|
| `owid-co2-data.csv` | Our World in Data (Global Carbon Budget, Maddison Project) | CO₂ territorial y de consumo, PIB, población | CC BY 4.0 |
| `eia-intl-energia.csv` | U.S. EIA, International Energy Data | Energía primaria por combustible (proporción de fósiles) | Dominio público |
| `wb-pib-pc-ppa.csv`, `wb-paises.csv` | Banco Mundial, WDI (`NY.GDP.PCAP.PP.KD`) | PIB per cápita PPA | CC BY 4.0 |
| `pwt110-capital-humano.csv` | Penn World Table 11.0 | Índice de capital humano (`hc`) | CC BY 4.0 |
| `bienestar-wdi-idh.csv` | Réplica de los WDI (open-numbers) y Gapminder | Esperanza de vida, mortalidad de menores de 5, IDH del PNUD | CC BY 4.0 |
| `owid-cantril-ladder.csv` | World Happiness Report (Gallup) vía Our World in Data | Escalera de Cantril | CC BY 4.0 |

**Muestra:** países con CO₂ y PIB positivos los 23 años de 2000 a 2022. **Calidad:**

- La serie de esperanza de vida de República Centroafricana tiene saltos imposibles en la réplica de los WDI. La regla (`scripts/01_limpieza.R`) marca un año como salto si se aleja más de 10 años de la mediana de sus vecinos (±2 años), se aplica desde 2000 y descarta un país con 3 o más saltos. Solo cae República Centroafricana: se descartan para ese país la esperanza de vida, la mortalidad e IDH. Haití, Somalia y Sudán del Sur tienen un salto aislado (crisis reales) y se conservan. Antes la regla empezaba en 1990 y descartaba también Bosnia, Somalia y Sudán del Sur por guerras y hambrunas reales.
- Proporción de fósiles: en la EIA, "renewables and other" incluye el comercio neto de electricidad, que es negativo en los exportadores; con el total de la EIA como denominador, 193 países-año pasaban de 100 % (máximo 108 %; Polonia, Israel y Turkmenistán en promedio). El denominador es fósiles + nuclear + la parte positiva de renovables y otros, y la proporción queda entre 0 y 100 %.
