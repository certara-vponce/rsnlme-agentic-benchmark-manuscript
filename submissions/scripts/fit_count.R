# submissions/scripts/fit_count.R
#
# Count the estimation fits that counted against a run's fit budget, from the files
# under analysis/. A fit counts if it reached a finite objective value.
# Sourced by rsnlme_to_outputs.R; base R only.

#' Find the analysis/ directory that holds a candidate run directory
#'
#' Walks up from `run_dir` (council and E-O nest candidates in round/iter folders).
#' Returns NULL when no ancestor is named `analysis`.
find_analysis_dir <- function(run_dir) {
  d <- normalizePath(run_dir, winslash = "/", mustWork = FALSE)
  while (!identical(basename(d), "analysis")) {
    parent <- dirname(d)
    if (identical(parent, d)) return(NULL)
    d <- parent
  }
  d
}

#' Count RsNLME estimation fits under analysis/
#'
#' Counts each fit_summary.yaml (written by fit_candidate.R after every fit, usable
#' or not) with a finite `neg2ll`. Dry runs and VPCs write none.
count_rsnlme_fits <- function(analysis_dir) {
  sums <- list.files(analysis_dir, pattern = "^fit_summary\\.yaml$",
                     recursive = TRUE, full.names = TRUE)
  keep <- vapply(sums, function(p) {
    s <- tryCatch(yaml::read_yaml(p), error = function(e) NULL)
    v <- suppressWarnings(as.numeric(s$neg2ll))
    length(v) == 1 && is.finite(v)
  }, logical(1))
  dirs <- dirname(sums[keep])
  list(n = length(dirs), dirs = basename(dirs))
}
