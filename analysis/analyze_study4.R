#!/usr/bin/env Rscript
# =============================================================================
# Greyhound Study 4 — BET SIZE as a CONTINUOUS behavioural measure
#
# Same task as Study 3 (same races, same trajectory labels, same rotation
# scheduler, same balance/floor/payment mechanics), but the bet question is
# now a 0-100% slider of the current balance instead of 5 CGT-style buttons.
# Reason: Study 3's pilot (N=29) had 73% of bets on just the two lowest
# buttons, leaving almost no variance to work with. This pipeline is
# deliberately separate from analyze_study3.R and earlier scripts - the
# studies must never be pooled: different samples, different bet mechanic.
#
# UNREGISTERED PILOT. No prereg exists yet for Study 4 - this script is for
# eyeballing the pilot (stake usage, floor rate, whether there's any hint of
# the near-miss effect on bet size) before writing the confirmatory prereg.
# Nothing here should be reported as a test result.
#
# Run from the project root:
#   Rscript analysis/analyze_study4.R
# Outputs go to study4_analysis/.
# =============================================================================

suppressPackageStartupMessages({
  library(tidyverse)
})

data_dir <- "study4-pavlovia/data"
out_dir  <- "study4_analysis"
dir.create(out_dir, showWarnings = FALSE)

# ---- load ---------------------------------------------------------------
files <- list.files(data_dir, pattern = "\\.csv$", full.names = TRUE)
files <- files[!grepl("OMARTEST|anon", files)]

raw <- files |>
  map(\(f) read_csv(f, show_col_types = FALSE, guess_max = 100,
                    col_types = cols(outcomeCheckResponse = col_character(),
                                     attentionResponse = col_character(),
                                     consentGivenAt = col_character()))) |>
  list_rbind() |>
  filter(!is.na(condition))

stopifnot(all(raw$studyId == "study4"))  # never mix with Study 1, 2, or 3

cond_levels <- c("CW", "NW", "NM", "CL")
traj_levels <- c("catch-up", "fall-back", "stable")
stake_decile_bin <- \(x) pmax(
  0, pmin(90, ceiling(100 * x / 10) * 10 - 10)
)

# ---- exclusions (same rule as Study 3; no prereg yet for Study 4) --------
by_pid <- raw |>
  group_by(prolificPID) |>
  summarise(
    n_trials   = n(),
    att_n      = sum(attentionCheck == TRUE, na.rm = TRUE),
    att_pass   = sum(attentionCheck == TRUE & attentionPass == TRUE, na.rm = TRUE),
    out_n      = sum(outcomeCheck == TRUE, na.rm = TRUE),
    out_pass   = sum(outcomeCheck == TRUE & outcomeCheckPass == TRUE, na.rm = TRUE),
    straight   = any(c(n_distinct(motivation) == 1, n_distinct(pleased) == 1,
                       n_distinct(luck) == 1,       n_distinct(confidence) == 1)),
    med_rt     = median(postraceRT_ms, na.rm = TRUE),
    consented  = all(!is.na(consentGivenAt) & consentGivenAt != ""),
    .groups = "drop"
  ) |>
  mutate(
    incomplete  = n_trials != 20,
    failed_att  = att_pass < att_n,
    failed_out  = out_pass < out_n,
    too_fast    = med_rt < 2000,
    exclude     = incomplete | failed_att | failed_out | straight | too_fast | !consented
  )

message(sprintf(
  "sessions: %d | incomplete: %d | slider check: %d | outcome check: %d | straight: %d | too fast: %d | no consent: %d",
  nrow(by_pid), sum(by_pid$incomplete), sum(by_pid$failed_att), sum(by_pid$failed_out),
  sum(by_pid$straight), sum(by_pid$too_fast), sum(!by_pid$consented)))

keep <- by_pid |> filter(!exclude) |> pull(prolificPID)
df <- raw |> filter(prolificPID %in% keep) |>
  mutate(condition  = factor(condition, levels = cond_levels),
         trajectory = factor(na_if(trajectory, ""), levels = traj_levels),
         raceId     = as.integer(raceId),
         betStakePct = as.numeric(betStakePct))
N <- length(keep)
message(sprintf("analysis N = %d (of %d collected)", N, nrow(by_pid)))

# ---- the long-format CSV, for reproducing everything by hand -------------
# One row per trial per participant, same shape as study3_combined_nXX.csv.
write_csv(df, file.path(out_dir, sprintf("study4_combined_n%d.csv", N)))
write_csv(by_pid, file.path(out_dir, "study4_exclusions.csv"))

# ---- betting behaviour: descriptive only ---------------------------------
# betStakePct is now continuous (0-1), not 5 fixed values, so summarise it
# with distribution stats + a decile histogram instead of a value count.
stake_stats <- df |> summarise(
  mean = round(100 * mean(betStakePct), 1), sd = round(100 * sd(betStakePct), 1),
  median = round(100 * median(betStakePct), 1),
  p10 = round(100 * quantile(betStakePct, .10), 1),
  p90 = round(100 * quantile(betStakePct, .90), 1)
)
stake_histogram <- df |>
  mutate(decile = stake_decile_bin(betStakePct)) |>
  count(decile) |>
  mutate(bucket = sprintf("%d-%d%%", decile, decile + 10),
         pct_of_trials = round(100 * n / sum(n), 1)) |>
  arrange(decile) |>
  select(bucket, n, pct_of_trials)

