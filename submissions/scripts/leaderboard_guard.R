#!/usr/bin/env Rscript
# submissions/scripts/leaderboard_guard.R
#
# Keeps one leaderboard row from silently replacing another one's result.
#
# The leaderboard's identity is (architecture, run_id, model), and a scorer run
# deletes every existing row with the incoming row's key before appending. That
# is correct when the same submission is re-scored, and destructive when two
# DIFFERENT submissions claim the same key -- which happens routinely here,
# because a submission's run_meta.yaml keeps declaring its original `run_id`
# after its directory has been renamed aside. Score the archived copy and it
# overwrites the live row with no warning; the row is simply gone.
#
# The fix is provenance: record which directory each row came from, and refuse
# to overwrite a row whose recorded directory is not the one being scored.

# Canonical, project-relative, forward-slash form of a submission output dir, so
# that a row recorded from `submissions/x/dataset1-r1/output` and one recorded from an
# absolute path or a backslash spelling of the same place compare equal.
# A path outside `root` is left absolute -- it genuinely is not the same place as
# any relative one, and the caller should see the mismatch rather than have it
# normalized away.
relative_submission_path <- function(path, root = getwd()) {
  abs  <- normalizePath(path, winslash = "/", mustWork = FALSE)
  root <- sub("/+$", "", normalizePath(root, winslash = "/", mustWork = FALSE))
  prefix <- paste0(root, "/")
  # Case-insensitive prefix test: Windows reaches the same directory through
  # more than one spelling, and only the comparison should be lenient -- the
  # value kept is the one the filesystem reported.
  if (startsWith(tolower(abs), tolower(prefix))) {
    substring(abs, nchar(prefix) + 1L)
  } else {
    abs
  }
}

# Recorded submission paths that hold this key but disagree with `path`; empty
# when appending is safe. An NA/blank recorded path means the row predates this
# provenance column and cannot be checked, so it is not treated as a conflict --
# the guard reports what it knows and never guesses.
leaderboard_key_conflict <- function(existing, architecture, run_id, model,
                                     path, methodology_version = NULL,
                                     rsnlme_version = NULL, replicate = NULL) {
  if (!is.data.frame(existing) || nrow(existing) == 0) return(character(0))
  if (!"submission_path" %in% names(existing)) return(character(0))

  same_key <- existing$architecture == architecture &
    existing$run_id == run_id &
    existing$model == model
  # The instrument and the engine are part of the identity of a result, not
  # metadata about it: the same rung refitted under a new instrument, or on a
  # different engine build, is a DIFFERENT row and must coexist rather than
  # replace. Passed as optional so the pre-existing three-column callers keep
  # their old meaning; score_submission.R always supplies both.
  # A replicate (scorer 1.20.0) is another session on the same cell: it must
  # coexist with replicate 1, not replace it.
  key_vals <- list(methodology_version = methodology_version,
                   rsnlme_version = rsnlme_version, replicate = replicate)
  for (nm in names(key_vals)) {
    val <- key_vals[[nm]]
    if (!is.null(val) && nm %in% names(existing)) {
      same_key <- same_key & as.character(existing[[nm]]) == as.character(val)
    }
  }
  same_key[is.na(same_key)] <- FALSE
  if (!any(same_key)) return(character(0))

  recorded <- unique(existing$submission_path[same_key])
  recorded <- recorded[!is.na(recorded) & nzchar(trimws(recorded))]
  recorded[recorded != path]
}

