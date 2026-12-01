#!/usr/bin/env Rscript
# submissions/scripts/param_mapping.R
#
# Label-first mapping from a submission's THETA/OMEGA/SIGMA rows to truth.yaml's
# parameter names. Replaces a pure-positional mapping (row j <-> the j-th truth
# parameter), which produced a plausible table of wrong numbers whenever the
# fitted parameter order didn't happen to match truth's list order.
#
# Mapping order per parameter, highest precedence first:
#   1. mapping.yml override sidecar (submissions/<arch>/<run-id>/analysis/mapping.yml),
#      if present.
#   2. Direct identity match: the row's label, normalized, equals a truth
#      parameter name, normalized. Handles literal truth-key spellings
#      (KREL, T0, KDEG, KINT, KON, KOFF, CL_SG, ...) with no guessing.
#   3. Per-analyte match: the base parameter AND the species must resolve
#      independently -- the species only from a qualifier the submission itself
#      declared. Inert on a single-analyte rung.
#   4. Alias-table + qualifier lookup: standard PK abbreviations (CL, V, VC,
#      VP, KA, Q, ...) and qualifier words ("central", "peripheral") that
#      unambiguously imply a role.
#   5. Unmapped -- reported as such, never guessed by bare row position.
#
# Deliberately NOT in the alias table: bespoke mechanistic abbreviations
# (CLAB, CLPAY, KDEC, KDE, FR, TGSC, KG, KDM, KTR, VPAY1/2, ...) seen on the
# ADC/CAR-T rungs. Guessing what these "probably" mean would fabricate
# confidence the mapper doesn't have -- these rungs' cross-parameterization
# mismatch (mechanistic rate constants vs. truth's own parameter set) is a
# real finding, not a mapping bug to paper over.

# ---- label / name normalization ---------------------------------------------

#' Uppercase, strip everything but letters/digits. "[CL]" / "cl" / "C L" -> "CL"
norm_token <- function(x) {
  if (is.null(x) || is.na(x) || !nzchar(trimws(x))) return("")
  toupper(gsub("[^A-Za-z0-9]", "", x))
}

#' Split a label into whitespace/punctuation-delimited tokens, normalized.
#' Handles trailing prose ("IIV-Q, persistence exchange - watch for...") and
#' scale prefixes ("log10 KREL") by letting the caller test every token
#' rather than assuming the name is always the first or only one.
label_tokens <- function(label) {
  if (is.null(label) || is.na(label) || !nzchar(trimws(label))) return(character(0))
  toks <- strsplit(label, "[^A-Za-z0-9]+")[[1]]
  toks <- toks[nzchar(toks)]
  toupper(toks)
}

# ---- alias table -------------------------------------------------------------

ALIAS_TABLE <- c(
  CL = "cl", Q = "q", KA = "ka", KREL = "krel",
  V = "vc", VC = "vc", V1 = "vc",
  VP = "vp",
  T0 = "t0", KDEG = "kdeg", KINT = "kint", KON = "kon", KOFF = "koff",
  FDEPOT = "fdepot", F1 = "fdepot",
  IMAX = "imax", EMAX = "emax", IC50 = "ic50", EC50 = "ec50",
  KIN = "kin", KOUT = "kout",
  # Cellular-kinetics (expansion/contraction) landmarks. The canonical spellings
  # -- CMAX, TMAX, ALPHA, BETA, FOLDX, FB -- already resolve by normalized
  # identity and need nothing here; these are the near-miss spellings a modeller
  # plausibly writes instead, which otherwise cost a well-recovered parameter its
  # score on orthography alone. norm_token() strips punctuation, so FOLDEXPANSION
  # also catches FOLD_EXPANSION and fold-expansion.
  CPEAK = "cmax", TPEAK = "tmax",
  FOLDEXP = "foldx", FOLDEXPANSION = "foldx"
)
# Deliberately absent: KG, RHO, KGROWTH, KDEATH, KDEC and other mechanistic rate
# constants. Those are not synonyms of the landmarks -- a growth rate is a
# different quantity from a fold-expansion or a peak level, and aliasing one to
# the other would report a bias between two things that are not the same
# measurement. A rate-constant model is unmapped against landmark truth because
# it genuinely fitted something else, which is the honest outcome; the fix is to
# parameterize in landmark terms, not
# to widen the table until the names collide.
# Deliberately absent: V2/V3/V4/Q2/Q3/Q4 -- which physical compartment these
# name depends on the model's own parameterization, so a flat alias would guess
# wrong on whichever family it wasn't written for.

