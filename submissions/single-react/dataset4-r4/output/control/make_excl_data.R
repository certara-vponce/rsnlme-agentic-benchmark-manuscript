# Defect-excluded record set (autonomy contract §2.6).
# Rule (defect definition, not outcome): drop observation records (EVID == 0) with TIME <= the
# subject's dose time — no drug can be present at/before the only oral dose of a single-dose study.
d <- read.csv("dataset4.csv", stringsAsFactors = FALSE, na.strings = c("NA", ".", ""))
dose_t <- tapply(d$TIME[d$EVID == 1], d$ID[d$EVID == 1], min)
drop <- d$EVID == 0 & d$TIME <= dose_t[as.character(d$ID)]
cat("Excluded records:\n"); print(d[drop, c("ID", "TIME", "DV")])
out <- d[!drop, ]
write.csv(out, "dataset4_excl.csv", row.names = FALSE, na = ".")
cat("rows in:", nrow(d), " rows out:", nrow(out), " obs out:", sum(out$EVID == 0), "\n")
