# nlme_data_guard.R -- refuse data the RsNLME spec cannot represent.
#
# Sourced by nm_to_nlme_data.R and fit_candidate.R so the rules cannot drift apart. It
# judges NLME-READY data: the translator calls it on its output, not its input, because
# two of the three conventions below are things the translator exists to fix. Calling it
# first would refuse the very data it was asked to convert.
#
# What is left is what no amount of translation can represent, because the value the
# engine would need is not in the data at all:
#   RATE -1 / -2       modelled rate/duration -- the number is estimated by the model, not
#                      in the dataset, so there is nothing to map and it would fit as a bolus
#   >1 DVID on obs rows  several analytes still in long format, which one observe() term
#                      would pool into one concentration
#   >1 CMT on dose rows  mixed routes, all sent to one dose term
#
# RATE > 0 is NOT refused any more: a plain infusion is supported on both construction
# paths (built-in `infusionAllowed` + an A1_Rate/Aa_Rate mapping; generated PML via a
# covariate feeding `dosepoint(..., rate =)`). See fit_candidate.R, "Infusion".
#
# CMT is deliberately NOT checked against the candidate's route: an IV candidate on
# depot-coded data is a legitimate hypothesis.

nlme_data_problems <- function(dat) {
  has <- function(col) col %in% names(dat)
  num <- function(x) suppressWarnings(as.numeric(x))

  is_dose <- if (has("EVID")) {
    !is.na(num(dat$EVID)) & num(dat$EVID) != 0
  } else if (has("AMT")) {
    !is.na(num(dat$AMT)) & num(dat$AMT) > 0
  } else {
    rep(FALSE, nrow(dat))
  }
  is_obs <- !is_dose
  if (has("MDV")) is_obs <- is_obs & (is.na(num(dat$MDV)) | num(dat$MDV) == 0)

  problems <- character(0)

  # Only the negative sentinels. RATE = -1 means "take the duration from a modelled value" and
  # RATE = -2 "take the rate from a modelled value" -- so unlike a
  # positive rate there is no per-record number to map, and the spec has no field that
  # estimates one. Mapped anyway they would silently become boluses.
  if (has("RATE")) {
    rate <- num(dat$RATE[is_dose])
    bad <- !is.na(rate) & rate < 0
    if (any(bad)) {
      problems <- c(problems, sprintf(paste0(
        "RATE: %d dose row(s) carry a negative RATE (values: %s). That is a ",
        "modelled rate/duration (-2 = modelled rate, -1 = modelled duration); the value is ",
        "not in the data, so there is nothing to map and it would be fitted as a bolus. ",
        "A positive RATE is supported."),
        sum(bad), paste(sort(unique(rate[bad])), collapse = ", ")))
    }
  }

  # Long format only. After nm_to_nlme_data.R pivots the analytes into one column each,
  # DVID is gone from the fitted data and this rule no longer has anything to see.
  if (has("DVID")) {
    dvid <- unique(stats::na.omit(num(dat$DVID[is_obs])))
    if (length(dvid) > 1) {
      problems <- c(problems, sprintf(paste0(
        "DVID: observation rows carry %d distinct DVID values (%s) in long format. One ",
        "observe() term reads one column, so the analytes would be pooled. Run ",
        "nm_to_nlme_data.R, which pivots them to one column per analyte."),
        length(dvid), paste(sort(dvid), collapse = ", ")))
    }
  }

  if (has("CMT")) {
    cmt <- unique(stats::na.omit(num(dat$CMT[is_dose])))
    if (length(cmt) > 1) {
      problems <- c(problems, sprintf(paste0(
        "CMT: dose rows go to %d distinct compartments (%s). The RsNLME spec has one ",
        "dose term, so mixed routes would all be dosed to it."),
        length(cmt), paste(sort(cmt), collapse = ", ")))
    }
  }

  problems
}

# Stop with every problem listed; `source` names the file in the message.
stop_on_nlme_data_problems <- function(dat, source) {
  problems <- nlme_data_problems(dat)
  if (length(problems) == 0) return(invisible(TRUE))
  stop(paste0(
    sprintf("%s cannot be fitted on RsNLME:\n", source),
    paste0("  - ", problems, collapse = "\n"),
    "\nWhere a problem names nm_to_nlme_data.R, run it. Otherwise this is a documented ",
    "tooling limitation: record it, and do not hand-edit ",
    "the data to get past it."), call. = FALSE)
}
