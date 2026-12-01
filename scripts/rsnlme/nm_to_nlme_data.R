#!/usr/bin/env Rscript

# nm_to_nlme_data.R -- translate a benchmark CSV into an NLME-ready one.
#
# Usage:
#   Rscript --no-init-file scripts/rsnlme/nm_to_nlme_data.R \
#     --in datasets/dataset3/input/dataset3.csv --out submissions/<arch>/<run-id>/analysis/dataset3.csv
#
# Optional, only for censored (M3) data -- see rule 4:
#   --blq-col <name>              censoring indicator (default: BLQ/BQL/CENS/CENSOR if present)
#   --lloq-col <name>             per-record limit    (default: LLOQ/LOQ if present)
#   --lloq <number>               one limit for every censored record
#   --blq-dv-convention half-lloq|lloq   assert what DV already holds on censored rows
# Optional, only for several analytes -- see rule 5:
#   --dv-prefix <string>          wide column prefix (default DV, giving DV1, DV2, ...)
#
# The benchmark ships one dataset per rung in an event-record format. Five of its
# conventions are not what the NLME engine reads, and each one fails SILENTLY rather than
# loudly, which is why this is a script with a written record and not an inline step:
#
#   1. A dose row carries DV = 0 with MDV = 1. Mapped straight to CObs, that is an
#      observation of zero at the dose time, and the fit is wrong rather than refused.
#   2. An observation row carries AMT = 0. Mapped straight to the dose term, the engine
#      sees a zero dose event at every sample time.
#   3. Repeated dosing is compressed into II + ADDL. RsNLME's column mapping has no ADDL
#      or II term at all (see pkmodel_MappingParameters), so a compressed regimen fits as
#      though only the first dose were given. They are expanded into explicit rows here,
#      which is an exact re-representation of the same regimen, not an approximation.
#   4. Censored records carry an imputed DV (commonly LLOQ/2) beside a BLQ flag. M3 reads
#      the limit from the OBSERVATION column -- RsNLME has no LLOQ mapping token -- so an
#      imputed DV silently censors against the wrong limit.
#   5. Several analytes are stacked in one DV column and told apart by DVID. One observe()
#      term reads one column, so left long they are fitted as a single pooled concentration.
#
# Writes the translated CSV plus <stem>_translation.yaml recording what changed, so the
# submission can show that the fitted data and the shipped data are the same data.
#
# Reads only a dataset's blinded input/ bundle. It never touches truth/ or code/.

args <- commandArgs(trailingOnly = TRUE)

get_arg <- function(flag, default = NULL) {
  hit <- which(args == flag)
  if (length(hit) == 0 || hit[1] == length(args)) return(default)
  args[hit[1] + 1]
}

in_path  <- get_arg("--in")
out_path <- get_arg("--out")

if (is.null(in_path) || is.null(out_path)) {
  stop("Usage: nm_to_nlme_data.R --in <benchmark csv> --out <nlme csv>", call. = FALSE)
}
if (!file.exists(in_path)) stop(sprintf("input not found: %s", in_path), call. = FALSE)

# The header is not always the first line. Some datasets (e.g. dataset1)
# carry a C-flagged description row above a C-flagged header row:
#
#   C,Data Desc: dataset1 - IV-bolus small-molecule Phase 1 MAD PK study,,,,
#   C,ID,TIME,DV,AMT,EVID,MDV,CMT,DVID,RATE,ADDL,II,WT,AGE,SEXF
#   .,1,0,.,250,1,1,1,.,.,6,24,61.3,68.5,1
#
# while dataset3 and dataset4 put the header on line 1. Reading line 1 as the header on a dataset of
# the first shape yields columns named "C" and "Data.Desc..." -- EVID and AMT then do not
# exist and the script stops. Both rows are C-flagged and skipped by the benchmark
# format, whose columns are positional; R needs to be told which row is the header.
#
# Rule: among the LEADING C-flagged lines, the header is the last one that names an ID
# column. Data rows are flagged "." so they never enter the candidate set.
find_header_line <- function(path) {
  probe <- utils::head(readLines(path, n = 20, warn = FALSE), 20)
  if (length(probe) == 0) return(1L)

  first_field <- function(line) trimws(sub(",.*$", "", line))
  leading_c <- which(vapply(probe, function(l) identical(first_field(l), "C"), logical(1)))
  # Only an unbroken run from line 1 counts; a C-flagged row deeper in the file is data to
  # be ignored, not a header.
  if (length(leading_c) == 0 || leading_c[1] != 1L) return(1L)
  leading_c <- leading_c[leading_c == seq_along(leading_c)]

  looks_like_header <- vapply(probe[leading_c], function(l) {
    fields <- trimws(strsplit(l, ",")[[1]])
    any(toupper(fields) == "ID")
  }, logical(1))

  if (!any(looks_like_header)) return(1L)
  max(leading_c[looks_like_header])
}

