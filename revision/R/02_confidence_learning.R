# Analyses 1-4 (exploratory): confidence across trials, after each outcome, as a function of
# cumulative near-miss exposure, and attenuation of the near-miss effect with prior exposure.
# Primary evidence: Study 5 (betting availability randomized). Pooled models are complementary.
# Usage: Rscript revision/R/02_confidence_learning.R [primary|lenient]
args <- commandArgs(TRUE); SAMPLE <- if (length(args)) args[1] else "primary"
source("revision/R/helpers.R")
d <- load_trials(SAMPLE)
R <- list(sample = SAMPLE); DIAG <- list()
s5 <- d |> filter(study == "Study 5")

# ============ Analysis 1: confidence across trials, Study 5 ====================
R$a1_means <- s5 |> group_by(betting_f, trial) |> summarise(mci(confidence)) |> ungroup()
t1 <- s5 |> filter(trial == 1)
R$a1_first <- welch_bf(t1$confidence[t1$bet == 1], t1$confidence[t1$bet == 0], "trial 1: betting - no betting")
R$a1_first_onesided <- welch_bf(t1$confidence[t1$bet == 1], t1$confidence[t1$bet == 0], "trial 1: betting < no betting", "less")
# later trials only (2-20) for comparison
pm_late <- s5 |> filter(trial > 1) |> group_by(pid, bet) |> summarise(c = mean(confidence))
R$a1_late <- welch_bf(pm_late$c[pm_late$bet == 1], pm_late$c[pm_late$bet == 0], "trials 2-20: betting - no betting")

m1_lin  <- lmer(confidence ~ trial_c * bet + (1 + trial_c | pid) + (1 | race), data = s5, REML = FALSE)
m1_quad <- lmer(confidence ~ (trial_c + I(trial_c^2)) * bet + (1 + trial_c | pid) + (1 | race), data = s5, REML = FALSE)
m1_spl  <- lmer(confidence ~ splines::ns(trial, 3) * bet + (1 + trial_c | pid) + (1 | race), data = s5, REML = FALSE)
R$a1_compare <- anova(m1_lin, m1_quad, m1_spl) |> as.data.frame() |> rownames_to_column("model") |> as_tibble()
m1 <- update(m1_lin, REML = TRUE)
R$a1_coefs <- coefs(m1)
R$a1_contr <- bind_rows(
  fe_contrast(m1, c(bet = 1, `trial_c:bet` = -9.5), "group difference at trial 1 (model)"),
  fe_contrast(m1, c(bet = 1, `trial_c:bet` = 9.5), "group difference at trial 20 (model)"),
  fe_contrast(m1, c(trial_c = 1), "slope per trial, no betting"),
  fe_contrast(m1, c(trial_c = 1, `trial_c:bet` = 1), "slope per trial, betting"),
  fe_contrast(m1, c(`trial_c:bet` = 1), "slope difference (betting - no betting)"))
DIAG$m1 <- diag_row(m1, "A1 confidence ~ trial*betting (S5)")

# ============ Analysis 2: confidence before race t+1 by outcome of race t =========
tr <- d |> filter(trial < 20)            # transitions t -> t+1; outcome = outcome of race t
tr5 <- tr |> filter(study == "Study 5")
m2 <- lmer(conf_next ~ outcome * bet + trial_c + (1 | pid) + (1 | race), data = tr5)
m2_ctrl <- lmer(conf_next ~ outcome * bet + confidence + trial_c + (1 | pid) + (1 | race), data = tr5)
m2_chg  <- lmer(conf_change ~ outcome * bet + trial_c + (1 | pid) + (1 | race), data = tr5)
m2_slope <- lmer(conf_next ~ outcome * bet + trial_c + (1 + win | pid) + (1 | race), data = tr5)
a2_contr <- function(m, tag) bind_rows(
  fe_contrast(m, c(outcomeNM = 1), "NM - CL, no betting"),
  fe_contrast(m, c(outcomeNM = 1, `outcomeNM:bet` = 1), "NM - CL, betting"),
  fe_contrast(m, c(`outcomeNM:bet` = 1), "(NM - CL) x betting"),
  fe_contrast(m, c(outcomeNM = 1, outcomeNW = -1), "NM - NW, no betting"),
  fe_contrast(m, c(outcomeNM = 1, outcomeNW = -1, `outcomeNM:bet` = 1, `outcomeNW:bet` = -1), "NM - NW, betting"),
  fe_contrast(m, c(outcomeNM = 1, outcomeCW = -1), "NM - CW, no betting"),
  fe_contrast(m, c(outcomeNM = 1, outcomeCW = -1, `outcomeNM:bet` = 1, `outcomeCW:bet` = -1), "NM - CW, betting"),
  fe_contrast(m, c(outcomeNW = .5, outcomeCW = .5), "wins - CL, no betting"),
  fe_contrast(m, c(outcomeNW = .5, outcomeCW = .5, `outcomeNW:bet` = .5, `outcomeCW:bet` = .5), "wins - CL, betting")) |>
  mutate(model = tag, .before = 1)
