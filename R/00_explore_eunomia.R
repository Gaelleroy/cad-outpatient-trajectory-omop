# 00_explore_eunomia.R
# Purpose: learn the OHDSI/HADES toolchain on the Eunomia synthetic OMOP CDM.
# Not part of the main study - a training/exploration script.

library(CDMConnector)
library(duckdb)
library(dplyr)

# --- Download Eunomia (synthetic OMOP CDM) if needed ------------------------
Sys.setenv(EUNOMIA_DATA_FOLDER = file.path(getwd(), "data", "eunomia"))
if (!eunomiaIsAvailable()) downloadEunomiaData()

# --- Connect and wrap as a CDM reference -----------------------------------
con <- dbConnect(duckdb::duckdb(), dbdir = eunomiaDir())
cdm <- cdmFromCon(con, cdmSchema = "main", writeSchema = "main")

# --- Inspect: patient count and most common conditions ---------------------
message("Persons: ", cdm$person |> count() |> pull(n))

top_conditions <- cdm$condition_occurrence |>
  group_by(condition_concept_id) |>
  summarise(n = n(), .groups = "drop") |>
  arrange(desc(n)) |>
  head(15) |>
  left_join(cdm$concept, by = c("condition_concept_id" = "concept_id")) |>
  select(condition_concept_id, concept_name, n) |>
  collect()
print(top_conditions)

# --- Build a cohort with a HADES tool (learning target: acute bronchitis) ---
cdm <- generateConceptCohortSet(
  cdm = cdm,
  conceptSet = list(bronchitis = 260139L),
  name = "bronchitis_cohort",
  overwrite = TRUE
)
message("Bronchitis cohort size: ", cdm$bronchitis_cohort |> count() |> pull(n))

# --- Clean up --------------------------------------------------------------
cdmDisconnect(cdm)