header_line <- find_header_line(in_path)

dat <- read.csv(in_path, stringsAsFactors = FALSE, na.strings = c("NA", ".", ""),
                skip = header_line - 1L)
n_in <- nrow(dat)

notes <- character(0)
note <- function(...) notes <<- c(notes, sprintf(...))

if (header_line > 1L) {
  note("read the header from line %d (%d C-flagged description row(s) above it)",
       header_line, header_line - 1L)
}

has <- function(col) col %in% names(dat)

# Fail loudly on a misparse rather than later and vaguely. Without this, a header row that
# was not found yields columns like "C" and "Data.Desc..." and the first symptom is an
# error about EVID several steps down, which reads as a dataset problem.
required <- c("ID", "TIME")
missing_required <- setdiff(required, names(dat))
if (length(missing_required) > 0) {
  stop(sprintf(paste0("%s not found after reading the header from line %d. Columns read: %s. ",
                      "This usually means the header row was not identified correctly."),
               paste(missing_required, collapse = " and "), header_line,
               paste(names(dat), collapse = ", ")), call. = FALSE)
}

# Rows whose first column is a literal "C" are dropped. The benchmark CSVs
# carry the column with "." everywhere, but an empty C column is not guaranteed, so it is honoured rather than assumed inert.
if (has("C")) {
  drop <- !is.na(dat$C) & trimws(as.character(dat$C)) == "C"
  if (any(drop)) {
    note("dropped %d row(s) flagged with C", sum(drop))
    dat <- dat[!drop, , drop = FALSE]
  }
  dat$C <- NULL
}

# The guard judges NLME-ready data, so it runs at the END, on what is about to be written.
# It used to run here, on the input -- which refused multi-analyte data before the pivot
# below had a chance to fix it, i.e. the translator could not translate the one thing it
# was being asked to translate.
script_dir <- function() {
  fa <- grep("^--file=", commandArgs(trailingOnly = FALSE), value = TRUE)
  if (length(fa) == 1) dirname(normalizePath(sub("^--file=", "", fa))) else "."
}
source(file.path(script_dir(), "nlme_data_guard.R"), local = TRUE)

# Recomputed rather than held in a variable: rule 3 appends rows, so a flag vector taken
# once at the top is the wrong LENGTH for every rule after it. That recycled silently
# against the longer frame on the three rungs with II/ADDL.
dose_rows <- function() {
  if (has("EVID")) {
    !is.na(dat$EVID) & dat$EVID != 0
  } else if (has("AMT")) {
    !is.na(dat$AMT) & dat$AMT > 0
  } else {
    stop("dataset has neither EVID nor AMT; cannot tell doses from observations",
         call. = FALSE)
  }
}

is_dose <- dose_rows()

# Rule 1: a dose row is not an observation.
if (has("DV")) {
  mdv_flag <- if (has("MDV")) !is.na(dat$MDV) & dat$MDV == 1 else rep(FALSE, nrow(dat))
  blank_dv <- is_dose | mdv_flag
  had_value <- blank_dv & !is.na(dat$DV)
  if (any(had_value)) {
    note("blanked DV on %d dose/MDV=1 row(s) that carried a numeric value", sum(had_value))
  }
  dat$DV[blank_dv] <- NA_real_
}

# Rule 2: an observation row is not a dose.
if (has("AMT")) {
  had_zero <- !is_dose & !is.na(dat$AMT)
  if (any(had_zero)) {
    note("blanked AMT on %d observation row(s) that carried 0", sum(had_zero))
  }
  dat$AMT[!is_dose] <- NA_real_
}

