#!/usr/bin/env Rscript
# .claude/skills/aw-vpc/tests/test_vpc_scripts.R
#
# Verification script for vpc_render.R, run against synthetic prepared-data
# fixtures in a temp dir. Base R only (plus tidyvpc/ggplot2, without which the
# checks are skipped) -- testthat is not a dependency of this skill.
#
# Run from the project root:
#   Rscript .claude/skills/aw-vpc/tests/test_vpc_scripts.R

project_root <- getwd()
script_dirs <- file.path(project_root, ".claude", "skills", "aw-vpc", "scripts")
script_path <- function(script) {
  hit <- file.path(script_dirs, script)
  hit <- hit[file.exists(hit)]
  if (length(hit) != 1L) stop("cannot locate VPC script: ", script)
  hit
}

n_pass <- 0L
n_fail <- 0L

check <- function(label, ok) {
  if (isTRUE(ok)) {
    n_pass <<- n_pass + 1L
    cat("  PASS  ", label, "\n", sep = "")
  } else {
    n_fail <<- n_fail + 1L
    cat("  FAIL  ", label, "\n", sep = "")
  }
}

rscript <- file.path(R.home("bin"), "Rscript")

#' Run one script as a subprocess; return status + combined output
run_script <- function(script, args) {
  out <- suppressWarnings(system2(
    rscript, c(shQuote(script_path(script)), args),
    stdout = TRUE, stderr = TRUE
  ))
  status <- attr(out, "status")
  list(status = if (is.null(status)) 0L else status, output = paste(out, collapse = "\n"))
}

tmp <- file.path(tempdir(), "vpc_pmx_tests")
unlink(tmp, recursive = TRUE)
dir.create(tmp, showWarnings = FALSE, recursive = TRUE)

# ==========================================================================
# vpc_render.R
# ==========================================================================

cat("\n-- vpc_render.R --\n")

have_tidyvpc <- requireNamespace("tidyvpc", quietly = TRUE) &&
  requireNamespace("ggplot2", quietly = TRUE)

