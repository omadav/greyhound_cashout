# Phase 1: trial-level dataset across the five studies, with derived history variables,
# for the primary sample (report exclusions) and a lenient sample (outcome-check failures
# retained). Writes revision/output/trials.rds and revision/output/validation.txt.
source("revision/R/00_load_studies.R")

s1_traj_map <- s1 |> distinct(raceId, trajectory)   # Study 1 exploratory mapping
prep_raw <- function(raw, study, bypid) {
  raw |>
    mutate(study = study,
           condition = factor(condition, levels = cond_levels),
           raceId = as.integer(raceId),
           trajectory = if ("trajectory" %in% names(raw)) as.character(na_if(trajectory, "")) else NA_character_,
           group = if ("group" %in% names(raw)) as.character(group) else NA_character_,
           betStakePct = if ("betStakePct" %in% names(raw)) suppressWarnings(as.numeric(betStakePct)) else NA_real_,
           betAmount = if ("betAmount" %in% names(raw)) suppressWarnings(as.numeric(betAmount)) else NA_real_,
           balanceBefore = if ("balanceBefore" %in% names(raw)) suppressWarnings(as.numeric(balanceBefore)) else NA_real_,
           balanceAfter = if ("balanceAfter" %in% names(raw)) suppressWarnings(as.numeric(balanceAfter)) else NA_real_,
           hitFloor = if ("hitFloor" %in% names(raw)) as.logical(hitFloor) else NA) |>
    select(study, prolificPID, trialNumber, condition, raceId, trajectory, group,
           confidence, pleased, motivation, luck, confidenceStart, pleasedStart, motivationStart, luckStart,
           betStakePct, betAmount, balanceBefore, balanceAfter, hitFloor, pgsi_total, postraceRT_ms) |>
    left_join(bypid, by = "prolificPID")
}
# Inclusion flags. Primary = report rule. Lenient = same rule without the outcome check.
flag <- function(bypid, has_out = TRUE, has_rt = TRUE, has_consent = FALSE, has_group = FALSE) {
  b <- bypid
  if (!has_out) b$out_n <- b$out_p <- 0L
  if (!has_rt) b$med_rt <- Inf
  if (!has_consent) b$consented <- TRUE
  if (!has_group) b$n_groups <- 1L
  b |> transmute(prolificPID,
                 incl_primary = !(n_trials != 20 | n_groups != 1 | att_p < att_n | out_p < out_n | straight | med_rt < 2000 | !consented),
                 incl_lenient = !(n_trials != 20 | n_groups != 1 | att_p < att_n | straight | med_rt < 2000 | !consented),
                 failed_outcome_check = out_p < out_n)
}
f1 <- flag(s1_bypid, has_out = FALSE, has_rt = FALSE)
f2 <- flag(s2_bypid); f3 <- flag(s3_bypid, has_consent = TRUE); f4 <- flag(s4_bypid, has_consent = TRUE)
f6 <- flag(s6_bypid, has_consent = TRUE, has_group = TRUE)
# primary flags must reproduce the report's samples exactly
stopifnot(sum(f1$incl_primary) == N1, sum(f2$incl_primary) == N2, sum(f3$incl_primary) == N3,
          sum(f4$incl_primary) == N4, sum(f6$incl_primary) == N6)

raw_all <- bind_rows(
  prep_raw(s1_raw, "Study 1", f1) |> select(-trajectory) |> left_join(s1_traj_map, by = "raceId"),
  prep_raw(s2_raw, "Study 2", f2), prep_raw(s3_raw, "Study 3", f3),
  prep_raw(s4_raw, "Study 4", f4), prep_raw(s6_raw, "Study 5", f6)) |>
  mutate(trajectory = factor(trajectory, levels = traj_levels))