# Rule 3: expand II + ADDL into explicit dose rows.
if (has("ADDL") && has("II")) {
  addl <- ifelse(is.na(dat$ADDL), 0, dat$ADDL)
  ii   <- ifelse(is.na(dat$II), 0, dat$II)
  expand <- is_dose & addl > 0 & ii > 0

  if (any(expand)) {
    extra <- lapply(which(expand), function(i) {
      reps <- seq_len(as.integer(addl[i]))
      rows <- dat[rep(i, length(reps)), , drop = FALSE]
      rows$TIME <- dat$TIME[i] + reps * ii[i]
      rows$ADDL <- 0
      rows$II <- 0
      rows
    })
    extra <- do.call(rbind, extra)

    note("expanded %d compressed dose record(s) into %d explicit dose row(s) (II/ADDL)",
         sum(expand), nrow(extra))

    dat$ADDL[expand] <- 0
    dat$II[expand] <- 0
    dat <- rbind(dat, extra)
  }

  unexpandable <- is_dose & addl > 0 & ii <= 0
  if (any(unexpandable)) {
    stop(sprintf("%d dose row(s) have ADDL > 0 with no II; regimen is ambiguous",
                 sum(unexpandable)), call. = FALSE)
  }
}

# Rule 4: build an M3-compatible observation column.
#
# `observe(..., bql)` scores the probability that the true value lies below the limit, and
# it reads that limit from the OBSERVATION COLUMN on censored rows -- there is no LLOQ
# mapping token in RsNLME, only the {Obs}BQL indicator. So a dataset that ships the common
# LLOQ/2 imputation has a DV that is wrong for M3 by a factor of two, and nothing downstream
# would say so: the fit runs and the censored contributions are simply computed against the
# wrong limit.
#
# Which convention a dataset uses CANNOT be inferred -- LLOQ/2 is indistinguishable from a
# genuine low measurement by inspection -- so this asks rather than guesses. Three ways to
# say it, in precedence order: an LLOQ column, a constant, or an assertion about the DV.
is_dose <- dose_rows()   # rule 3 may have appended rows

blq_col  <- get_arg("--blq-col")
lloq_col <- get_arg("--lloq-col")
lloq_fix <- get_arg("--lloq")
dv_conv  <- get_arg("--blq-dv-convention")

find_col <- function(candidates) {
  hit <- names(dat)[toupper(names(dat)) %in% candidates]
  if (length(hit) == 0) NULL else hit[1]
}
if (is.null(blq_col))  blq_col  <- find_col(c("BLQ", "BQL", "CENS", "CENSOR"))
if (is.null(lloq_col)) lloq_col <- find_col(c("LLOQ", "LOQ"))