# Substring qualifiers, checked against the whole normalized label (not
# token-split) so "V2 central"/"V3 peripheral"-style labels resolve without
# needing V2/V3 in the alias table at all.
QUALIFIER_TABLE <- c(CENTRAL = "vc", PERIPHER = "vp")

#' Is a label a recognised parameter family -- one the mapper knows but truth may not carry?
#'
#' TRUE when any token of the label is in the flat alias table (`Q`, `VP`, ...). Used only to word
#' an unmapped row's note: a recognised family absent from truth is the submission fitting something
#' the simulator did not have (`extra`), not a labelling defect.
known_parameter_family <- function(label) {
  toks <- label_tokens(label)
  if (length(toks) == 0L) return(FALSE)
  any(toks %in% names(ALIAS_TABLE))
}
# ---- per-analyte qualifiers (multi-analyte rungs) -----------------------------
# When several species of the same molecule are measured, both sides name the
# same physical parameter once per species -- truth as `cl_sg`/`cl_pl`/`cl_tab`,
# the fitted model as `CLC`/`CLP`/`CLA`. A base-name match alone is therefore
# ambiguous, and a base-name match against the wrong species is worse than no
# match: it reports a recovery number computed from two unrelated quantities.
# So resolution here requires BOTH halves to succeed independently -- the base
# parameter AND the species -- and either half failing leaves the row unmapped.
#
# The species half is never inferred from the label's shape. A trailing letter
# counts as a species tag only when the submission itself declared that letter
# (`structure.yaml`'s `multi_analyte.analytes`, or a `mapping.yml` `analytes:`
# block). Without a declaration, `CLC` is just a label ending in C; reading it
# as CL+C would attach a species to every label that happens to end in a letter
# some other analyte uses.

# Canonical roles shared by both sides. A role names the *quantity*, which is
# what makes a mismatch detectable: `naked_antibody` (unconjugated carrier
# alone) and `total_antibody` (conjugated + unconjugated) are different
# measurements, so a submission declaring one cannot capture truth's other.
ANALYTE_ROLES <- c("conjugate", "payload", "total_antibody",
                   "naked_antibody", "parent", "metabolite")

# One pair of roles is an exception, on a linked model whose total-antibody
# prediction is the SUM over the conjugated and unconjugated compartments. The
# volume dividing that sum is the volume the total-antibody observations were
# actually fitted against, and the clearance paired with it likewise -- so the
# quantities do correspond, even though the declared role names one component.
# Treating them as necessarily incomparable dropped two parameters that had
# recovered to +2.8% and -16.3%, which is the outcome the rule meant to prevent.
#
# The equivalence lives here, in the comparison, and NOT in what a submission may
# declare: a submission still declares the quantity it modelled, so the report
# can always say a match was made across the pair. Genuinely different
# quantities (a peripheral compartment truth has and the model does not) still go
# unmatched -- this rescues the vocabulary mismatch, not the structural one.
ROLE_EQUIVALENCE <- list(c("naked_antibody", "total_antibody"))

#' TRUE when two roles name the same measurement, or an equivalent one.
roles_compatible <- function(a, b) {
  if (length(a) != 1L || length(b) != 1L || is.na(a) || is.na(b)) return(FALSE)
  if (identical(a, b)) return(TRUE)
  any(vapply(ROLE_EQUIVALENCE, function(pair) all(c(a, b) %in% pair),
             logical(1)))
}

# Truth-side species spellings. Each dataset writes its own abbreviation into
# its parameter names, so THIS TABLE IS A PER-RUNG VOCABULARY, not a general
# one: a dataset spelling the conjugated species `adc` rather than `sg` needs a
# row added here before any of its parameters can map, and there is no rule that
# derives one spelling from the other. It is a closed lookup on purpose -- an
# unlisted suffix leaves the truth name whole, which then matches nothing and is
# reported as unmapped, rather than being assigned whichever role looked close.
TRUTH_SPECIES_ROLES <- c(
  sg  = "conjugate",
  pl  = "payload",
  tab = "total_antibody"
)

