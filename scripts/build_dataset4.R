# Builds datasets/dataset4/input/dataset4.csv from the moxonidine example data in the xpose package
# (extdata/mx19_2.csv; Karlsson et al. 1998). Covariates are dropped, dose rows get DV = ".".
# Usage (project root): Rscript scripts/build_dataset4.R [output_path]
args <- commandArgs(trailingOnly = TRUE)
out <- if (length(args) > 0L) args[[1]] else "datasets/dataset4/input/dataset4.csv"

src <- system.file("extdata", "mx19_2.csv", package = "xpose")
stopifnot("xpose must be installed (renv::restore())" = nzchar(src))
raw <- utils::read.csv(src, colClasses = c(DV = "character"), stringsAsFactors = FALSE)
dose <- raw$EVID == 1

ds <- data.frame(
  C = ".", ID = match(raw$ID, unique(raw$ID)), TIME = raw$TIME, AMT = raw$AMT, RATE = 0,
  II = ".", ADDL = ".", EVID = raw$EVID, CMT = ifelse(dose, 1L, 2L), DVID = 1L,
  MDV = as.integer(dose), DV = ifelse(dose, ".", raw$DV),
  stringsAsFactors = FALSE
)
utils::write.csv(ds, out, row.names = FALSE, quote = FALSE)
message("Wrote ", nrow(ds), " rows to ", out)
