# Defect-exclusion copy (aw-autonomous-execution §2.6).
# Rule (stated on the defect, not the fit): an observation recorded at or before the
# subject's first (and only) dose in a single-dose oral study cannot carry drug, so it is
# inconsistent with its own dose record. Flag it C; the
# translator drops C-flagged rows. The dataset fixture is not modified.
d <- read.csv("dataset4_nm.csv", colClasses = "character")
is_dose <- d$EVID == "1"
first_dose <- tapply(as.numeric(d$TIME[is_dose]), d$ID[is_dose], min)
rule <- d$EVID == "0" & as.numeric(d$TIME) <= first_dose[d$ID]
cat("rule: EVID == 0 & TIME <= first dose time; records flagged:", sum(rule), "\n")
print(d[rule, ])
d$C[rule] <- "C"
write.csv(d, "dataset4_nm_excl.csv", row.names = FALSE, quote = FALSE, na = "")