#' Split a trailing species suffix off a truth parameter name.
#'
#' `cl_sg` -> base "cl" + role "conjugate"; `krel` -> base "krel", no role.
#' Only a suffix listed in `species_roles` is split off, so an unrecognized
#' trailing token stays attached to the base.
split_truth_species <- function(name, species_roles = TRUTH_SPECIES_ROLES) {
  parts <- strsplit(name, "_", fixed = TRUE)[[1]]
  if (length(parts) >= 2) {
    tail_tok <- tolower(parts[length(parts)])
    if (tail_tok %in% names(species_roles)) {
      return(list(base = paste(parts[-length(parts)], collapse = "_"),
                  role = species_roles[[tail_tok]]))
    }
  }
  list(base = name, role = NA_character_)
}

#' Read a submission's declared analyte qualifiers as a qualifier -> role map.
#'
#' `struct` is the parsed `structure.yaml`; `override` the parsed `mapping.yml`.
#' Both accept the same shape under `analytes:` -- a list of entries carrying a
#' canonical `role` plus the `label_qualifier` the submission used in its own
#' `;[LABEL]`s. The older plain list of analyte names is still valid and simply
#' declares nothing, since a display name says nothing about label spelling.
#' `mapping.yml` wins where both are present: it is the hand-curated escape
#' hatch for a submission that declared nothing.
#'
#' An entry missing either half, or naming a role outside `ANALYTE_ROLES`, is
#' dropped -- a half-declaration is not a declaration.
read_analyte_qualifiers <- function(struct = NULL, override = NULL) {
  entries <- NULL
  if (!is.null(override) && !is.null(override$analytes)) {
    entries <- override$analytes
  } else if (!is.null(struct)) {
    entries <- struct$model$multi_analyte$analytes
  }
  if (is.null(entries) || !is.list(entries) || length(entries) == 0) {
    return(character(0))
  }

  quals <- character(0)
  for (e in entries) {
    if (!is.list(e)) next
    role <- if (is.null(e$role)) "" else tolower(trimws(as.character(e$role)[1]))
    qual <- norm_token(if (is.null(e$label_qualifier)) "" else
                         as.character(e$label_qualifier)[1])
    if (!nzchar(qual) || !(role %in% ANALYTE_ROLES)) next
    quals[[qual]] <- role
  }
  quals
}

#' Resolve which analyte a label refers to, using only declared qualifiers.
#'
#' Returns `list(base, role)` when exactly one role and one base survive, else
#' NULL. Each declared qualifier is tested as a whole token of the label and as
#' a trailing suffix of a token (`CLC` + qualifier `C` -> base `CL`); a
#' qualifier never consumes a whole token as its base, so a label that *is* the
#' qualifier contributes an empty base and matches nothing. Two qualifiers
#' implying different roles, or the same role at different bases, is an
#' ambiguity and resolves to nothing rather than to a coin flip.
split_label_species <- function(label, qualifier_roles) {
  if (length(qualifier_roles) == 0) return(NULL)
  toks <- label_tokens(label)
  if (length(toks) == 0) return(NULL)

  hits <- list()
  for (i in seq_along(toks)) {
    tok <- toks[i]
    for (q in names(qualifier_roles)) {
      if (identical(tok, q)) {
        hits[[length(hits) + 1L]] <- list(
          base = paste(toks[-i], collapse = ""),
          role = qualifier_roles[[q]])
      } else if (nchar(tok) > nchar(q) &&
                 identical(substring(tok, nchar(tok) - nchar(q) + 1L), q)) {
        hits[[length(hits) + 1L]] <- list(
          base = substring(tok, 1L, nchar(tok) - nchar(q)),
          role = qualifier_roles[[q]])
      }
    }
  }
  if (length(hits) == 0) return(NULL)
  if (length(unique(vapply(hits, `[[`, character(1), "role"))) != 1 ||
      length(unique(vapply(hits, `[[`, character(1), "base"))) != 1) {
    return(NULL)
  }
  hits[[1]]
}