if (!is.null(blq_col)) {
  if (!blq_col %in% names(dat)) {
    stop(sprintf("--blq-col names a column that is not in the data: %s", blq_col),
         call. = FALSE)
  }
  flag <- suppressWarnings(as.numeric(dat[[blq_col]]))
  censored <- !is.na(flag) & flag != 0 & !is_dose

  if (!any(censored)) {
    note("censoring column %s is present but flags no observation; left as plain observations",
         blq_col)
  } else {
    # M3 needs these rows IN the likelihood. MDV = 1 excludes them, which is M1 -- and
    # un-excluding them is a modelling decision, not a translation, so it is refused rather
    # than silently flipped.
    if (has("MDV")) {
      excluded <- censored & !is.na(dat$MDV) & dat$MDV == 1
      if (any(excluded)) {
        stop(sprintf(paste0("%d censored row(s) are coded MDV = 1, i.e. excluded (M1). M3 ",
                            "needs them in the likelihood. Changing MDV is a modelling call, ",
                            "not a translation -- fix it in the dataset or fit M1."),
                     sum(excluded)), call. = FALSE)
      }
    }

    limit <- rep(NA_real_, nrow(dat))
    if (!is.null(lloq_col)) {
      if (!lloq_col %in% names(dat)) {
        stop(sprintf("--lloq-col names a column that is not in the data: %s", lloq_col),
             call. = FALSE)
      }
      limit[censored] <- suppressWarnings(as.numeric(dat[[lloq_col]][censored]))
      source_desc <- sprintf("the %s column", lloq_col)
    } else if (!is.null(lloq_fix)) {
      limit[censored] <- as.numeric(lloq_fix)
      source_desc <- sprintf("the constant %s", lloq_fix)
    } else if (identical(dv_conv, "half-lloq")) {
      limit[censored] <- suppressWarnings(as.numeric(dat$DV[censored])) * 2
      source_desc <- "DV x 2 (asserted --blq-dv-convention half-lloq)"
    } else if (identical(dv_conv, "lloq")) {
      limit[censored] <- suppressWarnings(as.numeric(dat$DV[censored]))
      source_desc <- "DV as shipped (asserted --blq-dv-convention lloq)"
    } else {
      stop(sprintf(paste0("%s flags %d censored observation(s), but the LLOQ is not ",
                          "determined. M3 reads the limit from the observation column, so ",
                          "say which it is: --lloq-col <column>, --lloq <number>, or ",
                          "--blq-dv-convention half-lloq|lloq to assert what DV already ",
                          "holds on those rows. It is not guessed: LLOQ/2 cannot be told ",
                          "from a genuine low measurement by inspection."),
                  blq_col, sum(censored)), call. = FALSE)
    }

    if (any(!is.finite(limit[censored]) | limit[censored] <= 0)) {
      stop(sprintf("the LLOQ resolved to a non-positive or missing value on %d censored row(s)",
                   sum(!is.finite(limit[censored]) | limit[censored] <= 0)), call. = FALSE)
    }

    dat$DV[censored] <- limit[censored]
    note("set DV to the LLOQ on %d censored row(s), from %s (M3: observe(..., bql) reads the limit from the observation column)",
         sum(censored), source_desc)

    # A clean 0/1 integer column for the {Obs}BQL mapping, whatever the source column was
    # spelled or coded as. Always named BLQ, so the spec's columns.blq does not have to
    # track each rung's spelling; overwrites the source column when that is already BLQ.
    dat$BLQ <- as.integer(censored)
    if (!identical(blq_col, "BLQ")) {
      note("wrote the %s indicator as a 0/1 column named BLQ for the {Obs}BQL mapping",
           blq_col)
    }
  }
}

# Rule 5: pivot several analytes from long (DV + DVID) to wide (one column per analyte).
#
# The long format switches the error model on DVID and reads one DV column. RsNLME has one observe() term per
# analyte and each reads its OWN column, so the same study has to arrive in wide form. Left
# long, the analytes map to a single CObs and are fitted as one pooled concentration.
#
# The collapse key is (ID, TIME) exactly, with no tolerance. A tolerance would silently
# merge two genuinely different draws, which is worse than the alternative: samples whose
# recorded times disagree stay on separate rows, each with NA in the other analytes'
# columns, which is a correct -- if sparse -- representation. The count is reported so a
# dataset that needs rounding upstream is visible rather than quietly half-pivoted.
dv_prefix <- get_arg("--dv-prefix", "DV")

