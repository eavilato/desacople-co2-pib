# Descarga los datos de Our World in Data a data/raw/.
# Las copias versionadas en el repo son del 27 de noviembre de 2026; correr esto solo para actualizarlas.
urls <- c(
  "owid-co2-data.csv"          = "https://raw.githubusercontent.com/owid/co2-data/master/owid-co2-data.csv",
  "owid-energy-data.csv"       = "https://raw.githubusercontent.com/owid/energy-data/master/owid-energy-data.csv",
  "owid-energy-codebook.csv"   = "https://raw.githubusercontent.com/owid/energy-data/master/owid-energy-codebook.csv"
)
dir.create("data/raw", showWarnings = FALSE, recursive = TRUE)
for (f in names(urls)) download.file(urls[[f]], file.path("data/raw", f), mode = "wb")
