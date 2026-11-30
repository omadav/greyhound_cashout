# Sensitivity: main findings under the primary sample (report exclusions) and a lenient sample
# that retains participants who failed the outcome checks (all other criteria kept).
# Also: exclusions by group in Study 5, and PGSI by group among all completed Study 5 sessions.
source("revision/R/helpers.R")
core <- function(sample) {
  d <- load_trials(sample)
  pm <- d |> group_by(study, betting_f, pid, outcome) |> summarise(across(c(confidence, motivation, pleased, luck), mean)) |> ungroup()
  nmcl <- pm |> pivot_wider(id_cols = c(study, betting_f, pid), names_from = outcome, values_from = c(confidence, motivation, pleased, luck))
  ratings <- map_dfr(c("confidence", "motivation", "pleased", "luck"), function(v)
    nmcl |> group_by(study) |> group_modify(~ paired_bf(.x[[paste0(v, "_NM")]], .x[[paste0(v, "_CL")]], v)) |> ungroup())
  # next stake after NM vs CL
  b <- d |> filter(betting) |> group_by(pid) |> mutate(prev = lag(outcome)) |> ungroup() |> filter(prev %in% c("NM", "CL")) |>
    group_by(study, pid, prev) |> summarise(pct = 100 * mean(stake_prop)) |> pivot_wider(names_from = prev, values_from = pct)
  stakes <- b |> group_by(study) |> group_modify(~ paired_bf(.x$NM, .x$CL, "next stake % NM - CL")) |> ungroup()
  # Study 5 primary: confidence by group (one-tailed), and attenuation of the NM effect
  s5 <- d |> filter(study == "Study 5") |> group_by(pid, bet) |> summarise(conf = mean(confidence)) |> ungroup()
  conf <- welch_bf(s5$conf[s5$bet == 1], s5$conf[s5$bet == 0], "S5 confidence betting < no betting", "less")
  at <- nmcl |> filter(study == "Study 5")
  atten <- map_dfr(c("motivation", "pleased", "luck"), function(v) {
    dd <- at[[paste0(v, "_NM")]] - at[[paste0(v, "_CL")]]
    welch_bf(dd[at$betting_f == "betting"], dd[at$betting_f == "no betting"], paste("S5 NM - CL,", v, ": betting - no betting"))
  })
  list(ratings = ratings, stakes = stakes, conf = conf, atten = atten,
       n = d |> distinct(study, betting_f, pid) |> count(study, betting_f))
}
R <- list(primary = core("primary"), lenient = core("lenient"))

# Study 5 exclusions by group and PGSI among all completed sessions
source("revision/R/00_load_studies.R")
R$s5_excl <- s6_bypid |> group_by(group) |> summarise(n = n(), excluded = sum(exclude), pct = 100 * mean(exclude),
  outcome_check = sum(out_p < out_n), slider_check = sum(att_p < att_n), straight = sum(straight), fast = sum(med_rt < 2000, na.rm = TRUE))
R$s5_excl_test <- with(s6_bypid, fisher.test(table(group, exclude)))
all_pg <- s6_raw |> group_by(prolificPID) |> summarise(group = first(group), pgsi = first(pgsi_total)) |>
  left_join(s6_bypid |> select(prolificPID, exclude), by = "prolificPID")
R$s5_pgsi_all <- all_pg |> group_by(group) |> summarise(n = n(), mean = mean(pgsi, na.rm = TRUE), pct3plus = 100 * mean(pgsi >= 3, na.rm = TRUE))
R$s5_pgsi_all_test <- with(all_pg, welch_bf(pgsi[group == "betting"], pgsi[group == "no_betting"], "PGSI, all completed sessions"))
R$s5_pgsi_excluded <- all_pg |> group_by(group, exclude) |> summarise(n = n(), mean = mean(pgsi, na.rm = TRUE))
saveRDS(R, "revision/output/results_sensitivity.rds"); cat("saved results_sensitivity\n")