if (has("DVID") && has("DV")) {
  is_obs_now <- !dose_rows()
  if (has("MDV")) is_obs_now <- is_obs_now & (is.na(dat$MDV) | dat$MDV != 1)
  analytes <- sort(unique(stats::na.omit(suppressWarnings(as.numeric(dat$DVID[is_obs_now])))))

  if (length(analytes) > 1) {
    dv_cols <- paste0(dv_prefix, analytes)
    clash <- intersect(dv_cols, names(dat))
    if (length(clash) > 0) {
      stop(sprintf(paste0("the pivot would create column(s) %s, which already exist. Use ",
                          "--dv-prefix to choose another prefix."),
                   paste(clash, collapse = ", ")), call. = FALSE)
    }

    obs <- dat[is_obs_now, , drop = FALSE]
    rest <- dat[!is_obs_now, , drop = FALSE]

    key <- paste(obs$ID, obs$TIME, sep = "\r")
    first_of <- !duplicated(key)
    wide <- obs[first_of, , drop = FALSE]
    slot <- match(key, key[first_of])

    for (i in seq_along(analytes)) {
      col <- rep(NA_real_, nrow(wide))
      pick_rows <- which(suppressWarnings(as.numeric(obs$DVID)) == analytes[i])
      col[slot[pick_rows]] <- suppressWarnings(as.numeric(obs$DV[pick_rows]))
      wide[[dv_cols[i]]] <- col
    }

    # A censoring indicator is per analyte too, so it has to travel with its column.
    if ("BLQ" %in% names(dat)) {
      for (i in seq_along(analytes)) {
        col <- rep(0L, nrow(wide))
        pick_rows <- which(suppressWarnings(as.numeric(obs$DVID)) == analytes[i])
        col[slot[pick_rows]] <- as.integer(obs$BLQ[pick_rows])
        wide[[paste0("BLQ", analytes[i])]] <- col
      }
      wide$BLQ <- NULL
      note("split the BLQ indicator per analyte into %s",
           paste(paste0("BLQ", analytes), collapse = ", "))
    }

    incomplete <- sum(rowSums(!is.na(wide[, dv_cols, drop = FALSE])) < length(analytes))

    # DV and DVID described one analyte on one row and cannot describe the collapsed row.
    # Dropped rather than left holding the first analyte's value, which would read as though
    # the pivot had not happened. CMT is blanked on these rows for the same reason when it
    # was routing by analyte; on dose rows it is untouched, which is what the guard reads.
    wide$DV <- NULL
    wide$DVID <- NULL
    rest$DVID <- NULL
    if (has("CMT") && length(unique(stats::na.omit(suppressWarnings(as.numeric(obs$CMT))))) > 1) {
      wide$CMT <- NA
      note("blanked CMT on pivoted observation rows: it routed by analyte and no longer identifies one")
    }

    # Dose rows never carried an analyte, so they take the same wide shape with NA in every
    # observation column. Aligned explicitly: rbind() on frames with different columns is an
    # error, and matching them by position would be worse than one.
    rest$DV <- NULL
    for (cn in setdiff(names(wide), names(rest))) rest[[cn]] <- NA
    rest <- rest[, names(wide), drop = FALSE]

    dat <- rbind(rest, wide)
    note("pivoted %d analytes (DVID %s) from long to wide as %s; %d observation row(s) out of %d carry fewer than %d analytes",
         length(analytes), paste(analytes, collapse = ", "),
         paste(dv_cols, collapse = ", "), incomplete, nrow(wide), length(analytes))
  }
}

# Row order is not cosmetic: the engine reads each subject's records as a time sequence,
# and expansion appends out of order.
sort_cols <- intersect(c("ID", "TIME"), names(dat))
if (length(sort_cols) == 2) {
  # A dose and a sample at the same time must keep the dose first.
  dose_first <- if (has("EVID")) -as.integer(!is.na(dat$EVID) & dat$EVID != 0) else 0L
  dat <- dat[order(dat$ID, dat$TIME, dose_first), , drop = FALSE]
}
rownames(dat) <- NULL

# Everything above has run; this is the assertion that what comes out is fittable. Placed
# last on purpose -- see the note at the source() above.
stop_on_nlme_data_problems(dat, sprintf("%s (translated)", basename(in_path)))

dir.create(dirname(out_path), recursive = TRUE, showWarnings = FALSE)
write.csv(dat, out_path, row.names = FALSE, na = "")

stem <- tools::file_path_sans_ext(basename(out_path))
yaml::write_yaml(
  list(
    source            = in_path,
    translated        = out_path,
    translated_at     = format(Sys.time(), "%Y-%m-%dT%H:%M:%S%z"),
    rows_in           = n_in,
    rows_out          = nrow(dat),
    changes           = if (length(notes) == 0) "none" else as.list(notes),
    equivalence_claim = paste(
      "Dose amounts, dose times and observed concentrations are unchanged.",
      "II/ADDL expansion re-represents the same regimen as explicit rows.",
      "The long-to-wide analyte pivot re-represents the same observations as one column each.",
      "The ONE exception is M3: on censored rows the observation column is deliberately set",
      "to the LLOQ, because that is where observe(..., bql) reads the limit from. When that",
      "happened it is listed in `changes` above, with the source of the limit."
    )
  ),
  file.path(dirname(out_path), paste0(stem, "_translation.yaml"))
)

cat(sprintf("Translated %s -> %s (%d -> %d rows)\n", in_path, out_path, n_in, nrow(dat)))
for (n in notes) cat("  - ", n, "\n", sep = "")
if (length(notes) == 0) cat("  - no changes were needed\n")