floor_summary <- df |> group_by(prolificPID) |>
  summarise(hit_floor = any(hitFloor == TRUE), .groups = "drop") |>
  count(hit_floor)

balance_summary <- df |> group_by(prolificPID) |>
  summarise(final_balance = last(balanceAfter), .groups = "drop") |>
  summarise(min = min(final_balance), max = max(final_balance),
            mean = round(mean(final_balance), 1), median = median(final_balance))

# ---- self-report NM vs CL (the classic effect, same DVs as Study 1/2/3) ----
pm <- df |> group_by(prolificPID, condition) |>
  summarise(across(c(confidence, pleased, motivation, luck), mean), .groups = "drop")
nm_cl <- pm |> select(prolificPID, condition, confidence, pleased, motivation, luck) |>
  pivot_longer(c(confidence, pleased, motivation, luck), names_to = "dv", values_to = "val") |>
  filter(condition %in% c("NM", "CL")) |>
  pivot_wider(names_from = condition, values_from = val) |>
  mutate(diff = NM - CL)
nm_cl_summary <- nm_cl |> group_by(dv) |>
  summarise(NM = round(mean(NM), 1), CL = round(mean(CL), 1), diff = round(mean(diff), 1), .groups = "drop")

# ---- self-report, NM trials only, split by trajectory (same as Study 2/3) --
traj_self_report <- df |> filter(condition == "NM", !is.na(trajectory)) |>
  group_by(trajectory) |>
  summarise(across(c(confidence, pleased, motivation, luck), \(x) round(mean(x), 1)),
            n_trials = n(), .groups = "drop")

# ---- behavioural: bet size on trial t+1, by what happened on trial t -----
# Lag-1 by construction, one row per trial after the first within each participant.
lag1 <- df |> arrange(prolificPID, trialNumber) |>
  group_by(prolificPID) |>
  mutate(prev_condition = lag(condition), prev_trajectory = lag(trajectory)) |>
  ungroup() |>
  filter(!is.na(prev_condition))

# bet size on trial t+1, split by the TRAJECTORY of the near miss on trial t
traj_bet <- lag1 |> filter(prev_condition == "NM", !is.na(prev_trajectory)) |>
  group_by(prev_trajectory) |>
  summarise(mean_next_stake_pct = round(100 * mean(betStakePct), 1), n = n(), .groups = "drop")
write_csv(lag1 |> select(prolificPID, trialNumber, prev_condition, prev_trajectory,
                         betStakePct, balanceBefore),
          file.path(out_dir, sprintf("study4_lag1_n%d.csv", N)))

lag1_summary <- lag1 |> group_by(prev_condition) |>
  summarise(mean_next_stake_pct = round(100 * mean(betStakePct), 1), n = n(), .groups = "drop")

nm_cl_bet <- lag1 |> filter(prev_condition %in% c("NM", "CL")) |>
  group_by(prolificPID, prev_condition) |>
  summarise(stake = mean(betStakePct), .groups = "drop") |>
  pivot_wider(names_from = prev_condition, values_from = stake) |>
  filter(!is.na(NM), !is.na(CL)) |>
  mutate(diff = NM - CL)

# Distribution of the next-race bet, split by what happened on the previous
# race. Use explicit decile bins so that exact 0% and 100% bets stay in the
# first and last bins, respectively.
condition_labels <- c(
  CW = "clear win", NW = "narrow win", NM = "near miss", CL = "clear loss"
)
condition_colours <- c(
  CW = "#009E73", NW = "#56B4E9", NM = "#E69F00", CL = "#D55E00"
)

bet_distribution <- lag1 |>
  mutate(
    prev_condition = factor(prev_condition, levels = cond_levels),
    stake_decile = stake_decile_bin(betStakePct)
  ) |>
  count(prev_condition, stake_decile, name = "n_trials")

# Mean PGSI among the unique participants represented in each bar. A person
# counts once per bar even if they contributed several trials to that bar.
bet_bar_pgsi <- lag1 |>
  mutate(
    prev_condition = factor(prev_condition, levels = cond_levels),
    stake_decile = stake_decile_bin(betStakePct)
  ) |>
  distinct(prev_condition, stake_decile, prolificPID, pgsi_total) |>
  group_by(prev_condition, stake_decile) |>
  summarise(
    n_participants = n(),
    mean_pgsi = mean(pgsi_total),
    .groups = "drop"
  )

bet_distribution <- bet_distribution |>
  left_join(bet_bar_pgsi, by = c("prev_condition", "stake_decile"))

