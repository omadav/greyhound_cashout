# Analysis 5 (exploratory): stakes and confidence in Studies 3, 4 and the Study 5 betting group;
# the third test of NM vs CL on the next stake (Study 5); proportion vs points after losses;
# and a check of the "expected value of any stake was zero" statement.
# Usage: Rscript revision/R/03_stakes.R [primary|lenient]
args <- commandArgs(TRUE); SAMPLE <- if (length(args)) args[1] else "primary"
source("revision/R/helpers.R")
d <- load_trials(SAMPLE)
R <- list(sample = SAMPLE); DIAG <- list()
b <- d |> filter(betting) |> mutate(stake_pct = 100 * stake_prop, study = droplevels(study)) |>
  group_by(pid) |> mutate(conf_pm = mean(confidence), conf_w = confidence - conf_pm,
                          prev_win = lag(win), prev_outcome = lag(outcome)) |> ungroup() |>
  group_by(study) |> mutate(conf_b = conf_pm - mean(conf_pm)) |> ungroup()

# ---- NM vs CL on the stake placed on the next race (participant means), each study ----
nx <- b |> filter(!is.na(prev_outcome)) |> group_by(study, pid, prev_outcome) |>
  summarise(pct = mean(stake_pct), pts = mean(stake_pts), bal = mean(balance)) |> ungroup()
w <- nx |> pivot_wider(id_cols = c(study, pid), names_from = prev_outcome, values_from = c(pct, pts, bal))
R$a5_nmcl <- w |> group_by(study) |> group_modify(~ bind_rows(
  paired_bf(.x$pct_NM, .x$pct_CL, "stake % after NM - after CL"),
  paired_bf(.x$pts_NM, .x$pts_CL, "stake points after NM - after CL"))) |> ungroup()
R$a5_nmcl_wilcox <- w |> group_by(study) |> summarise(p_wilcox_pct = wilcox.test(pct_NM, pct_CL, paired = TRUE, exact = FALSE)$p.value)
R$a5_means <- nx |> group_by(study, prev_outcome) |> summarise(across(c(pct, pts, bal), list(m = mean, sd = sd)), n = n()) |> ungroup()
# within-subject CIs for the figure (Cousineau-Morey)
R$a5_wsci <- map_dfr(levels(b$study), function(s) {
  x <- nx |> filter(study == s) |> rename(condition = prev_outcome) |> mutate(prolificPID = pid)
  wsci(x, condition, "pct") |> mutate(study = s)
})

# ---- after losses vs after wins: proportion AND points -----------------------------
lw <- b |> filter(!is.na(prev_win)) |> group_by(study, pid, prev_win) |>
  summarise(pct = mean(stake_pct), pts = mean(stake_pts), bal = mean(balance)) |>
  pivot_wider(names_from = prev_win, values_from = c(pct, pts, bal))
R$a5_lossvwin <- lw |> group_by(study) |> group_modify(~ bind_rows(
  paired_bf(.x$pct_FALSE, .x$pct_TRUE, "stake % after loss - after win"),
  paired_bf(.x$pts_FALSE, .x$pts_TRUE, "stake points after loss - after win"),
  paired_bf(.x$bal_FALSE, .x$bal_TRUE, "balance after loss - after win"))) |> ungroup()
# Holding the balance constant: is the proportion staked higher after a loss?
bb <- b |> filter(!is.na(prev_win)) |> mutate(prev_loss = as.integer(!prev_win), log_bal = log(balance))
m5_bal <- lmer(stake_pct ~ prev_loss + log_bal + trial_c + study + (1 + prev_loss | pid), data = bb)
m5_bal_nofloor <- lmer(stake_pct ~ prev_loss + log_bal + trial_c + study + (1 + prev_loss | pid), data = bb |> filter(balance > 20))
# points on the log scale: log(points + 1) ~ previous loss + log balance
m5_pts <- lmer(log1p(stake_pts) ~ prev_loss + log_bal + trial_c + study + (1 + prev_loss | pid), data = bb)
R$a5_bal_models <- bind_rows(
  coefs(m5_bal) |> mutate(model = "stake % ~ prev loss + log balance"),
  coefs(m5_bal_nofloor) |> mutate(model = "same, balance above the 20-point floor"),
  coefs(m5_pts) |> mutate(model = "log(1 + points) ~ prev loss + log balance")) |> filter(term %in% c("prev_loss", "log_bal"))
R$a5_floor <- b |> group_by(study) |> summarise(pct_trials_at_floor = 100 * mean(balance <= 20), n_pid_at_floor = n_distinct(pid[balance <= 20]),
                                              stake_at_floor = mean(stake_pct[balance <= 20]), stake_above = mean(stake_pct[balance > 20]))
