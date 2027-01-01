# Regression checks on the repository's Yongdam gauge-flow example.
# Run from repository root with Rscript tests/rrmse-regression.R.
source("R/rrmse.R")
data <- read.csv("script/data/prcp-flow.csv", header=FALSE)
obs <- data$V2[substr(data$V3, 1, 4) == "2001"]
stopifnot(length(obs) == 365, all(is.finite(obs)), all(obs >= 0), mean(obs) > 0)
sim <- obs * 1.10

check_equal <- function(x, y) stopifnot(isTRUE(all.equal(x, y, tolerance=1e-12)))
check_reference <- function(sim, obs) {
  valid <- complete.cases(sim, obs)
  sqrt(sum((sim[valid]-obs[valid])^2)/sum(valid))/sum(obs[valid])
}
tests <- list(
  exact_match = function() check_equal(rrmse(obs, obs), 0),
  complete_formula_unchanged = function() check_equal(rrmse(sim, obs), check_reference(sim, obs)),
  repeated_complete_formula_unchanged = function() {
    check_equal(rrmse(rep(sim, 2), rep(obs, 2)), check_reference(rep(sim, 2), rep(obs, 2)))
  },
  observed_na = function() {
    missing <- obs; missing[c(2, 9)] <- NA_real_
    check_equal(rrmse(sim, missing), check_reference(sim, missing))
  },
  simulated_na = function() {
    missing <- sim; missing[c(2, 5)] <- NA_real_
    check_equal(rrmse(missing, obs), check_reference(missing, obs))
  },
  both_na = function() {
    o <- obs; s <- sim; o[c(4, 6)] <- NA_real_; s[c(2, 7)] <- NA_real_
    mask <- complete.cases(o, s)
    check_equal(rrmse(s, o), rrmse(s[mask], o[mask]))
  },
  retain_na = function() {
    missing <- obs; missing[1] <- NA_real_
    stopifnot(is.na(rrmse(sim, missing, na.rm=FALSE)))
    missing <- sim; missing[2] <- NA_real_
    stopifnot(is.na(rrmse(missing, obs, na.rm=FALSE)))
  }
)
status <- vapply(names(tests), function(name) {
  tryCatch({tests[[name]](); cat("PASS:", name, "\n"); TRUE},
           error=function(e) {cat("FAIL:", name, conditionMessage(e), "\n"); FALSE})
}, logical(1))
cat(sum(status), "/", length(status), "tests passed\n")
quit(status=if (all(status)) 0 else 1)