#' Does a base name taken off a label denote the same parameter as a truth base?
#'
#' Normalized equality first, then the alias table -- which is how `V1` reaches
#' truth's `vc`. A base neither resolves still fails here, so a successfully
#' resolved species cannot drag an unresolvable base into a match.
base_matches_truth <- function(label_base, truth_base) {
  lb <- norm_token(label_base)
  tb <- norm_token(truth_base)
  if (!nzchar(lb) || !nzchar(tb)) return(FALSE)
  if (identical(lb, tb)) return(TRUE)
  if (lb %in% names(ALIAS_TABLE) &&
      identical(norm_token(ALIAS_TABLE[[lb]]), tb)) {
    return(TRUE)
  }
  FALSE

}

#' Find the one truth key whose base AND species both match this label.
#'
#' Returns `list(key, role_match, label_role, truth_role)`; `key` is
#' NA_character_ unless exactly one candidate survives. `role_match` is "exact"
#' when the declared role is the one truth names, "equivalent" when the two are
#' an equivalent pair (see ROLE_EQUIVALENCE), NA when unmapped. Truth keys with
#' no species suffix are skipped entirely: they are reached by direct identity
#' or the alias table, not by species matching.
#'
#' An exact-role candidate always wins. The equivalence is a fallback consulted
#' only when no exact match exists, so it can rescue a row that would otherwise
#' be unmapped but can never take a key away from the role that truly names it.
resolve_analyte_key <- function(label, truth_names, qualifier_roles,
                                species_roles = TRUTH_SPECIES_ROLES) {
  none <- list(key = NA_character_, role_match = NA_character_,
               label_role = NA_character_, truth_role = NA_character_)
  lbl <- split_label_species(label, qualifier_roles)
  if (is.null(lbl)) return(none)

  exact <- character(0)
  equivalent <- character(0)
  equivalent_roles <- character(0)
  for (tn in truth_names) {
    ts <- split_truth_species(tn, species_roles)
    if (is.na(ts$role)) next
    if (!base_matches_truth(lbl$base, ts$base)) next
    if (identical(ts$role, lbl$role)) {
      exact <- c(exact, tn)
    } else if (roles_compatible(ts$role, lbl$role)) {
      equivalent <- c(equivalent, tn)
      equivalent_roles <- c(equivalent_roles, ts$role)
    }
  }

  if (length(exact) == 1) {
    return(list(key = exact, role_match = "exact",
                label_role = lbl$role, truth_role = lbl$role))
  }
  if (length(exact) == 0 && length(equivalent) == 1) {
    return(list(key = equivalent, role_match = "equivalent",
                label_role = lbl$role, truth_role = equivalent_roles))
  }
  none
}

#' TRUE when any of these truth keys carries a recognized species suffix, i.e.
#' when a per-analyte qualifier is needed to map this rung at all. Lets a caller
#' report a missing declaration instead of silently producing an empty mapping.
truth_needs_analyte_qualifier <- function(truth_names,
                                          species_roles = TRUTH_SPECIES_ROLES) {
  any(!is.na(vapply(truth_names,
                    function(n) split_truth_species(n, species_roles)$role,
                    character(1))))
}

# ---- mapping.yml override sidecar --------------------------------------------

#' Read an optional per-run mapping override. Format:
#'   theta: {THETA1: cl, THETA3: q}
#'   omega: {OMEGA(1,1): cl}
#'   analytes:                       # optional; see read_analyte_qualifiers()
#'     - {role: conjugate, label_qualifier: C}
#' The three family blocks are keyed by the row's `name` column (THETA<n> /
#' OMEGA(i,j) / SIGMA(i,j)) and valued by the truth parameter name it maps to.
#' The `analytes:` block instead supplies the per-analyte declaration for a
#' submission whose own `structure.yaml` carries none, so a whole species can be
#' resolved without listing every row by hand. Returns empty blocks when the
#' file doesn't exist -- this is the "ask the user once, cache the answer" step.
read_mapping_override <- function(mapping_path) {
  empty <- list(theta = list(), omega = list(), sigma = list(),
                analytes = NULL)
  if (is.null(mapping_path) || !file.exists(mapping_path)) return(empty)
  ov <- yaml::read_yaml(mapping_path)
  list(
    theta = if (!is.null(ov$theta)) ov$theta else list(),
    omega = if (!is.null(ov$omega)) ov$omega else list(),
    sigma = if (!is.null(ov$sigma)) ov$sigma else list(),
    analytes = ov$analytes
  )
}

# ---- core row-to-truth-key resolver ------------------------------------------