write_csv(
  bet_distribution |>
    mutate(
      condition = recode(as.character(prev_condition), !!!condition_labels),
      stake_bucket = sprintf("%d-%d%%", stake_decile, stake_decile + 10),
      mean_pgsi = round(mean_pgsi, 2)
    ) |>
    select(condition, stake_bucket, n_trials, n_participants, mean_pgsi),
  file.path(out_dir, sprintf("study4_bet_distribution_pgsi_n%d.csv", N))
)

bet_means <- lag1 |>
  mutate(prev_condition = factor(prev_condition, levels = cond_levels)) |>
  group_by(prev_condition) |>
  summarise(
    mean_stake_pct = 100 * mean(betStakePct),
    label = sprintf("mean %.0f%%", mean_stake_pct),
    .groups = "drop"
  )

study4_bet_distribution <- ggplot(
  bet_distribution,
  aes(x = stake_decile + 5, y = n_trials, fill = prev_condition)
) +
  geom_col(width = 9.8, colour = "white", linewidth = 0.3) +
  geom_vline(
    data = bet_means, aes(xintercept = mean_stake_pct),
    linetype = "dashed", colour = "#3B3B3B", linewidth = 0.7,
    inherit.aes = FALSE
  ) +
  geom_text(
    aes(label = sprintf("%.1f", mean_pgsi)),
    vjust = -0.35, colour = "#3B3B3B", size = 2.8
  ) +
  geom_text(
    data = bet_means,
    aes(x = mean_stake_pct + 1, y = Inf, label = label),
    hjust = 0, vjust = 1.1, colour = "#3B3B3B", size = 3.5,
    inherit.aes = FALSE
  ) +
  facet_wrap(
    vars(prev_condition), ncol = 2,
    labeller = as_labeller(condition_labels)
  ) +
  scale_fill_manual(values = condition_colours, guide = "none") +
  scale_x_continuous(
    breaks = seq(0, 100, 25), limits = c(0, 100),
    expand = expansion(mult = c(0, 0))
  ) +
  scale_y_continuous(expand = expansion(mult = c(0, 0.08))) +
  labs(
    title = sprintf(
      "Study 4 (n=%d): next-race bet size, by what happened on the previous race",
      N
    ),
    subtitle = "Numbers above bars are mean PGSI (each participant counted once per bar)",
    x = "% of balance staked", y = "trials"
  ) +
  theme_minimal(base_size = 11) +
  theme(
    plot.title = element_text(face = "bold"),
    plot.subtitle = element_text(colour = "#4D4D4D")
  )

ggsave(
  file.path(out_dir, "study4_bet_distribution.png"),
  study4_bet_distribution,
  width = 8, height = 6, dpi = 150
)

# ---- write it all out -----------------------------------------------------
sink(file.path(out_dir, "study4_stats.txt"))
cat("Greyhound Study 4 (bet size, slider) - UNREGISTERED PILOT, N =", N, "of", nrow(by_pid), "collected\n")
cat("Exclusions: incomplete", sum(by_pid$incomplete),
    "| slider check", sum(by_pid$failed_att),
    "| outcome check", sum(by_pid$failed_out),
    "| straight-lined", sum(by_pid$straight),
    "| too fast", sum(by_pid$too_fast),
    "| no consent", sum(!by_pid$consented), "\n\n")

cat("=== Betting behaviour (descriptive) ===\n")
cat("\nstake distribution, all trials (% of current balance):\n"); print(as.data.frame(stake_stats))
cat("\nstake histogram, all trials:\n"); print(as.data.frame(stake_histogram))
cat("\nfinal balance (started at 100):\n"); print(as.data.frame(balance_summary))
cat("\nsessions hitting the floor (>=1 trial):\n"); print(as.data.frame(floor_summary))

cat("\n\n=== Self-report NM vs CL (classic near-miss effect, same DVs as Study 1/2/3) ===\n")
print(as.data.frame(nm_cl_summary))

cat("\n\n=== Self-report, NM trials only, split by trajectory (descriptive) ===\n")
print(as.data.frame(traj_self_report))

cat("\n\n=== Behavioural: mean bet stake on trial t+1, by condition on trial t ===\n")
print(as.data.frame(lag1_summary))
cat("\nNM vs CL specifically, paired by participant (descriptive - no test, N too small):\n")
print(nm_cl_bet |> summarise(NM = round(mean(NM), 3), CL = round(mean(CL), 3), diff = round(mean(diff), 3)) |> as.data.frame())

cat("\n\n=== Behavioural: bet stake on trial t+1, split by trajectory of the NM on trial t ===\n")
print(as.data.frame(traj_bet))

cat("\n\nNOTE: no significance tests are run in this script. This is an unregistered\n")
cat("pilot - the point is to look at stake usage and effect DIRECTION before writing\n")
cat("the confirmatory pre-registration, not to report p-values from a small, growing N.\n")
sink()

message(sprintf("saved study4_combined_n%d.csv, study4_lag1_n%d.csv, study4_exclusions.csv, study4_bet_distribution.png, study4_bet_distribution_pgsi_n%d.csv, study4_stats.txt to %s/", N, N, N, out_dir))