if (!have_tidyvpc) {
  cat("  SKIP  vpc_render.R checks (tidyvpc/ggplot2 not installed in this library)\n")
} else {
  set.seed(20260902)
  # A schedule dense early and sparse late -- the shape of a typical
  # PK design, and the shape that makes variance-minimising binning (jenks)
  # collapse the absorption phase into one mega-bin.
  times <- c(0.1, 0.2, 0.3, 0.5, 0.75, 1, 1.5, 2, 3, 4, 6, 8, 12, 24, 168)
  ids <- 1:24
  n_rep <- 12L
  obs <- do.call(rbind, lapply(ids, function(i) {
    cl <- 3 * exp(stats::rnorm(1, 0, 0.3))
    conc <- 100 / 30 * exp(-cl / 30 * times)
    data.frame(
      ID = i, TIME = times, PRED = 100 / 30 * exp(-0.1 * times),
      DV = conc * exp(stats::rnorm(length(times), 0, 0.2)),
      DOSE = if (i %% 2 == 0) 100 else 200
    )
  }))
  prepared <- do.call(rbind, lapply(seq_len(n_rep), function(r) {
    d <- obs
    d$REP <- r
    d$DVSIM <- d$PRED * exp(stats::rnorm(nrow(d), 0, 0.35))
    d
  }))

  vpc_dir <- file.path(tmp, "vpc")
  dir.create(vpc_dir, showWarnings = FALSE)
  rds_a <- file.path(vpc_dir, "base-1cmt-iv-prop_vpc_data.rds")
  rds_b <- file.path(vpc_dir, "base-2cmt-iv-prop_vpc_data.rds")
  saveRDS(prepared, rds_a)
  saveRDS(prepared, rds_b)

  res_a <- run_script("vpc_render.R", c("--data", shQuote(rds_a)))
  check("vpc_render.R exits 0 with all defaults", res_a$status == 0L)
  if (res_a$status != 0L) cat(res_a$output, "\n")
  res_b <- run_script("vpc_render.R", c("--data", shQuote(rds_b)))
  check("vpc_render.R exits 0 for a second model", res_b$status == 0L)

  pngs <- list.files(vpc_dir, pattern = "\\.png$")
  stats_files <- list.files(vpc_dir, pattern = "^vpc_stats_.*\\.csv$")

  # ---- item 4: a second model must not overwrite the first ----
  check(
    "two models rendered into one vpc/ dir leave TWO PNGs",
    length(pngs) == 2L
  )
  check(
    "the default PNG name carries the model stem",
    all(grepl("base-1cmt-iv-prop|base-2cmt-iv-prop", pngs))
  )
  check(
    "two models leave TWO stats CSVs",
    length(stats_files) == 2L
  )

  manifest <- read.csv(file.path(vpc_dir, "manifest.csv"), stringsAsFactors = FALSE)
  check("the manifest has one row per surviving render", nrow(manifest) == 2L)

  # ---- item 3: n_bins is the actual bin count ----
  stats_a <- read.csv(
    file.path(vpc_dir, manifest$stats_file[1]), stringsAsFactors = FALSE
  )
  actual_bins <- length(unique(stats_a$bin))
  check(
    "manifest n_bins equals the actual number of bins in the stats file",
    manifest$n_bins[1] == actual_bins
  )
  check(
    "coverage denominators are consistent with the reported bin count",
    {
      n_p50 <- sum(stats_a$qname == "p50")
      isTRUE(all.equal(
        manifest$cov_p50[1],
        round(sum(stats_a$covered[stats_a$qname == "p50"]) / n_p50, 3)
      ))
    }
  )

  # ---- item 3 again, on the path where --bin-count is genuinely unused ----
  res_br <- run_script("vpc_render.R", c(
    "--data", shQuote(rds_a), "--bin-method", "breaks",
    "--bin-breaks", "0,0.25,0.4,0.6,0.9,1.25,1.75,2.5,3.5,5,7,10,18,96,200",
    "--out", shQuote(file.path(vpc_dir, "vpc_breaks.png"))
  ))
  check("vpc_render.R exits 0 with explicit breaks", res_br$status == 0L)
  check(
    "an explicit 14-bin breaks render does not report the --bin-count default",
    !grepl("Bins: 8 ", res_br$output, fixed = TRUE)
  )
  check(
    "the breaks render reports its actual bin count on stdout",
    {
      st <- read.csv(file.path(vpc_dir, "vpc_stats_breaks.csv"),
                     stringsAsFactors = FALSE)
      grepl(paste0("Bins: ", length(unique(st$bin)), " "), res_br$output, fixed = TRUE)
    }
  )

  # ---- item 5: the default must not be the pass-biased jenks ----
  check(
    "the default bin method is not jenks",
    manifest$bin_method[1] != "jenks"
  )
  check(
    "no default bin holds an outsized share of the observations",
    {
      st <- read.csv(file.path(vpc_dir, manifest$stats_file[1]),
                     stringsAsFactors = FALSE)
      p50 <- st[st$qname == "p50", , drop = FALSE]
      nrow(p50) >= 8L
    }
  )
  res_jenks <- run_script("vpc_render.R", c(
    "--data", shQuote(rds_a), "--bin-method", "jenks", "--bin-count", "8",
    "--out", shQuote(file.path(vpc_dir, "vpc_jenks.png"))
  ))
  check(
    "an explicit jenks render warns that a bin swallows the absorption phase",
    grepl("bin", res_jenks$output, ignore.case = TRUE) &&
      grepl("WARNING", res_jenks$output, ignore.case = TRUE)
  )

  # ---- item 8: the stratum LEVEL, not just the column name ----
  res_strat <- run_script("vpc_render.R", c(
    "--data", shQuote(rds_a), "--strat", "DOSE",
    "--out", shQuote(file.path(vpc_dir, "vpc_strat.png"))
  ))
  check("vpc_render.R exits 0 stratified by DOSE", res_strat$status == 0L)
  if (res_strat$status != 0L) cat(res_strat$output, "\n")
  st_strat <- read.csv(file.path(vpc_dir, "vpc_stats_strat.csv"),
                       stringsAsFactors = FALSE)
  check(
    "the stats file names the stratification variable",
    all(st_strat$strat_by == "DOSE")
  )
  check(
    "the stats file also carries the stratum LEVEL",
    "strat_level" %in% names(st_strat) &&
      setequal(unique(st_strat$strat_level), c("100", "200"))
  )

  # ---- item 7: log axes and axis labels ----
  res_log <- run_script("vpc_render.R", c(
    "--data", shQuote(rds_a), "--log-y", "TRUE", "--log-x", "TRUE",
    "--ylab", "Concentration (mg/L)", "--xlab", "Time (h)",
    "--out", shQuote(file.path(vpc_dir, "vpc_log.png"))
  ))
  check("vpc_render.R accepts --log-x/--log-y/--xlab/--ylab", res_log$status == 0L)
  if (res_log$status != 0L) cat(res_log$output, "\n")
  check(
    "the log-axis render produced a PNG",
    file.exists(file.path(vpc_dir, "vpc_log.png"))
  )

  # ---- v7: --xvar auto picks TAD on multi-dose data, TIME otherwise ----
  manifest_xvar <- function(model) {
    mf <- read.csv(file.path(vpc_dir, "manifest.csv"), stringsAsFactors = FALSE)
    utils::tail(mf$xvar[mf$model == model], 1)
  }
  check("--xvar auto renders single-dose data on TIME",
        identical(manifest_xvar("base-1cmt-iv-prop"), "TIME"))
  md <- prepared
  md$DOSE_TIME <- ifelse(md$TIME >= 24, 24, 0)  # second dose at 24 h
  md$TAD <- md$TIME - md$DOSE_TIME
  rds_md <- file.path(vpc_dir, "md-1cmt-iv-prop_vpc_data.rds")
  saveRDS(md, rds_md)
  res_md <- run_script("vpc_render.R", c("--data", shQuote(rds_md)))
  check("vpc_render.R exits 0 on multi-dose data", res_md$status == 0L)
  check("--xvar auto renders multi-dose data on TAD",
        identical(manifest_xvar("md-1cmt-iv-prop"), "TAD"))
}

# ------------------------------------------------------------------ summary ----

cat("\n", n_pass, " passed, ", n_fail, " failed\n", sep = "")
if (n_fail > 0) quit(status = 1)