R$a2_contr <- bind_rows(a2_contr(m2, "conf_next"), a2_contr(m2_ctrl, "conf_next | conf before race t"),
                        a2_contr(m2_chg, "conf_change"), a2_contr(m2_slope, "conf_next, random win slope"))
R$a2_omnibus <- anova(m2) |> as.data.frame() |> rownames_to_column("term") |> as_tibble()
DIAG$m2 <- diag_row(m2, "A2 conf_next ~ outcome*betting (S5)")
DIAG$m2_slope <- diag_row(m2_slope, "A2 with random win slope (S5)")
# descriptive means of conf_next by previous outcome (participant means), Study 5 by group and every study
R$a2_means <- tr |> group_by(study, betting_f, pid, outcome) |> summarise(c = mean(conf_next)) |>
  group_by(study, betting_f, outcome) |> summarise(mci(c)) |> ungroup()
# participant-level NM vs CL with Bayes factors, per study (Study 5 split by group)
pm2 <- tr |> filter(outcome %in% c("NM", "CL")) |> group_by(study, betting_f, pid, outcome) |>
  summarise(c = mean(conf_next)) |> pivot_wider(names_from = outcome, values_from = c)
R$a2_paired <- pm2 |> group_by(study, betting_f) |> group_modify(~ paired_bf(.x$NM, .x$CL, "conf after NM - after CL")) |> ungroup()
w5 <- pm2 |> filter(study == "Study 5") |> mutate(dd = NM - CL)
R$a2_interaction_pm <- welch_bf(w5$dd[w5$betting_f == "betting"], w5$dd[w5$betting_f == "no betting"], "(NM - CL) betting - no betting")
pm_all <- pm2 |> ungroup()
R$a2_paired_pooled <- paired_bf(pm_all$NM, pm_all$CL, "all studies pooled")
# pooled trial-level model, all studies, study fixed effects
m2p <- lmer(conf_next ~ outcome * bet + study + trial_c + (1 | pid) + (1 | race), data = tr)
R$a2_pooled <- a2_contr(m2p, "pooled S1-S5")
DIAG$m2p <- diag_row(m2p, "A2 pooled")

# ============ Analysis 3: cumulative near misses and confidence ==================
# Trials 2-20. At fixed trial and cumulative wins, one more NM = one fewer CL.
cu <- d |> filter(trial > 1)
cu5 <- cu |> filter(study == "Study 5")
# identifying variation: SD of cum_NM within trial x cum_win cells
R$a3_variation <- cu |> filter(study != "Study 1") |> group_by(trial) |>
  summarise(mean_cumNM = mean(cum_NM), sd_cumNM = sd(cum_NM),
            resid_sd = sd(cum_NM - ave(cum_NM, interaction(trial, cum_win))),
            range = paste(min(cum_NM), max(cum_NM), sep = "-"))
R$a3_cumNM_dist <- cu5 |> count(betting_f, trial, cum_NM)
m3 <- lmer(confidence ~ (cum_NM + cum_win + trial_c) * bet + (1 | pid) + (1 | race), data = cu5)
m3_rec <- lmer(confidence ~ (cum_NM + cum_win + trial_c) * bet + prev_outcome + (1 | pid) + (1 | race),
               data = cu5 |> mutate(prev_outcome = factor(prev_outcome, levels = c("CL", "NM", "NW", "CW"))))
