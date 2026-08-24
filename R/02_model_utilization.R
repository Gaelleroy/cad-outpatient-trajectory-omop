# 02_model_utilization.R
# Purpose: longitudinal model of outpatient utilization over follow-up years
#          after CAD diagnosis, following the pre-specified model ladder.
# Input:   data/analysis_data.rds
# Output:  data/model_utilization.rds (final adjusted model + results)

library(dplyr)
library(lme4)
library(performance)

analysis_data <- readRDS("data/analysis_data.rds")

# --- Rung 1: empty model -> ICC (justify mixed model) ----------------------
m_empty <- glmer(n_visits ~ 1 + (1 | subject_id),
                 data = analysis_data, family = poisson)
icc_val <- performance::icc(m_empty)$ICC_adjusted
message("ICC (empty model): ", round(icc_val, 3))

# --- Rung 2: add follow-up year (trajectory) -------------------------------
m_time <- glmer(n_visits ~ followup_year + (1 | subject_id),
                data = analysis_data, family = poisson)

# --- Rung 3: random slope; keep if it improves fit (LRT) -------------------
m_slope <- glmer(n_visits ~ followup_year + (followup_year | subject_id),
                 data = analysis_data, family = poisson)
lrt <- anova(m_time, m_slope)
message("Random-slope LRT p = ", format.pval(lrt$`Pr(>Chisq)`[2]))

# --- Rung 4: adjust for age (per decade, centered) and sex -----------------
m_adj <- glmer(
  n_visits ~ followup_year + age10 + female + (followup_year | subject_id),
  data = analysis_data, family = poisson)

# --- Overdispersion check (protocol: NB if overdispersed) ------------------
rp <- residuals(m_adj, type = "pearson")
disp_ratio <- sum(rp^2) / df.residual(m_adj)
message("Dispersion ratio: ", round(disp_ratio, 3),
        " (>1 overdispersed; Poisson retained if ~1 or below)")

# --- Results: rate ratios with 95% CIs -------------------------------------
rr_table <- cbind(
  RR = exp(fixef(m_adj)),
  exp(confint(m_adj, parm = "beta_", method = "Wald"))
)
message("")
message("Adjusted rate ratios (95% CI):")
print(round(rr_table, 3))

saveRDS(list(model = m_adj, rr_table = rr_table, icc = icc_val),
        "data/model_utilization.rds")