#' Resolve one row's label to a truth parameter name.
#'
#' `truth_names` is the vector of candidate truth keys for this family (e.g.
#' `names(truth$fixed_effects_natural)` for THETA). `analyte_map` is the declared
#' qualifier -> role map (empty on a single-analyte rung, where the whole analyte
#' step is inert). Returns a list(key, confidence, role_note) where confidence is
#' one of "override" | "label" | "unmapped", key is NA_character_ when
#' unmapped, and role_note is NA except on a match made across an equivalent
#' role pair, where it carries the sentence the score report's Caveats prints.
resolve_label <- function(label, truth_names, override_key = NULL,
                          analyte_map = character(0)) {
  mapped <- function(key, confidence, role_note = NA_character_) {
    list(key = key, confidence = confidence, role_note = role_note)
  }

  if (!is.null(override_key) && nzchar(override_key)) {
    return(mapped(override_key, "override"))
  }

  norm_truth <- setNames(vapply(truth_names, norm_token, character(1)), truth_names)

  # 2. direct identity match against a truth key, normalized
  lbl_norm <- norm_token(label)
  if (nzchar(lbl_norm)) {
    hit <- names(norm_truth)[norm_truth == lbl_norm]
    if (length(hit) == 1) return(mapped(hit, "label"))
  }

  # 2b. base + declared species, both required. Ahead of the plain alias table
  # because a species-qualified label is the more specific evidence, and inert
  # unless a declaration exists AND truth uses species suffixes -- so nothing
  # below this point changes on a single-analyte rung.
  analyte <- resolve_analyte_key(label, truth_names, analyte_map)
  if (!is.na(analyte$key)) {
    note <- if (identical(analyte$role_match, "equivalent")) {
      sprintf(paste0("matched across an equivalent role pair: the submission ",
                     "declared `%s`, truth names `%s`"),
              analyte$label_role, analyte$truth_role)
    } else {
      NA_character_
    }
    return(mapped(analyte$key, "label", note))
  }

  # 3. alias table / qualifier, token-by-token
  toks <- label_tokens(label)
  if (length(toks) > 0) {
    for (tok in toks) {
      if (tok %in% names(ALIAS_TABLE)) {
        role <- ALIAS_TABLE[[tok]]
        if (role %in% truth_names) return(mapped(role, "label"))
      }
    }
    lbl_upper <- toupper(gsub("[^A-Za-z]", "", label))
    for (q in names(QUALIFIER_TABLE)) {
      if (grepl(q, lbl_upper, fixed = TRUE)) {
        role <- QUALIFIER_TABLE[[q]]
        if (role %in% truth_names) return(mapped(role, "label"))
      }
    }
  }

  mapped(NA_character_, "unmapped")
}

#' Map every non-fixed THETA row to a truth fixed-effect name.
#'
#' Returns a data.frame with one row per element of `theta_rows`: `truth_key`
#' (NA if unmapped) and `confidence`.
map_theta_rows <- function(theta_rows, truth_names,
                           override = NULL, analyte_map = character(0)) {
  ov <- if (!is.null(override)) override$theta else list()

  results <- lapply(seq_len(nrow(theta_rows)), function(i) {
    row <- theta_rows[i, ]
    ov_key <- ov[[row$name]]
    resolve_label(row$label, truth_names,
                  override_key = if (is.null(ov_key)) NULL else as.character(ov_key),
                  analyte_map = analyte_map)
  })

  data.frame(
    row_index  = seq_len(nrow(theta_rows)),
    name       = theta_rows$name,
    label      = theta_rows$label,
    truth_key  = vapply(results, function(r) if (is.na(r$key)) NA_character_ else r$key,
                        character(1)),
    confidence = vapply(results, `[[`, character(1), "confidence"),
    role_note  = vapply(results, function(r) {
      if (is.null(r$role_note)) NA_character_ else r$role_note
    }, character(1)),
    stringsAsFactors = FALSE
  )
}