m3_fac <- lmer(confidence ~ (cum_NM + cum_win) * bet + factor(trial) * bet + (1 | pid) + (1 | race), data = cu5)
m3_slope <- lmer(confidence ~ (cum_NM + cum_win + trial_c) * bet + (1 + trial_c | pid) + (1 | race), data = cu5)
a3_contr <- function(m, tag) bind_rows(
  fe_contrast(m, c(cum_NM = 1), "cum NM (replacing a CL), no betting"),
  fe_contrast(m, c(cum_NM = 1, `cum_NM:bet` = 1), "cum NM (replacing a CL), betting"),
  fe_contrast(m, c(`cum_NM:bet` = 1), "cum NM x betting"),
  fe_contrast(m, c(cum_win = 1), "cum wins (replacing a CL), no betting"),
  fe_contrast(m, c(cum_win = 1, `cum_win:bet` = 1), "cum wins (replacing a CL), betting"),
  fe_contrast(m, c(`cum_win:bet` = 1), "cum wins x betting")) |> mutate(model = tag, .before = 1)
R$a3_contr <- bind_rows(a3_contr(m3, "linear trial"), a3_contr(m3_rec, "+ previous outcome"),
                        a3_contr(m3_fac, "trial as factor"), a3_contr(m3_slope, "+ random trial slope"))
DIAG$m3 <- diag_row(m3, "A3 cumulative (S5)"); DIAG$m3_slope <- diag_row(m3_slope, "A3 + random trial slope (S5)")
# pooled (Studies 2-5 share the 4/6/6/4 design; Study 1 added with study fixed effect)
m3p <- lmer(confidence ~ (cum_NM + cum_win + trial_c) * bet + study + (1 | pid) + (1 | race), data = cu)
R$a3_pooled <- a3_contr(m3p, "pooled S1-S5")
DIAG$m3p <- diag_row(m3p, "A3 pooled")

# ============ Analysis 4.1: nonlinear acquisition ================================
m41 <- lmer(confidence ~ (cum_NM + I(cum_NM^2) + cum_win + trial_c) * bet + (1 | pid) + (1 | race), data = cu5)
R$a41_coefs <- coefs(m41)
R$a41_curve <- map_dfr(0:6, function(k) bind_rows(
  fe_contrast(m41, c(cum_NM = k, `I(cum_NM^2)` = k^2), "no betting") |> mutate(k = k),
  fe_contrast(m41, c(cum_NM = k, `I(cum_NM^2)` = k^2, `cum_NM:bet` = k, `I(cum_NM^2):bet` = k^2), "betting") |> mutate(k = k)))
R$a41_quad_terms <- bind_rows(
  fe_contrast(m41, c(`I(cum_NM^2)` = 1), "quadratic, no betting"),
  fe_contrast(m41, c(`I(cum_NM^2)` = 1, `I(cum_NM^2):bet` = 1), "quadratic, betting"))
# turning points by parametric bootstrap of the fixed effects
set.seed(1); B <- MASS::mvrnorm(5000, fixef(m41), as.matrix(vcov(m41)))
tp <- function(b1, b2) -b1 / (2 * b2)
R$a41_turning <- tibble(
  group = c("no betting", "betting"),
  est = c(tp(fixef(m41)["cum_NM"], fixef(m41)["I(cum_NM^2)"]),
          tp(fixef(m41)["cum_NM"] + fixef(m41)["cum_NM:bet"], fixef(m41)["I(cum_NM^2)"] + fixef(m41)["I(cum_NM^2):bet"])),
  lo = c(quantile(tp(B[, "cum_NM"], B[, "I(cum_NM^2)"]), .025), quantile(tp(B[, "cum_NM"] + B[, "cum_NM:bet"], B[, "I(cum_NM^2)"] + B[, "I(cum_NM^2):bet"]), .025)),
  hi = c(quantile(tp(B[, "cum_NM"], B[, "I(cum_NM^2)"]), .975), quantile(tp(B[, "cum_NM"] + B[, "cum_NM:bet"], B[, "I(cum_NM^2)"] + B[, "I(cum_NM^2):bet"]), .975)))
