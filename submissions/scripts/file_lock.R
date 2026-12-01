#!/usr/bin/env Rscript
# submissions/scripts/file_lock.R
#
# A minimal advisory lock for the read-modify-write of
# leaderboard/leaderboard.csv.
#
# Why: score_submission.R reads the leaderboard, drops the row matching
# architecture x run_id x model, appends the new row, and writes the whole file
# back. Two scorers finishing together interleave, and the second write clobbers
# the first -- silently losing a *result row*.
#
# Mechanism: dir.create() is atomic and fails when the directory already
# exists, on NTFS as well as POSIX -- so it is a usable test-and-set without
# any package dependency. Base R only.
#
# On timeout this ABORTS rather than proceeding unlocked. Losing a row silently
# is the failure being prevented; refusing to write is visible and recoverable.

LOCK_TIMEOUT_SEC <- 60
LOCK_POLL_SEC <- 0.2
# A lock older than this is treated as abandoned by a killed process. It must
# exceed the longest plausible read-modify-write (milliseconds) by a wide
# margin, so breaking one is near-certainly recovery rather than a race.
LOCK_STALE_SEC <- 300


#' Run `expr` while holding an exclusive lock on `target_path`
#'
#' @param target_path File being protected; the lock sits beside it.
#' @param expr Code to evaluate while holding the lock.
#' @param timeout_sec How long to wait for a competing holder to finish.
with_file_lock <- function(target_path,
                           expr,
                           timeout_sec = LOCK_TIMEOUT_SEC) {
  lock_dir <- paste0(target_path, ".lock")
  deadline <- Sys.time() + timeout_sec
  acquired <- FALSE

  repeat {
    acquired <- suppressWarnings(
      dir.create(lock_dir, showWarnings = FALSE)
    )
    if (acquired) break

    if (lock_is_stale(lock_dir)) {
      message("Breaking a stale lock (older than ", LOCK_STALE_SEC,
              "s): ", lock_dir)
      unlink(lock_dir, recursive = TRUE)
      next
    }

    if (Sys.time() > deadline) {
      stop("Timed out after ", timeout_sec, "s waiting for the lock on ",
           target_path, " (holder: ", lock_holder(lock_dir), "). ",
           "NOTHING WAS WRITTEN -- re-run this scorer once the other ",
           "writer has finished. Remove ", lock_dir,
           " by hand only if you are certain no scorer is running.",
           call. = FALSE)
    }
    Sys.sleep(LOCK_POLL_SEC)
  }

  # Record who holds it, for the timeout message on the other side.
  writeLines(
    paste0("pid=", Sys.getpid(), " started=", format(Sys.time())),
    file.path(lock_dir, "holder.txt")
  )
  on.exit(unlink(lock_dir, recursive = TRUE), add = TRUE)

  force(expr)
}


lock_is_stale <- function(lock_dir) {
  info <- file.info(lock_dir)
  if (nrow(info) == 0 || is.na(info$mtime[1])) return(FALSE)
  as.numeric(difftime(Sys.time(), info$mtime[1], units = "secs")) >
    LOCK_STALE_SEC
}


lock_holder <- function(lock_dir) {
  holder_file <- file.path(lock_dir, "holder.txt")
  if (!file.exists(holder_file)) return("unknown")
  paste(readLines(holder_file, warn = FALSE), collapse = " ")
}