#' Map every non-fixed OMEGA *diagonal* row to a truth omega_diagonal name.
#'
#' Truth's own diagonal keys carry an `eta` (or `etal`, for log-scale
#' parameters) prefix over the same base name used for THETA (`etalcl` ->
#' `cl`, `etacl_sg` -> `cl_sg` -- the two prefix conventions coexist across
#' this project's six truth.yaml files). The OMEGA row's own label typically
#' carries an `IIV-` prefix over the same base name ("IIV-CL"). Both sides are
#' stripped to their base name and matched through the same alias table THETA
#' uses; position-by-THETA-order is the fallback when the OMEGA label is
#' absent.
map_omega_diag_rows <- function(omega_diag_rows, truth_omega_names,
                                theta_mapping = NULL, override = NULL,
                                analyte_map = character(0)) {
  base_names <- sub("^etal?", "", truth_omega_names)
  names(base_names) <- truth_omega_names   # base -> full omega key
  ov <- if (!is.null(override)) override$omega else list()

  results <- lapply(seq_len(nrow(omega_diag_rows)), function(i) {
    row <- omega_diag_rows[i, ]
    ov_key <- ov[[row$name]]
    if (!is.null(ov_key)) {
      return(list(key = as.character(ov_key), confidence = "override",
                  role_note = NA_character_))
    }

    stripped <- sub("^IIV-?", "", row$label, ignore.case = TRUE)
    # resolve_label() is given the *values* of base_names (the stripped truth
    # base names, e.g. "cl") as its candidate set, so it returns one of those
    # values back as `key` -- look up which full omega key (e.g. "etalcl")
    # that value belongs to, not index base_names by it directly (base_names
    # is keyed by the full omega name, not by the base name).
    r <- resolve_label(stripped, unname(base_names), analyte_map = analyte_map)
    if (!is.na(r$key)) {
      full_key <- names(base_names)[base_names == r$key][1]
      if (!is.na(full_key)) {
        return(list(key = full_key, confidence = r$confidence,
                    role_note = r$role_note))
      }
    }

    # positional-by-THETA-order fallback: OMEGA row i <-> THETA row i's truth key
    if (!is.null(theta_mapping) && row$index <= nrow(theta_mapping)) {
      tk <- theta_mapping$truth_key[row$index]
      if (!is.na(tk)) {
        omega_key <- names(base_names)[base_names == tk]
        if (length(omega_key) == 1) {
          return(list(key = omega_key, confidence = "convention",
                      role_note = NA_character_))
        }
      }
    }
    list(key = NA_character_, confidence = "unmapped",
         role_note = NA_character_)
  })

  data.frame(
    row_index  = seq_len(nrow(omega_diag_rows)),
    name       = omega_diag_rows$name,
    label      = omega_diag_rows$label,
    truth_key  = vapply(results, function(r) if (is.na(r$key)) NA_character_ else r$key,
                        character(1)),
    confidence = vapply(results, `[[`, character(1), "confidence"),
    role_note  = vapply(results, function(r) {
      if (is.null(r$role_note)) NA_character_ else r$role_note
    }, character(1)),
    stringsAsFactors = FALSE
  )
}

#' Given `matches` (integer row indices into a resolved theta_map/omega_map
#' that all resolved to the same truth key), return the index of the
#' highest-confidence one. Ties (same confidence tier) keep the first by
#' original row order, via which.max()'s own tie behaviour. Never picks
#' "whichever row happened to be declared first" over a better-evidenced
#' match (e.g. a `V2`-labelled row's positional
#' "convention" guess winning a truth slot away from the row actually
#' *labelled* for it).
best_match <- function(matches, confidence) {
  rank <- c(override = 3L, label = 2L, convention = 1L, unmapped = 0L)
  matches[which.max(rank[confidence[matches]])]
}

# ---- declared THETA scale -----------------------------------------------------
# A fitted THETA is either the parameter itself (`CL = THETA(1)`) or its
# logarithm (`CL = EXP(THETA(1) + ETA(1))`). Which one it is is a property of the
# model code, so the submission *declares* it in parameters.csv's `scale`
# column and the scorer reads that declaration.
#
# It must never be inferred by evaluating both readings and keeping whichever
# lands closer to the truth value: that lets the sealed answer pick the
# measurement, and since the closer reading is chosen by construction it can only
# ever flatter the fit. An absent, blank or unrecognised declaration therefore
# leaves the parameter *unscored* and says so -- refusing to measure is the
# honest outcome; guessing is not, and silently dropping it is worse than either.
THETA_SCALES <- c("natural", "log")

