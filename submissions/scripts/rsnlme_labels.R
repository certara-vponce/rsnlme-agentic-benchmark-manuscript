# rsnlme_labels.R -- RsNLME engine names -> submission labels the scorer resolves.
#
# Sourced by rsnlme_to_outputs.R and resolved by param_mapping.R. The mapper has no
# compartment-number aliases (V2/V3/Q2), so peripheral volumes and clearances are
# labelled by role (VP, VP2, Q, Q2), not by number.
# Other names follow the submission's standard labels. A name absent from the table is
# passed through verbatim and flagged by the adapter, never guessed.

RSNLME_THETA_LABEL <- c(
  tvV     = "V",    tvV2   = "VP",  tvV3 = "VP2",
  tvCl    = "CL",   tvCl2  = "Q",   tvCl3 = "Q2",
  tvKa    = "KA",   tvTlag = "ALAG1",
  tvVmax  = "VMAX", tvKm   = "KM",
  tvFe    = "FE",
  tvA     = "A",    tvAlpha = "ALPHA",
  tvB     = "B",    tvBeta  = "BETA",
  tvC     = "C",    tvGamma = "GAMMA",
  # Savic transit: MeanDelayTime is the mean transit time.
  tvMeanDelayTime = "MTT",
  # Zero-order input duration.
  tvDurZero       = "D1",
  tvShapeParam    = "SHAPE",
  tvShapeParamMinusOne = "SHAPE"
)

# The proportional SD of a combined error model is a fixed effect in RsNLME but a SIGMA
# in the submission's vocabulary.
RSNLME_SIGMA_THETAS <- c("tvCMultStdev")

#' Submission label for an RsNLME structural fixed effect; NA when unknown.
rsnlme_theta_label <- function(nm) {
  out <- unname(RSNLME_THETA_LABEL[nm])
  out[is.na(out)] <- NA_character_
  out
}

#' IIV label for an eta: the THETA label of the same parameter, so "nCl2" -> "IIV-Q".
#' An eta whose parameter is not in the table keeps its own name, uppercased.
rsnlme_iiv_base <- function(eta) {
  base <- sub("^n", "", eta)
  lbl <- rsnlme_theta_label(paste0("tv", base))
  ifelse(is.na(lbl), toupper(base), lbl)
}

rsnlme_iiv_label <- function(row_eta, col_eta = row_eta) {
  if (identical(row_eta, col_eta)) return(sprintf("IIV-%s", rsnlme_iiv_base(row_eta)))
  sprintf("IIV-COV-%s-%s", rsnlme_iiv_base(row_eta), rsnlme_iiv_base(col_eta))
}

#' SIGMA label for one residual term, from the engine's error type (fit_summary.yaml
#' `residual`). Labels carry "prop"/"add" because classify_sigma_rows() reads the role
#' off the label when the declared class is `combined`.
#'   Multiplicative          CEps = proportional SD
#'   Additive                CEps = additive SD
#'   AdditiveMultiplicative  CEps = additive SD, tvCMultStdev = proportional SD
#'   LogAdditive             CEps = SD on the log scale ~ proportional CV
#'   Power                   neither; left unclassified
rsnlme_sigma_label <- function(nm, residual_type) {
  if (nm %in% RSNLME_SIGMA_THETAS) return("prop-err")
  switch(as.character(residual_type),
    Multiplicative         = "prop-err",
    LogAdditive            = "prop-err-log",
    Additive               = "add-err",
    AdditiveMultiplicative = "add-err",
    sprintf("%s-var", nm)
  )
}
