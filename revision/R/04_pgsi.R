# Analysis 6 (exploratory, secondary): PGSI as a moderator in Study 5. PGSI is a measure of
# problem-gambling severity, not of gambling experience; a score of 0 does not imply a non-gambler.
args <- commandArgs(TRUE); SAMPLE <- if (length(args)) args[1] else "primary"
source("revision/R/helpers.R")
d <- load_trials(SAMPLE); R <- list(sample = SAMPLE)
s5 <- d |> filter(study == "Study 5")
pp <- s5 |> group_by(pid, bet, betting_f) |> summarise(conf = mean(confidence), pgsi = first(pgsi)) |> ungroup() |>
  mutate(lpgsi = log1p(pgsi), pgsi_c = pgsi - mean(pgsi), lpgsi_c = lpgsi - mean(lpgsi))
R$pgsi_dist <- pp |> group_by(betting_f) |> summarise(n = n(), mean = mean(pgsi), sd = sd(pgsi), mdn = median(pgsi),
  pct0 = 100 * mean(pgsi == 0), pct3plus = 100 * mean(pgsi >= 3), pct8plus = 100 * mean(pgsi >= 8), n8plus = sum(pgsi >= 8), max = max(pgsi))
R$pgsi_group_diff <- welch_bf(pp$pgsi[pp$bet == 1], pp$pgsi[pp$bet == 0], "PGSI betting - no betting")
fit_int <- function(dat, y, x, label) {
  f <- as.formula(paste(y, "~ bet *", x)); m <- lm(f, data = dat); s <- summary(m)$coefficients
  df <- as.data.frame(dat)
  bf <- extractBF(lmBF(f, data = df) / lmBF(as.formula(paste(y, "~ bet +", x)), data = df))$bf
  tibble(analysis = label, term = rownames(s), est = s[, 1], se = s[, 2], t = s[, 3], p = s[, 4],
         lo = confint(m)[, 1], hi = confint(m)[, 2], BF10_interaction = bf)
}
R$conf_x_pgsi <- bind_rows(fit_int(pp, "conf", "pgsi_c", "mean confidence ~ betting x PGSI"),
                           fit_int(pp, "conf", "lpgsi_c", "mean confidence ~ betting x log(1+PGSI)"))
# secondary: NM - CL differences (participant level) moderated by PGSI
tr <- s5 |> filter(trial < 20, outcome %in% c("NM", "CL")) |> group_by(pid, outcome) |> summarise(c = mean(conf_next)) |>
  pivot_wider(names_from = outcome, values_from = c) |> mutate(conf_nmcl = NM - CL) |> select(pid, conf_nmcl)
rt <- s5 |> filter(outcome %in% c("NM", "CL")) |> group_by(pid, outcome) |> summarise(across(c(motivation, pleased, luck), mean)) |>
  pivot_wider(names_from = outcome, values_from = c(motivation, pleased, luck)) |>
  transmute(pid, mot_nmcl = motivation_NM - motivation_CL, ple_nmcl = pleased_NM - pleased_CL, luck_nmcl = luck_NM - luck_CL)
pp2 <- pp |> left_join(tr, by = "pid") |> left_join(rt, by = "pid")
R$secondary <- bind_rows(
  fit_int(pp2, "conf_nmcl", "lpgsi_c", "confidence after NM - after CL ~ betting x log(1+PGSI)"),
  fit_int(pp2, "mot_nmcl", "lpgsi_c", "motivation NM - CL ~ betting x log(1+PGSI)"),
  fit_int(pp2, "ple_nmcl", "lpgsi_c", "pleasure NM - CL ~ betting x log(1+PGSI)"),
  fit_int(pp2, "luck_nmcl", "lpgsi_c", "luck NM - CL ~ betting x log(1+PGSI)"))
cu5 <- s5 |> filter(trial > 1) |> mutate(lpgsi_c = log1p(pgsi) - mean(log1p(pp$pgsi)))
m <- lmer(confidence ~ (cum_NM + cum_win + trial_c) * bet + cum_NM * lpgsi_c + (1 | pid), data = cu5)
R$cum_x_pgsi <- coefs(m) |> filter(grepl("lpgsi", term))
saveRDS(R, sprintf("revision/output/results_pgsi_%s.rds", SAMPLE)); cat("saved results_pgsi\n")
