# 01_build_cohort.R
# Purpose: build the longitudinal patient-year analysis dataset for the
#          CAD outpatient-utilization study (OMOP CDM, DuckDB).
# Output:  data/analysis_data.rds (one row per patient per follow-up year).

library(CDMConnector)
library(duckdb)
library(dplyr)
library(tidyr)

# --- Connect to the OMOP CDM (DuckDB) --------------------------------------
db_path <- file.path(getwd(), "data", "synthea", "metabolic.duckdb")
con <- dbConnect(duckdb::duckdb(), dbdir = db_path)
cdm <- cdmFromCon(con, cdmSchema = "main", writeSchema = "main")

# --- Generate CAD cohort (coronary arteriosclerosis, concept 317576) -------
cdm <- generateConceptCohortSet(
  cdm = cdm, conceptSet = list(cad = 317576L),
  name = "cad_cohort", overwrite = TRUE)

# --- Outpatient visits (9202) per patient per follow-up year (0-4) ---------
visit_counts <- cdm$cad_cohort |>
  inner_join(cdm$visit_occurrence, by = c("subject_id" = "person_id")) |>
  filter(visit_concept_id == 9202, visit_start_date >= cohort_start_date) |>
  mutate(followup_year = floor(as.numeric(visit_start_date - cohort_start_date) / 365.25)) |>
  filter(followup_year >= 0, followup_year <= 4) |>
  group_by(subject_id, followup_year) |>
  summarise(n_visits = n(), .groups = "drop") |>
  collect()

# --- Patients with >= 1 year follow-up; their eligible years ---------------
patient_fu <- cdm$cad_cohort |>
  mutate(followup_years = as.numeric(cohort_end_date - cohort_start_date) / 365.25) |>
  filter(followup_years >= 1) |>
  select(subject_id, cohort_start_date, followup_years) |>
  collect()

# --- Build complete patient-year grid, fill true zeros ---------------------
grid <- patient_fu |>
  mutate(max_year = pmin(floor(followup_years), 4)) |>
  rowwise() |>
  mutate(followup_year = list(0:max_year)) |>
  unnest(followup_year) |> ungroup() |>
  select(subject_id, cohort_start_date, followup_year)

analysis_data <- grid |>
  left_join(visit_counts, by = c("subject_id", "followup_year")) |>
  mutate(n_visits = coalesce(n_visits, 0L))

# --- Covariates: age at entry, sex -----------------------------------------
demographics <- cdm$person |>
  select(person_id, year_of_birth, gender_concept_id) |> collect()

analysis_data <- analysis_data |>
  left_join(demographics, by = c("subject_id" = "person_id")) |>
  mutate(
    age_at_entry = as.numeric(format(cohort_start_date, "%Y")) - year_of_birth,
    female = gender_concept_id == 8532) |>
  filter(age_at_entry >= 18) |>            # exclude implausible ages (data artifacts)
  mutate(age10 = (age_at_entry - mean(age_at_entry)) / 10) |>
  select(subject_id, followup_year, n_visits, age_at_entry, age10, female)

saveRDS(analysis_data, "data/analysis_data.rds")
message("Saved analysis_data.rds: ", nrow(analysis_data), " patient-years, ",
        length(unique(analysis_data$subject_id)), " patients")

cdmDisconnect(cdm)

