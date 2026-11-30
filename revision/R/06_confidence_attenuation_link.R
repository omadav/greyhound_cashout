# Exploratory: are lower confidence and the attenuated near-miss effect under betting related?
# Study 5, participant level: does mean confidence predict the NM - CL difference, and does
# adding it reduce the betting coefficient? (Not a causal mediation test: confidence is not manipulated.)
args <- commandArgs(TRUE); SAMPLE <- if (length(args)) args[1] else "primary"
source("revision/R/helpers.R")
s5 <- load_trials(SAMPLE) |> filter(study == "Study 5")
pp <- s5 |> group_by(pid, bet) |> summarise(conf = mean(confidence)) |> ungroup()
dd <- s5 |> filter(outcome %in% c("NM", "CL")) |> group_by(pid, outcome) |> summarise(across(c(motivation, pleased, luck), mean)) |>
  pivot_wider(names_from = outcome, values_from = c(motivation, pleased, luck)) |>
  transmute(pid, motivation = motivation_NM - motivation_CL, pleased = pleased_NM - pleased_CL, luck = luck_NM - luck_CL)
pp <- left_join(pp, dd, by = "pid") |> mutate(conf_c = conf - mean(conf))
R <- map_dfr(c("motivation", "pleased", "luck"), function(v) {
  m0 <- lm(as.formula(paste(v, "~ bet")), pp); m1 <- lm(as.formula(paste(v, "~ bet + conf_c")), pp)
  m2 <- lm(as.formula(paste(v, "~ bet * conf_c")), pp)
  ci1 <- confint(m1)
  tibble(dv = v, bet_alone = coef(m0)["bet"], bet_with_conf = coef(m1)["bet"],
         conf_coef = coef(m1)["conf_c"], conf_lo = ci1["conf_c", 1], conf_hi = ci1["conf_c", 2],
         conf_p = summary(m1)$coefficients["conf_c", 4],
         within_group_r_bet = cor(pp[[v]][pp$bet == 1], pp$conf[pp$bet == 1]),
         within_group_r_nobet = cor(pp[[v]][pp$bet == 0], pp$conf[pp$bet == 0]),
         interaction_p = summary(m2)$coefficients["bet:conf_c", 4])
})
saveRDS(R, sprintf("revision/output/results_link_%s.rds", SAMPLE)); print(as.data.frame(R |> mutate(across(where(is.numeric), ~signif(.x, 3)))))
