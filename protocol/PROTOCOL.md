# Protocol: Longitudinal Outpatient Utilization in Coronary Artery Disease

**Project 2 - OMOP/OHDSI EHR study (synthetic data).** Version 1.0.
Pre-specified before analysis. Data: synthea-metabolic_syndrome-10k (OMOP CDM, DuckDB).

## Background & objective
Estimate how outpatient healthcare utilization evolves over time following a
diagnosis of coronary artery disease (CAD), using a longitudinal repeated-measures
model. Methods demonstration on synthetic EHR data; no inferential validity.

## Design
Retrospective longitudinal cohort. Unit of analysis: one row per patient per
follow-up year (repeated measures).

## Population
- **Cohort entry:** first occurrence of Coronary arteriosclerosis (concept 317576)
  and descendants, generated with generateConceptCohortSet.
- **Inclusion:** valid observation period covering entry; at least 1 year of
  post-entry follow-up.
- **Exclusion:** zero-length observation period; no post-entry follow-up.

## Predictor of interest
- **Follow-up time:** whole years since cohort entry (0,1,2,...), capped at 5 years.
  This within-patient time variable is the trajectory axis (NOT calendar year, which
  in Synthea spans many decades).

## Outcome
- Count of **outpatient visits** (visit_concept_id 9202) within each follow-up year.

## Covariates
- Age at cohort entry; sex.

## Statistical analysis (framework and pre-specified decision rules)
The final model is not fixed in advance; it is selected by the rules below, so the
*decision logic* is pre-registered even though the specific model is data-driven.

1. **Empty (null) model:** visits ~ 1 + (1 | person_id). Estimate the ICC to confirm
   meaningful between-patient clustering and justify the mixed-effects approach.
2. **Add time:** visits ~ follow_up_year + (1 | person_id). Primary trajectory estimate.
3. **Random slope:** add (follow_up_year | person_id); retain only if it converges
   and improves fit (likelihood-ratio test / AIC).
4. **Adjust:** add age at entry and sex.

**Distribution:** counts modelled with Poisson vs. negative binomial, selected by
overdispersion diagnostics (variance/mean, dispersion test). NB used if overdispersed.

**Reporting:** the follow-up-year rate ratio (utilization trend over time) with 95% CI,
plus the ICC and the selected random-effects structure.

**Sensitivity:** GEE (exchangeable working correlation) as an alternative approach to
within-patient correlation.

## Data quality
- Unique patient-year rows; non-negative integer visit counts; no missing key fields;
  cohort size and follow-up distribution confirmed before modelling.

## Limitations
- Synthetic data (no inferential validity).
- Synthea calendar years span decades; time modelled as since-entry, not calendar.
- No inpatient visits or laboratory measurements in this extract; outcome limited to
  outpatient visits.