# Does this submission's engine match the one its instrument version is
# fitted on? The engine computes the objective function, so rows sharing a
# methodology_version must share an engine or the batch is not the coherent set
# that version claims.
#
# Returns list(kind, message) with kind one of:
#   "ok"         -- engine matches (compared on major.minor, so 3.2.0 vs 3.2.1
#                   is not a mismatch), or nothing can be judged
#   "undeclared" -- no canonical engine is declared for this version. Advisory,
#                   but reported rather than passed silently.
#   "mismatch"   -- engine differs from the declared canonical one
#
# rsnlme_version "unknown" means a truncated or missing run log, which is already
# its own conformance problem; calling that an engine mismatch would misname it.
canonical_engine_problem <- function(canonical, methodology_version,
                                     rsnlme_version) {
  ok <- list(kind = "ok", message = "")
  declared <- as.character(methodology_version)
  got      <- as.character(rsnlme_version)
  if (length(declared) != 1 || is.na(declared) || !nzchar(trimws(declared))) return(ok)
  if (length(got) != 1 || is.na(got) || !nzchar(trimws(got))) return(ok)
  if (identical(got, "unknown")) return(ok)

  # v7 onwards keys the canonical engine by methodology x engine ("v7/rsnlme");
  # the caller passes the composed key, legacy versions stay bare ("v4r").
  expected <- unname(canonical[declared])
  if (is.na(expected)) {
    return(list(kind = "undeclared", message = paste0(
      "no canonical engine is declared for methodology_version ",
      declared, "; add it to CANONICAL_ENGINE so the engine cannot drift ",
      "unnoticed.")))
  }
  if (startsWith(got, expected)) return(ok)
  list(kind = "mismatch", message = paste0(
    "methodology_version ", declared, " is fitted on engine ", expected,
    ".x; this submission was fitted on ", got, ".\n",
    "  The engine computes the objective function, so this row is not",
    " comparable with the rest of the batch on parameter values or OFV.\n",
    "  A deliberate engine change should bump methodology_version",
    ", not ride along inside one.\n",
    "  To record it anyway (the dedup key keeps both rows):",
    " --allow-engine-mismatch"))
}

# Column reconciliation between the recorded leaderboard and the row a scorer is
# about to append. Both directions matter and they fail differently:
#
#   missing_from_csv -- the scorer writes a column the CSV has never held. rbind()
#     would drop it from the recorded rows, so those rows silently lose the field.
#   extra_in_csv     -- the CSV holds a column the scorer no longer writes. rbind()
#     dies with "numbers of columns of arguments do not match", which names
#     nothing and reads like a corrupt file.
#
# The second direction had no check at all: two columns were added to the CSV by a
# backfill that nothing subsequently emitted, and every append from then on failed
# with the bare rbind() message. Returns a list of two character vectors, both
# empty when appending is safe.
leaderboard_column_diff <- function(existing, lb_row) {
  if (!is.data.frame(existing)) {
    return(list(missing_from_csv = character(0), extra_in_csv = character(0)))
  }
  list(
    missing_from_csv = setdiff(names(lb_row), names(existing)),
    extra_in_csv     = setdiff(names(existing), names(lb_row))
  )
}

# The operator-facing message for a non-empty leaderboard_column_diff(). Kept
# beside the check so the diagnostic cannot drift from what was compared, and
# returned rather than signalled so the caller decides whether it is fatal.
leaderboard_column_message <- function(diff, lb_path = "leaderboard/leaderboard.csv") {
  msg <- character(0)
  if (length(diff$missing_from_csv) > 0) {
    msg <- c(msg, paste0(
      "column(s) this scorer writes but ", lb_path, " does not have: ",
      paste(diff$missing_from_csv, collapse = ", "),
      ". Appending would drop them from every recorded row -- backfill the ",
      "existing rows first (submissions/scripts/backfill_meta.R), or start a ",
      "new leaderboard whose header carries the full column set."))
  }
  if (length(diff$extra_in_csv) > 0) {
    msg <- c(msg, paste0(
      "column(s) ", lb_path, " has but this scorer does not write: ",
      paste(diff$extra_in_csv, collapse = ", "),
      ". rbind() cannot line the row up against the recorded ones. Either emit ",
      "these columns from score_submission.R (read them from run_meta.yaml if ",
      "they are provenance fields), or drop them from the CSV if they are ",
      "retired."))
  }
  msg
}
