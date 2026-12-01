#!/usr/bin/env Rscript
# submissions/scripts/provenance.R
#
# The instrument tag: which methodology and which commit produced a submission.
# `methodology_version` + `git_commit` are set once, at the moment the
# submission's run_meta.yaml is written, and never afterwards.
#
# Why not derive them later. A backfill script did both for the archived rows --
# methodology_version from the submission directory's name suffix, git_commit
# from a hand-maintained lookup. Neither is a source of truth: the suffix is a
# naming convention, so reading the instrument out of it is the same class of
# mistake as reading a parameter's scale out of the answer it is compared
# against. The commit is only knowable while the run is happening.
#
# Base R only -- this runs inside blinded fitting sessions where installing a
# package is not an option.

# Spellings that look like a value but assert nothing. Accepting any of them
# would let a blank instrument tag through wearing a disguise, which is worse
# than a blank: nothing downstream can tell it from a real declaration.
PROVENANCE_PLACEHOLDERS <- c("na", "n/a", "~", "null", "none", "unknown",
                             "undetermined", "tbd", "fixme", "xxx")

#' Short commit hash of the repository containing `anchor_dir`
#'
#' `git -C` rather than the process working directory: the caller is documented
#' to run from the project root, but a provenance value must not depend on that
#' holding. Returns NA_character_ when git is unavailable, the path is not a
#' repository, or HEAD cannot be resolved -- the caller decides whether that is
#' fatal, and this function never invents a hash.
repo_head_commit <- function(anchor_dir) {
  if (is.null(anchor_dir) || !dir.exists(anchor_dir)) return(NA_character_)
  out <- tryCatch(
    suppressWarnings(system2("git",
                             c("-C", shQuote(anchor_dir), "rev-parse",
                               "--short", "HEAD"),
                             stdout = TRUE, stderr = FALSE)),
    error = function(e) character(0))
  if (!is.null(attr(out, "status")) && attr(out, "status") != 0) {
    return(NA_character_)
  }
  out <- trimws(out[nzchar(trimws(out))])
  if (length(out) != 1L || !grepl("^[0-9a-f]{7,40}$", out)) return(NA_character_)
  out
}

#' Is this a usable provenance value?
#'
#' A tag, not prose: one non-blank token, no internal whitespace, and not one of
#' the placeholder spellings above.
is_usable_provenance <- function(x) {
  if (length(x) != 1L || is.na(x)) return(FALSE)
  v <- trimws(as.character(x))
  nzchar(v) && !grepl("[[:space:]]", v) &&
    !tolower(v) %in% PROVENANCE_PLACEHOLDERS
}

#' Problems with the instrument tag, one message each; character(0) when usable
#'
#' Returned rather than signalled so the caller can report every problem at once
#' and decide when to stop -- the output writer checks before it writes anything,
#' so a bad tag leaves no half-formed output/ behind.
instrument_tag_problems <- function(methodology_version, git_commit) {
  msg <- character(0)
  if (!is_usable_provenance(methodology_version)) {
    msg <- c(msg, paste0(
      "methodology_version is missing, blank or a placeholder (found: ",
      if (length(methodology_version) != 1L || is.na(methodology_version)) {
        "absent"
      } else {
        shQuote(as.character(methodology_version))
      },
      "). Pass it with --methodology-version; it identifies which frozen ",
      "instrument produced this submission and cannot be recovered later. It ",
      "is NOT derived from the submission directory's name suffix -- that is a ",
      "naming convention, not a record of the instrument."))
  }
  if (!is_usable_provenance(git_commit)) {
    msg <- c(msg, paste0(
      "git_commit is missing, blank or a placeholder (found: ",
      if (length(git_commit) != 1L || is.na(git_commit)) {
        "absent"
      } else {
        shQuote(as.character(git_commit))
      },
      "). It is read from the repository HEAD at the moment run_meta.yaml is ",
      "written; an unresolvable HEAD means the pipeline is not running inside ",
      "the repository, which has to be fixed rather than recorded as empty."))
  }
  msg
}
