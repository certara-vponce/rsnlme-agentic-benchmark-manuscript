# Prevent any git subprocess this R session spawns (renv's own status/restore
# probes, or submissions/scripts/provenance.R's `git rev-parse`) from invoking
# an inherited IDE askpass script. VSCode/Positron sets GIT_ASKPASS/SSH_ASKPASS
# globally to a script that talks back over its own IPC channel -- outside an
# actual IDE terminal that channel isn't there, so the script fails and renv
# prints an askpass warning on every invocation that touches git. Nothing this
# project's tooling does with git needs interactive credentials.
Sys.setenv(GIT_TERMINAL_PROMPT = "0")
Sys.setenv(GIT_ASKPASS = "echo")
Sys.setenv(SSH_ASKPASS = "echo")

source("renv/activate.R")
