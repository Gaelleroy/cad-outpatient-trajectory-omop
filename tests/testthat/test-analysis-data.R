# test-analysis-data.R
# Data-quality tests for the longitudinal analysis dataset.

library(testthat)

root <- rprojroot::find_root(rprojroot::is_rstudio_project)
ad <- readRDS(file.path(root, "data", "analysis_data.rds"))

test_that("one row per patient per follow-up year (no duplicates)", {
  expect_equal(nrow(ad), nrow(dplyr::distinct(ad, subject_id, followup_year)))
})

test_that("follow-up year is within 0-4", {
  expect_true(all(ad$followup_year >= 0 & ad$followup_year <= 4))
})

test_that("visit counts are non-negative integers, no missing", {
  expect_false(any(is.na(ad$n_visits)))
  expect_true(all(ad$n_visits >= 0))
  expect_true(all(ad$n_visits == floor(ad$n_visits)))
})

test_that("age at entry is plausible (>= 18) with no missing", {
  expect_false(any(is.na(ad$age_at_entry)))
  expect_true(all(ad$age_at_entry >= 18))
})

test_that("sex is a clean logical with no missing", {
  expect_type(ad$female, "logical")
  expect_false(any(is.na(ad$female)))
})

test_that("cohort size is in the expected range", {
  n_patients <- length(unique(ad$subject_id))
  expect_gt(n_patients, 900)
  expect_lt(n_patients, 1200)
})

