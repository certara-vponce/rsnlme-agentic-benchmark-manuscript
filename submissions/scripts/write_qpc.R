#!/usr/bin/env Rscript
# submissions/scripts/write_qpc.R
#
# Write output/vpc/qpc_stats.csv for a submission's final model, in-run, with the
# fixed rules of qpc.R (prediction-corrected, unstratified, eqcut bins and TIME/TAD
# from the blinded input). Engine-neutral: reads the prepared VPC .rds either engine
# writes. The output adapters call qpc_for_submission() themselves; this CLI is for a
# VPC that finished after the adapter ran.
#
# Usage (from the project root):
#   Rscript --no-init-file submissions/scripts/write_qpc.R \
#     --data submissions/<arch>/<run-dir>/analysis/vpc/<stem>_vpc_data.rds \
#     --rid <run-id> --out submissions/<arch>/<run-dir>/output/vpc/qpc_stats.csv
#   [--input <csv>]   # overrides datasets/<run-id>/input/<run-id>.csv

script_dir <- function() {
  fa <- grep("^--file=", commandArgs(trailingOnly = FALSE), value = TRUE)
  if (length(fa) == 1) dirname(normalizePath(sub("^--file=", "", fa))) else "submissions/scripts"
}
source(file.path(script_dir(), "qpc.R"))

args <- commandArgs(trailingOnly = TRUE)
get_arg <- function(flag, default = NULL) {
  i <- which(args == flag)
  if (length(i) == 0 || i[1] == length(args)) return(default)
  args[i[1] + 1L]
}

data_path <- get_arg("--data")
run_id <- get_arg("--rid")
out_csv <- get_arg("--out")
input_csv <- get_arg("--input")
if (is.null(input_csv) && !is.null(run_id)) {
  input_csv <- file.path("datasets", run_id, "input", paste0(run_id, ".csv"))
}
if (is.null(data_path) || is.null(out_csv) || is.null(input_csv)) {
  stop("Usage: write_qpc.R --data <prepared .rds> --out <qpc_stats.csv> ",
       "(--rid <run-id> | --input <csv>)", call. = FALSE)
}
for (p in c(data_path, input_csv)) {
  if (!file.exists(p)) stop("not found: ", p, call. = FALSE)
}

res <- write_qpc_stats(data_path, input_csv, out_csv)
cat(sprintf("Wrote %s: qpc_score %s (%s, %s bins, %s replicates)\n", out_csv,
            paste(round(res$qpc_score, 3), collapse = "/"), res$xvar[1],
            paste(unique(res$n_bins), collapse = "/"),
            paste(unique(res$n_replicates), collapse = "/")))