#' Normalize one declared scale value. NA when absent, blank or unrecognised.
normalize_theta_scale <- function(x) {
  if (length(x) != 1L || is.na(x)) return(NA_character_)
  v <- tolower(trimws(as.character(x)))
  if (v %in% THETA_SCALES) v else NA_character_
}

#' Natural-scale value of an estimate under its declared scale.
#'
#' NA_real_ for any scale other than the two declared ones, so a caller that
#' forgets to check `normalize_theta_scale()` first still cannot produce a
#' number -- it produces a missing value that has to be reported.
apply_theta_scale <- function(estimate, scale) {
  if (identical(scale, "natural")) return(as.numeric(estimate))
  if (identical(scale, "log")) return(exp(as.numeric(estimate)))
  NA_real_
}

#' Per-row declared scale for a set of THETA rows.
#'
#' One output row per input row: `scale` ("natural"/"log", NA when undetermined)
#' and `reason` (why it is NA; "" when it is not). A parameters.csv written
#' before the column existed makes the whole family undetermined rather than
#' letting the scorer fall back to a guess.
theta_declared_scales <- function(theta_rows) {
  n <- nrow(theta_rows)
  row_names <- if (n == 0) character(0) else as.character(theta_rows$name)

  if (!"scale" %in% names(theta_rows)) {
    return(data.frame(
      row_index = seq_len(n), name = row_names,
      scale = rep(NA_character_, n),
      reason = rep("parameters.csv has no `scale` column", n),
      stringsAsFactors = FALSE))
  }

  raw <- if (n == 0) character(0) else as.character(theta_rows$scale)
  scale <- vapply(raw, normalize_theta_scale, character(1), USE.NAMES = FALSE)
  reason <- vapply(seq_len(n), function(i) {
    if (!is.na(scale[i])) return("")
    if (is.na(raw[i]) || !nzchar(trimws(raw[i]))) return("`scale` is blank")
    paste0("`scale` is ", shQuote(trimws(raw[i])), ", not one of natural/log")
  }, character(1))

  data.frame(row_index = seq_len(n), name = row_names, scale = scale,
             reason = reason, stringsAsFactors = FALSE)
}

# ---- residual-model class equivalence -----------------------------------------
# `residual.model` is a scored structural field, so its comparison has to be
# about the variance structure and not about which of several names a workflow
# chose for it.
#
# Additive error on a log-transformed DV is the same variance structure as
# proportional error: log(DV) = log(F) + eps gives DV = F*exp(eps), whose
# coefficient of variation is constant in F (approximately the residual SD, for
# small SD). That is exactly why log-transform-both-sides is used as a
# better-conditioned parameterization of a proportional model -- the two names
# describe one model, so they are one class here.
#
# The two are not the same *distribution*: log-additive yields a lognormal
# residual, F*(1+eps) a symmetric normal that can go negative. But the axis being
# scored asks whether the error scales with the prediction, not what shape it
# has, and a submission that fitted LTBS with additive error answered that
# question correctly. Scoring it as a structural miss reads a naming convention
# as a wrong answer.
#
# `domain` is deliberately NOT consulted. It is not a scored field, so it must
# not decide this verdict in either direction; the class name is the whole input.
#
# An unrecognised spelling is NOT collapsed onto a default. It comes back
# normalized but intact, so it still compares literally and a genuine mismatch
# still fails. Mapping an unknown name onto a plausible class is how an
# equivalence table turns into a blanket pass.
RESIDUAL_CLASS_ALIASES <- c(
  # constant-CV: error scales with the prediction
  proportional         = "proportional",
  prop                 = "proportional",
  logadditive          = "proportional",
  additivelog          = "proportional",
  # constant-SD: error independent of the prediction
  additive             = "additive",
  add                  = "additive",
  # both terms
  combined             = "combined",
  comb                 = "combined",
  additiveproportional = "combined",
  proportionaladditive = "combined",
  addprop              = "combined",
  propadd              = "combined"
)

RESIDUAL_CLASSES <- unique(unname(RESIDUAL_CLASS_ALIASES))

