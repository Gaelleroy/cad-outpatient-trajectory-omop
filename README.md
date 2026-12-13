# CAD Outpatient Utilization - a Longitudinal OMOP/OHDSI Study in R

A reproducible real-world-evidence study on **synthetic EHR data in the OMOP Common
Data Model**, using the OHDSI/HADES toolchain (CDMConnector + DuckDB) and a
longitudinal mixed-effects model. Companion to a claims-based study
([diabetes-utilization-medicare](https://github.com/Gaelleroy/diabetes-utilization-medicare)) - this project shows the
same RWE rigor on **EHR data via the industry OMOP stack**.

> **Data & scope.** Synthetic Synthea EHR data mapped to OMOP CDM (via CDMConnector).
> No inferential validity; a methods demonstration of the OMOP/OHDSI workflow and
> repeated-measures modelling.

## Key result

Among patients with coronary artery disease (CAD), outpatient utilization **declined
~21% per year** over the 5 years following diagnosis (adjusted rate ratio 0.79,
95% CI 0.77-0.82), independent of age and sex. Patients varied substantially in both
baseline utilization and rate of decline (random intercept + slope both retained).

![Utilization trajectory](reports/trajectory.png)

## What this project demonstrates

- **OMOP CDM + DuckDB:** querying a standardized OMOP database as a local
  warehouse-equivalent, using `dplyr`/`dbplyr` (data stays in the database).
- **OHDSI/HADES tooling:** cohort definition with `CDMConnector::generateConceptCohortSet`
  from standard concept IDs.
- **Longitudinal methods:** a Poisson generalized linear mixed model (GLMM) with
  random intercept and slope per patient — repeated measures over follow-up time.
- **Pre-specified analysis:** a protocol committed and tagged (`protocol-v1.0`) before
  results, with a pre-registered model-building ladder and selection rules.

## Study design

- **Data:** synthea-metabolic_syndrome-10k, OMOP CDM v5.3 in DuckDB.
- **Cohort:** coronary arteriosclerosis (concept 317576), 1,048 patients after
  inclusion (>= 1 year follow-up, age >= 18 at entry).
- **Outcome:** outpatient visits (concept 9202) per follow-up year (0-4).
- **Model ladder:** empty model (ICC = 0.57, clustering confirmed) -> + follow-up year
  -> + random slope (kept, LRT p < 2e-16) -> + age & sex. Poisson retained
  (no overdispersion).

## Repository

```
R/00_explore_eunomia.R     # learning the HADES toolchain on Eunomia (GiBleed)
R/01_build_cohort.R        # CAD cohort + longitudinal patient-year dataset
R/02_model_utilization.R   # the mixed-effects model ladder
protocol/PROTOCOL.md       # pre-specified protocol (tagged protocol-v1.0)
reports/                   # Quarto report + trajectory plot
tests/testthat/            # data-quality tests
```

## Reproducibility

- Environment pinned with `renv`.
- Data (the OMOP DuckDB) is **not** committed; it is downloaded via
  `CDMConnector::downloadEunomiaData()` when `R/01_build_cohort.R` runs.
- Data-quality tests in `tests/testthat` (run locally). CI is omitted for this repo
  because the pipeline depends on a large (~800 MB) external OMOP dataset download,
  which is impractical to run on every push.

## Limitations

Synthetic data (no inferential validity); outpatient visits only (no inpatient or
laboratory data in this extract); time modelled as since-diagnosis (Synthea calendar
years span decades).

## Tech

R · CDMConnector · duckdb · dbplyr · lme4 · performance · ggplot2 · renv · Quarto · git

