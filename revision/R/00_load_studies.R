# Loads the five studies with the EXACT exclusion rules of analysis/greyhound_report.Rmd
# by evaluating its loading chunks (no re-implementation). Repository study6 = paper Study 5.
# Run from the project root.
suppressPackageStartupMessages({
  library(tidyverse); library(lme4); library(lmerTest); library(BayesFactor)
})
.rmd <- readLines("analysis/greyhound_report.Rmd")
.run_chunk <- function(label) {
  start <- which(.rmd == sprintf("```{r %s}", label) | startsWith(.rmd, sprintf("```{r %s,", label))) + 1L
  stopifnot(length(start) == 1L)
  end <- which(seq_along(.rmd) > start & .rmd == "```")[1L] - 1L
  eval(parse(text = .rmd[start:end]), envir = globalenv())
}
for (lab in c("helpers", "load-s1", "s1-traj", "load-s2", "load-s3", "load-s4", "load-s6")) .run_chunk(lab)