#' Canonical class name for a residual-model declaration
#'
#' Normalization strips case and every non-letter, so `log_additive`,
#' `log-additive` and `Log Additive` are one key. NA_character_ when nothing was
#' declared: absent is not a class.
canonical_residual_class <- function(x) {
  if (is.null(x) || length(x) != 1L || is.na(x)) return(NA_character_)
  key <- tolower(gsub("[^A-Za-z]", "", as.character(x)))
  if (!nzchar(key)) return(NA_character_)
  if (key %in% names(RESIDUAL_CLASS_ALIASES)) {
    RESIDUAL_CLASS_ALIASES[[key]]
  } else {
    key
  }
}

#' Is this declaration a residual class the equivalence table recognises?
#'
#' Used to tell a real disagreement apart from an unlisted spelling in the score
#' report -- the difference matters, because the second is the very failure mode
#' this equivalence exists to remove.
is_known_residual_class <- function(x) {
  cc <- canonical_residual_class(x)
  !is.na(cc) && cc %in% RESIDUAL_CLASSES
}

#' Do two residual-model declarations name the same variance structure?
#'
#' FALSE when either side declared nothing. The previous comparison was a bare
#' identical(), and identical(NULL, NULL) is TRUE -- so a submission that
#' declared no residual model at all scored this axis as a match whenever truth
#' also had no value to compare. A scored field with nothing on either side is
#' unverified, not correct.
residual_class_match <- function(truth_value, submitted_value) {
  tc <- canonical_residual_class(truth_value)
  sc <- canonical_residual_class(submitted_value)
  !is.na(tc) && !is.na(sc) && identical(tc, sc)
}

#' Classify each non-fixed SIGMA row as "prop" (score vs. prop_cv), "add"
#' (score vs. add_sd if truth declares one, else extra/unscorable), or
#' "unmapped" (nothing resolved a residual role).
#'
#' The role comes from the submission's DECLARED residual class, canonicalized
#' the same way the structural `residual.model` axis canonicalizes it, and only
#' falls back to `;[LABEL]` text when no usable class was declared.
#'
#' That order matters, and reversing it was a real defect. A class is the
#' variance structure implied on the *natural* scale, so `log_additive` and
#' `proportional` are one class; a label, by contrast, describes the `$ERROR`
#' algebra and therefore encodes the *domain*. Reading the role off the label
#' meant an honest `;[log-add-err]` on an LTBS model resolved to "add", found no
#' `add_sd` in a proportional truth, and lost its comparison entirely -- while
#' the identical model labelled `;[prop-err-log]` scored normally. The verdict
#' followed the wording of a comment, and the more descriptive wording was the
#' one that lost. It cost 16 SIGMA rows across 12 of the 23 v4 rows.
#'
#' `combined` is the one class a declaration cannot resolve on its own: it
#' implies two SIGMA rows carrying different roles, and only the labels say
#' which is which. So it defers to the label path rather than guessing.
#'
#' An unrecognised declaration is not trusted either -- same rule as
#' `canonical_residual_class()`, which returns an unknown spelling intact rather
#' than collapsing it onto a plausible default.
#'
#' Multi-analyte datasets declare one SIGMA diagonal per analyte,
#' all sharing the *same* truth `prop_cv` (truth writes a single scalar
#' residual value applied identically to every analyte) -- so each is scored
#' independently against that one target, not just the first SIGMA row as the
#' pre-mapper scorer did.
classify_sigma_rows <- function(sigma_rows, declared_class = NULL) {
  # unname() so both branches return the same shape -- vapply() over the labels
  # would otherwise name the vector, and data.frame() can lift those names into
  # row.names for one branch and not the other.
  by_label <- function() {
    unname(vapply(sigma_rows$label, function(lbl) {
      if (grepl("prop", lbl, ignore.case = TRUE)) "prop"
      else if (grepl("add", lbl, ignore.case = TRUE)) "add"
      else if (!nzchar(trimws(lbl)) && nrow(sigma_rows) == 1) "prop"  # legacy: unlabeled, single sigma
      else "unmapped"
    }, character(1)))
  }

  declared <- canonical_residual_class(declared_class)
  role <- if (!is.na(declared) && declared %in% c("proportional", "additive")) {
    rep(if (identical(declared, "proportional")) "prop" else "add",
        nrow(sigma_rows))
  } else {
    by_label()
  }

  data.frame(row_index = seq_len(nrow(sigma_rows)), name = sigma_rows$name,
             label = sigma_rows$label, role = role, stringsAsFactors = FALSE)
}