R$a41_lrt <- anova(update(m3, REML = FALSE), update(m41, REML = FALSE)) |> as.data.frame() |> rownames_to_column("model") |> as_tibble()
DIAG$m41 <- diag_row(m41, "A4.1 quadratic (S5)")

# ============ Analysis 4.2 / 4.3: does the NM effect shrink with prior NMs? =========
# 4.2: confidence before race t+1 after a NM vs CL on race t, by NMs experienced BEFORE race t.
# 4.3: motivation (and pleasure, luck) after race t, NM vs CL on race t, by NMs BEFORE race t.
nmcl_tr <- tr |> filter(outcome %in% c("NM", "CL")) |> mutate(isNM = as.integer(outcome == "NM"))
nmcl_now <- d |> filter(outcome %in% c("NM", "CL")) |> mutate(isNM = as.integer(outcome == "NM"))
R$a4_cells <- nmcl_now |> filter(study == "Study 5") |> count(betting_f, outcome, cum_NM) |>
  pivot_wider(names_from = outcome, values_from = n, values_fill = 0)
atten <- function(dat, dv, tag, study_fe = FALSE, slope = TRUE) {
  re <- if (slope) "(1 + isNM | pid) + (1 | race)" else "(1 | pid) + (1 | race)"
  f <- as.formula(paste(dv, "~ isNM * cum_NM * bet + cum_win + trial_c", if (study_fe) "+ study" else "", "+", re))
  m <- lmer(f, data = dat)
  if (isSingular(m) && slope) { m <- lmer(as.formula(paste(dv, "~ isNM * cum_NM * bet + cum_win + trial_c", if (study_fe) "+ study" else "", "+ (1 | pid) + (1 | race)")), data = dat) }
  DIAG[[paste(tag, dv)]] <<- diag_row(m, paste("A4", tag, dv))
  contr <- bind_rows(
    fe_contrast(m, c(isNM = 1), "NM - CL at 0 prior NMs, no betting"),
    fe_contrast(m, c(isNM = 1, `isNM:bet` = 1), "NM - CL at 0 prior NMs, betting"),
    fe_contrast(m, c(`isNM:cum_NM` = 1), "change in NM effect per prior NM, no betting"),
    fe_contrast(m, c(`isNM:cum_NM` = 1, `isNM:cum_NM:bet` = 1), "change in NM effect per prior NM, betting"),
    fe_contrast(m, c(`isNM:cum_NM:bet` = 1), "three-way: change per prior NM x betting"),
    fe_contrast(m, c(cum_NM = 1), "prior NMs on CL trials, no betting")) |> mutate(dv = dv, model = tag, .before = 1)
  curve <- map_dfr(0:5, function(k) bind_rows(
    fe_contrast(m, c(isNM = 1, `isNM:cum_NM` = k), "no betting") |> mutate(k = k),
    fe_contrast(m, c(isNM = 1, `isNM:cum_NM` = k, `isNM:bet` = 1, `isNM:cum_NM:bet` = k), "betting") |> mutate(k = k))) |>
    mutate(dv = dv, model = tag)
  # control: lets the NM effect change with trial number, so that a change with prior NMs is
  # not simply a change over the session (prior NMs and trial are strongly correlated)
  f2 <- update(formula(m), . ~ . + isNM:trial_c + isNM:trial_c:bet + trial_c:bet)
  m2 <- lmer(f2, data = dat)
  DIAG[[paste(tag, dv, "ctrl")]] <<- diag_row(m2, paste("A4", tag, dv, "+ NM x trial"))
  contr2 <- bind_rows(
    fe_contrast(m2, c(`isNM:cum_NM` = 1), "change in NM effect per prior NM, no betting"),
    fe_contrast(m2, c(`isNM:cum_NM` = 1, `isNM:cum_NM:bet` = 1), "change in NM effect per prior NM, betting"),
    fe_contrast(m2, c(`isNM:trial_c` = 1), "change in NM effect per trial, no betting"),
    fe_contrast(m2, c(`isNM:trial_c` = 1, `isNM:trial_c:bet` = 1), "change in NM effect per trial, betting")) |>
    mutate(dv = dv, model = paste(tag, "+ NM x trial"), .before = 1)
  list(model = m, contr = bind_rows(contr, contr2), curve = curve)
}
a42 <- atten(nmcl_tr |> filter(study == "Study 5"), "conf_next", "S5")
a43 <- map(c("motivation", "pleased", "luck"), ~ atten(nmcl_now |> filter(study == "Study 5"), .x, "S5"))
a43p <- map(c("motivation", "pleased", "luck"), ~ atten(nmcl_now |> filter(study != "Study 1"), .x, "pooled S2-S5", study_fe = TRUE))
a42p <- atten(nmcl_tr |> filter(study != "Study 1"), "conf_next", "pooled S2-S5", study_fe = TRUE)
R$a4_contr <- bind_rows(a42$contr, map_dfr(a43, "contr"), a42p$contr, map_dfr(a43p, "contr"))
R$a4_curve <- bind_rows(a42$curve, map_dfr(a43, "curve"), a42p$curve, map_dfr(a43p, "curve"))
# observed (raw) NM - CL by prior NMs, Study 5, for the figure: cell means
R$a4_raw <- nmcl_now |> filter(study %in% c("Study 2", "Study 3", "Study 4", "Study 5")) |>
  group_by(study, betting_f, outcome, cum_NM) |> summarise(m = mean(motivation), n = n()) |> ungroup()