DIAG$m5_bal <- diag_row(m5_bal, "A5 stake% ~ prev loss + log balance")

# ---- confidence and stakes: within and between participants ------------------------
m5c <- lmer(stake_pct ~ conf_w + conf_b + trial_c + study + (1 + conf_w | pid), data = b)
R$a5_conf <- coefs(m5c) |> filter(term %in% c("conf_w", "conf_b"))
R$a5_conf_by_study <- map_dfr(levels(b$study), function(s) {
  m <- lmer(stake_pct ~ conf_w + conf_b + trial_c + (1 + conf_w | pid), data = b |> filter(study == s), control = lmerControl(optimizer = "bobyqa"))
  DIAG[[s]] <<- diag_row(m, paste("A5 stake ~ confidence,", s))
  coefs(m) |> filter(term %in% c("conf_w", "conf_b")) |> mutate(study = s)
})
DIAG$m5c <- diag_row(m5c, "A5 stake ~ confidence pooled")
# does confidence account for the effect of the previous outcome on the stake?
bo <- b |> filter(!is.na(prev_outcome)) |> mutate(prev_outcome = factor(prev_outcome, levels = c("CL", "NM", "NW", "CW")))
m5o  <- lmer(stake_pct ~ prev_outcome + trial_c + study + (1 | pid), data = bo)
m5oc <- lmer(stake_pct ~ prev_outcome + conf_w + conf_b + trial_c + study + (1 | pid), data = bo)
R$a5_mediation <- bind_rows(
  bind_rows(fe_contrast(m5o, c(prev_outcomeNM = 1), "NM - CL"), fe_contrast(m5o, c(prev_outcomeNW = .5, prev_outcomeCW = .5), "wins - CL")) |> mutate(model = "without confidence"),
  bind_rows(fe_contrast(m5oc, c(prev_outcomeNM = 1), "NM - CL"), fe_contrast(m5oc, c(prev_outcomeNW = .5, prev_outcomeCW = .5), "wins - CL")) |> mutate(model = "with confidence (within + between)"))
# robustness for the bounded proportion: ordered beta mixed model (glmmTMB), Studies 4-5 sliders
if (requireNamespace("glmmTMB", quietly = TRUE)) {
  sl <- b |> filter(study != "Study 3")
  mob <- glmmTMB::glmmTMB(stake_prop ~ conf_w + conf_b + trial_c + study + (1 + conf_w | pid), family = glmmTMB::ordbeta(), data = sl)
  s <- summary(mob)$coefficients$cond
  R$a5_conf_ordbeta <- tibble(term = rownames(s), est = s[, 1], se = s[, 2], z = s[, 3], p = s[, 4]) |> filter(term %in% c("conf_w", "conf_b"))
}

# ---- expected value of a stake under the design ------------------------------------
# outcome sequence properties, from the realized sequences of all included participants (Studies 2-5)
seqs <- d |> filter(study != "Study 1") |> group_by(pid) |> mutate(prev_win = lag(win), next_win = lead(win)) |> ungroup()
R$ev_by_trial <- seqs |> group_by(trial) |> summarise(p_win = mean(win)) |> mutate(ev_unit_stake = 2 * p_win - 1)
R$ev_by_prev <- seqs |> filter(!is.na(prev_win)) |> group_by(prev_win) |> summarise(p_win = mean(win), n = n())
R$ev_by_streak <- seqs |> filter(trial > 1) |> group_by(loss_streak) |> summarise(p_win = mean(win), n = n())
# realized money: final balances and bonus (formula: 0.50 + 1.50 * min(balance/100, 1))
fin <- d |> filter(betting) |> group_by(study, pid) |> arrange(trial) |>
  summarise(final = last(balanceAfter)) |> mutate(bonus = 0.5 + 1.5 * pmin(final / 100, 1))
R$ev_final <- fin |> group_by(study) |> summarise(n = n(), mdn_final = median(final), pct_below_100 = 100 * mean(final < 100),
                                                  mean_bonus = mean(bonus), pct_max_bonus = 100 * mean(bonus >= 2))
# proportional staking: final balance after 10 wins and 10 losses for a constant proportion p (ignoring the floor)
R$ev_constant_prop <- tibble(p = c(.05, .1, .25, .5)) |> mutate(final_no_floor = 100 * ((1 + p) * (1 - p))^10)

R$diagnostics <- bind_rows(DIAG)
saveRDS(R, sprintf("revision/output/results_stakes_%s.rds", SAMPLE))
cat("saved results_stakes_", SAMPLE, "\n", sep = "")