trials <- raw_all |>
  filter(incl_lenient) |>
  arrange(study, prolificPID, trialNumber) |>
  group_by(study, prolificPID) |>
  mutate(
    trial = row_number(),                                   # 1..20
    outcome = condition,
    win = outcome %in% c("CW", "NW"),
    betting = case_when(study %in% c("Study 1", "Study 2") ~ FALSE,
                        study %in% c("Study 3", "Study 4") ~ TRUE,
                        TRUE ~ group == "betting"),
    prev_outcome = lag(outcome),
    next_outcome = lead(outcome),
    conf_next = lead(confidence),                           # confidence before race t+1
    conf_change = conf_next - confidence,                   # change from before race t to before race t+1
    # cumulative counts of outcomes BEFORE race t (race t itself excluded)
    cum_NM = lag(cumsum(outcome == "NM"), default = 0L),
    cum_CL = lag(cumsum(outcome == "CL"), default = 0L),
    cum_NW = lag(cumsum(outcome == "NW"), default = 0L),
    cum_CW = lag(cumsum(outcome == "CW"), default = 0L),
    cum_win = cum_NW + cum_CW,
    # losing streak immediately before race t, and NMs inside it (= NMs since last win,
    # because the first race is always a win)
    .win_id = cumsum(win),
    .loss_run = ave(!win, .win_id, FUN = cumsum),
    loss_streak = lag(.loss_run, default = 0L),
    .nm_run = ave(outcome == "NM", .win_id, FUN = cumsum),
    nm_since_win = lag(.nm_run, default = 0L),
    # stakes: in Studies 3-5 the stake is chosen before race t, from the balance before t
    stake_prop = betStakePct, stake_pts = betAmount, balance = balanceBefore,
    pgsi = first(pgsi_total)) |>
  ungroup() |>
  select(-starts_with(".")) |>
  mutate(study = factor(study), pid = factor(paste(study, prolificPID)),
         betting_f = factor(if_else(betting, "betting", "no betting"), levels = c("no betting", "betting")),
         race = factor(raceId))
# NW/NM number in the session for the motivation analysis: prior exposure EXCLUDES race t.
saveRDS(trials, "revision/output/trials.rds")

# ---------------------------- validation ----------------------------------------
sink("revision/output/validation.txt")
P <- trials |> filter(incl_primary)
cat("PARTICIPANTS (primary / lenient)\n")
print(trials |> distinct(study, pid, incl_primary, betting_f) |> count(study, betting_f, incl_primary))
cat("\nOUTCOME COUNTS PER PARTICIPANT (all included in lenient sample)\n")
print(trials |> count(study, pid, outcome) |> pivot_wider(names_from = outcome, values_from = n) |>
        count(study, CW, NW, NM, CL))
cat("\nTRIALS PER PARTICIPANT\n"); print(trials |> count(study, pid) |> count(study, n))
cat("\nFIRST TRIAL OUTCOME\n"); print(trials |> filter(trial == 1) |> count(study, outcome))
cat("\nTHREE IDENTICAL OUTCOMES IN A ROW (should be 0)\n")
print(trials |> group_by(pid) |> mutate(r3 = outcome == lag(outcome) & outcome == lag(outcome, 2)) |>
        ungroup() |> group_by(study) |> summarise(n_violations = sum(r3, na.rm = TRUE), n_participants_with = n_distinct(pid[r3 %in% TRUE])))
cat("\nLONGEST RUN OF LOSSES / OF NEAR MISSES\n")
print(trials |> group_by(study) |> summarise(max_loss_streak_before = max(loss_streak), max_nm_since_win = max(nm_since_win)))
cat("\nMECHANICAL IDENTITIES (should all be TRUE)\n")
print(trials |> summarise(trial_identity = all(trial - 1 == cum_NM + cum_CL + cum_win),
                          first_trial_zero = all(cum_NM[trial == 1] == 0 & loss_streak[trial == 1] == 0),
                          nm_le_streak = all(nm_since_win <= loss_streak),
                          conf_next_missing_only_last = all(is.na(conf_next) == (trial == 20))))
cat("\nSTAKES: stake_pts == round(balance * stake_prop)?\n")
print(trials |> filter(betting) |> group_by(study) |>
        summarise(n = n(), na_stake = sum(is.na(stake_prop)), match = mean(abs(stake_pts - round(balance * stake_prop)) <= 1, na.rm = TRUE),
                  zero_stakes = mean(stake_prop == 0, na.rm = TRUE), min_bal = min(balance, na.rm = TRUE), max_bal = max(balance, na.rm = TRUE)))
cat("\nSTUDY 5 GROUP ASSIGNMENT\n")
print(s6_raw |> distinct(prolificPID, group, assignmentMethod) |> count(group, assignmentMethod))
cat("\nMISSING VALUES IN KEY VARIABLES (primary sample)\n")
print(P |> summarise(across(c(confidence, pleased, motivation, luck, pgsi, raceId), ~sum(is.na(.x)))))
cat("\nTRAJECTORY CODED ON CLOSE RACES (NW/NM)\n")
print(P |> filter(outcome %in% c("NW", "NM")) |> group_by(study) |> summarise(missing_traj = mean(is.na(trajectory))))
sink()
cat(readLines("revision/output/validation.txt"), sep = "\n")