# ============ Analysis 4.4: near misses since the last win ========================
R$a44_dist <- d |> filter(study == "Study 5", trial > 1) |> count(loss_streak, nm_since_win)
m44c <- lmer(confidence ~ (nm_since_win + loss_streak + cum_win + trial_c) * bet + (1 | pid) + (1 | race),
             data = d |> filter(study == "Study 5", trial > 1))
m44m <- lmer(motivation ~ isNM * nm_since_win * bet + loss_streak * bet + cum_win + trial_c + (1 | pid) + (1 | race),
             data = nmcl_now |> filter(study == "Study 5"))
R$a44_contr <- bind_rows(
  fe_contrast(m44c, c(nm_since_win = 1), "confidence: NM since win (replacing CL in streak), no betting"),
  fe_contrast(m44c, c(nm_since_win = 1, `nm_since_win:bet` = 1), "confidence: NM since win, betting"),
  fe_contrast(m44c, c(loss_streak = 1), "confidence: losing streak +1 (as CL), no betting"),
  fe_contrast(m44c, c(loss_streak = 1, `loss_streak:bet` = 1), "confidence: losing streak +1 (as CL), betting"),
  fe_contrast(m44m, c(`isNM:nm_since_win` = 1), "motivation: NM effect per prior NM since win, no betting"),
  fe_contrast(m44m, c(`isNM:nm_since_win` = 1, `isNM:nm_since_win:bet` = 1), "motivation: NM effect per prior NM since win, betting"),
  fe_contrast(m44m, c(`isNM:nm_since_win:bet` = 1), "motivation: three-way x betting"))
DIAG$m44c <- diag_row(m44c, "A4.4 confidence ~ NM since win (S5)"); DIAG$m44m <- diag_row(m44m, "A4.4 motivation (S5)")

R$diagnostics <- bind_rows(DIAG)
# residual plots for the main Study 5 models
pdf(sprintf("revision/figures/diagnostics_confidence_%s.pdf", SAMPLE), width = 8, height = 4)
for (nm in c("m1", "m2", "m3", "m41")) {
  m <- get(nm); par(mfrow = c(1, 2))
  plot(fitted(m), resid(m), pch = 16, cex = .3, main = paste(nm, "residuals vs fitted"), xlab = "fitted", ylab = "residual")
  qqnorm(resid(m), pch = 16, cex = .3, main = paste(nm, "QQ")); qqline(resid(m))
}
m <- a43[[1]]$model; plot(fitted(m), resid(m), pch = 16, cex = .3, main = "A4.3 motivation residuals"); qqnorm(resid(m), pch = 16, cex = .3); qqline(resid(m))
invisible(dev.off())
saveRDS(R, sprintf("revision/output/results_confidence_%s.rds", SAMPLE))
cat("saved results_confidence_", SAMPLE, "\n", sep = "")
