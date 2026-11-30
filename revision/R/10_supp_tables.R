# Phase 6: LaTeX tables for the Supplementary Materials, generated from the saved results.
source("revision/R/helpers.R")
RC <- readRDS("revision/output/results_confidence_primary.rds")
RS <- readRDS("revision/output/results_stakes_primary.rds")
RP <- readRDS("revision/output/results_pgsi_primary.rds")
SEN <- readRDS("revision/output/results_sensitivity.rds")
TR <- readRDS("revision/output/results_trajectory_s5_groups.rds")
LK <- readRDS("revision/output/results_link_primary.rds")
dir <- "revision/manuscript/tables"; dir.create(dir, showWarnings = FALSE, recursive = TRUE)
nolead <- function(x) sub("^(-?)0\\.", "\\1.", x)
fpt <- function(p) ifelse(p < .001, "$<$ .001", nolead(sprintf("%.3f", p)))
num <- function(x, k = 2) gsub("-", "$-$", formatC(x, format = "f", digits = k), fixed = TRUE)
fbf <- function(bf) ifelse(bf >= 1000, "$>$ 1000", ifelse(bf >= 100, sprintf("%.0f", bf), ifelse(bf >= 10, sprintf("%.1f", bf), sprintf("%.2f", bf))))
esc <- function(x) gsub("%", "\\\\%", gsub("_", "\\\\_", x))
write_tab <- function(df, file, align = NULL) {
  align <- align %||% paste0("l", strrep("r", ncol(df) - 1))
  lines <- c(sprintf("\\begin{tabular}{%s}", align), "\\toprule", paste(ifelse(grepl("$", names(df), fixed = TRUE), gsub("%", "\\\\%", names(df)), esc(names(df))), collapse = " & ") |> paste("\\\\"), "\\midrule",
             apply(df, 1, function(r) { r <- gsub("(?<!\\\\)%", "\\\\%", r, perl = TRUE)
               r <- ifelse(grepl("$", r, fixed = TRUE), r, gsub("_", " ", r, fixed = TRUE))
               paste(r, collapse = " & ") |> paste("\\\\") }), "\\bottomrule", "\\end{tabular}")
  writeLines(lines, file.path(dir, file))
}
contr_tab <- function(x) x |> transmute(Contrast = esc(contrast), Estimate = num(est), `95% CI` = paste0("[", num(lo), ", ", num(hi), "]"), `$p$` = fpt(p))

# S: Study 5 confidence across trials
write_tab(contr_tab(RC$a1_contr) |> bind_rows(tibble(Contrast = "Trial 1, Welch test (observed)", Estimate = num(RC$a1_first$diff),
  `95% CI` = paste0("[", num(RC$a1_first$lo), ", ", num(RC$a1_first$hi), "]"), `$p$` = fpt(RC$a1_first$p))), "supp_a1.tex", "lrrr")
# S: confidence before the next race by previous outcome, Study 5 model
write_tab(contr_tab(RC$a2_contr |> filter(model == "conf_next")), "supp_a2_s5.tex", "lrrr")
write_tab(contr_tab(RC$a2_contr |> filter(model != "conf_next", grepl("NM - CL", contrast)) |> mutate(contrast = paste0(model, ": ", contrast))), "supp_a2_s5_alt.tex", "lrrr")
write_tab(RC$a2_paired |> transmute(Sample = ifelse(study == "Study 5", paste0("Study 5, ", betting_f), as.character(study)), `$n$` = n,
  `Diff.` = num(diff, 1), `95% CI` = paste0("[", num(lo, 1), ", ", num(hi, 1), "]"), `$t$` = num(t), `$p$` = fpt(p), `$d_z$` = num(dz),
  `BF$_{10}$` = fbf(BF10)), "supp_a2_bystudy.tex", "lrrrrrrr")
write_tab(contr_tab(RC$a2_pooled), "supp_a2_pooled.tex", "lrrr")
# S: cumulative near misses
write_tab(contr_tab(RC$a3_contr |> mutate(contrast = paste0(model, ": ", contrast))), "supp_a3.tex", "lrrr")
write_tab(contr_tab(RC$a3_pooled), "supp_a3_pooled.tex", "lrrr")
write_tab(RC$a3_variation |> filter(trial > 2) |> transmute(Race = trial, `Mean prior NMs` = num(mean_cumNM), SD = num(sd_cumNM),
  `SD within trial and wins` = num(resid_sd), Range = range), "supp_a3_variation.tex", "rrrrr")
write_tab(bind_rows(contr_tab(RC$a41_quad_terms),
  RC$a41_turning |> transmute(Contrast = paste("turning point,", group), Estimate = num(est, 1), `95% CI` = paste0("[", num(lo, 1), ", ", num(hi, 1), "]"), `$p$` = "")),
  "supp_a41.tex", "lrrr")
# S: attenuation with prior near misses
a4 <- RC$a4_contr |> filter(!grepl("prior NMs on CL", contrast)) |>
  mutate(dv = recode(dv, conf_next = "Confidence (next race)", motivation = "Motivation", pleased = "Pleasure", luck = "Luck"))
write_tab(a4 |> filter(model %in% c("S5", "S5 + NM x trial")) |> transmute(Rating = dv, Model = esc(model), Contrast = esc(contrast), Estimate = num(est),
  `95% CI` = paste0("[", num(lo), ", ", num(hi), "]"), `$p$` = fpt(p)), "supp_a4_s5.tex", "lllrrr")
write_tab(a4 |> filter(!model %in% c("S5", "S5 + NM x trial")) |> transmute(Rating = dv, Model = esc(model), Contrast = esc(contrast), Estimate = num(est),
  `95% CI` = paste0("[", num(lo), ", ", num(hi), "]"), `$p$` = fpt(p)), "supp_a4_pooled.tex", "lllrrr")
write_tab(RC$a4_cells |> transmute(Group = betting_f, `Prior NMs` = cum_NM, `CL trials` = CL, `NM trials` = NM), "supp_a4_cells.tex", "lrrr")
write_tab(contr_tab(RC$a44_contr), "supp_a44.tex", "lrrr")
dist <- RC$a44_dist |> pivot_wider(names_from = nm_since_win, values_from = n, values_fill = 0)
names(dist) <- c("Losing streak", paste("NMs:", names(dist)[-1])); write_tab(dist, "supp_a44_dist.tex", strrep("r", ncol(dist)))
# S: stakes
write_tab(RS$a5_nmcl |> transmute(Study = study, Measure = ifelse(grepl("%", contrast), "% of balance", "points"), `$n$` = n,
  `Diff.` = num(diff, 1), `95% CI` = paste0("[", num(lo, 1), ", ", num(hi, 1), "]"), `$t$` = num(t), `$p$` = fpt(p), `BF$_{01}$` = fbf(BF01)),
  "supp_stake_nmcl.tex", "llrrrrrr")
write_tab(RS$a5_lossvwin |> transmute(Study = study, Measure = esc(sub(" after loss - after win", "", contrast)), `Diff. (loss $-$ win)` = num(diff, 1),
  `95% CI` = paste0("[", num(lo, 1), ", ", num(hi, 1), "]"), `$t$` = num(t), `$p$` = fpt(p)), "supp_stake_lossvwin.tex", "llrrrr")
write_tab(RS$a5_bal_models |> transmute(Model = esc(model), Term = recode(term, prev_loss = "previous loss", log_bal = "log balance"),
  Estimate = num(est), `95% CI` = paste0("[", num(lo), ", ", num(hi), "]"), `$p$` = fpt(p)), "supp_stake_balance.tex", "llrrr")
write_tab(bind_rows(RS$a5_conf |> mutate(study = "Studies 3--5 pooled"), RS$a5_conf_by_study) |>
  transmute(Sample = study, Term = recode(term, conf_w = "within participants", conf_b = "between participants"),
  Estimate = num(est), `95% CI` = paste0("[", num(lo), ", ", num(hi), "]"), `$p$` = fpt(p)), "supp_stake_conf.tex", "llrrr")
write_tab(RS$a5_mediation |> transmute(Model = model, Contrast = esc(contrast), Estimate = num(est), `95% CI` = paste0("[", num(lo), ", ", num(hi), "]"), `$p$` = fpt(p)),
  "supp_stake_med.tex", "llrrr")
write_tab(RS$ev_by_streak |> filter(n >= 10) |> transmute(`Losses before the race` = loss_streak, `P(win)` = nolead(sprintf("%.2f", p_win)), Races = n), "supp_ev_streak.tex", "rrr")
write_tab(RS$ev_final |> transmute(Study = study, `$n$` = n, `Median final balance` = num(mdn_final, 1), `% below 100` = num(pct_below_100, 1),
  `Mean bonus (GBP)` = num(mean_bonus), `% maximum bonus` = num(pct_max_bonus, 1)), "supp_ev_final.tex", "lrrrrr")
# S: link between confidence and attenuation
write_tab(LK |> transmute(Rating = recode(dv, pleased = "pleasure"), `Betting effect` = num(bet_alone, 1), `Adjusted for confidence` = num(bet_with_conf, 1),
  `Confidence slope` = num(conf_coef), `95% CI` = paste0("[", num(conf_lo), ", ", num(conf_hi), "]"), `$p$` = fpt(conf_p)), "supp_link.tex", "lrrrrr")
# S: PGSI
write_tab(RP$pgsi_dist |> transmute(Group = betting_f, `$n$` = n, Mean = num(mean), SD = num(sd), Median = num(mdn, 0), `% zero` = num(pct0, 1),
  `% 3+` = num(pct3plus, 1), `% 8+` = num(pct8plus, 1)), "supp_pgsi_s5.tex", "lrrrrrrr")
write_tab(bind_rows(RP$conf_x_pgsi, RP$secondary) |> filter(grepl("bet|pgsi", term), term != "(Intercept)") |>
  transmute(Analysis = esc(analysis), Term = esc(term), Estimate = num(est), `95% CI` = paste0("[", num(lo), ", ", num(hi), "]"), `$p$` = fpt(p),
  `BF$_{01}$ (interaction)` = fbf(1 / BF10_interaction)), "supp_pgsi_models.tex", "p{6cm}lrrrr")
# S: sensitivity
sens <- bind_rows(SEN$primary$ratings |> mutate(Sample = "primary"), SEN$lenient$ratings |> mutate(Sample = "lenient")) |>
  filter(contrast != "confidence") |> transmute(Study = study, Rating = recode(contrast, pleased = "pleasure"), Sample, `$n$` = n,
  `Diff.` = num(diff, 1), `$p$` = fpt(p), `$d_z$` = num(dz), `BF$_{10}$` = fbf(BF10)) |> arrange(Study, Rating, desc(Sample))
write_tab(sens, "supp_sens_ratings.tex", "lllrrrrr")
sens2 <- bind_rows(
  bind_rows(SEN$primary$stakes |> mutate(Sample = "primary"), SEN$lenient$stakes |> mutate(Sample = "lenient")) |>
    transmute(Test = paste(study, "next stake, NM $-$ CL"), Sample, `$n$` = as.character(n), Estimate = num(diff, 1), `$p$` = fpt(p), BF = paste0(fbf(BF01), " (BF$_{01}$)")),
  bind_rows(SEN$primary$conf |> mutate(Sample = "primary"), SEN$lenient$conf |> mutate(Sample = "lenient")) |>
    transmute(Test = "Study 5 confidence, betting $-$ no betting", Sample, `$n$` = paste(n1, n2, sep = "/"), Estimate = num(diff, 1), `$p$` = paste(fpt(p), "(one-tailed)"), BF = paste0(fbf(BF10), " (BF$_{-0}$)")),
  bind_rows(SEN$primary$atten |> mutate(Sample = "primary"), SEN$lenient$atten |> mutate(Sample = "lenient")) |>
    transmute(Test = paste("Study 5 NM $-$ CL,", sub("S5 NM - CL, ([a-z]+) .*", "\\1", contrast), ": betting $-$ no betting"), Sample, `$n$` = paste(n1, n2, sep = "/"),
              Estimate = num(diff, 1), `$p$` = fpt(p), BF = paste0(fbf(BF10), " (BF$_{10}$)")))
write_tab(sens2, "supp_sens_other.tex", "p{6.2cm}lrrrr")
write_tab(SEN$s5_excl |> transmute(Group = group, Completed = n, Excluded = excluded, `%` = num(pct, 1), `Outcome check` = outcome_check,
  `Slider check` = slider_check, `Same response` = straight, `Fast` = fast), "supp_excl_s5.tex", "lrrrrrrr")
# S: Study 5 trajectory within groups
write_tab(TR$tests |> mutate(across(everything(), ~ gsub("**", "", .x, fixed = TRUE))) |> filter(DV %in% c("Pleasure", "Motivation to continue", "Luck"), contrast != "fall-back vs stable") |>
  mutate(across(c(diff, dz, p), ~ as.numeric(gsub("[^0-9.eE-]", "", .x)))) |>
  transmute(Group = gsub("_", " ", group), `$n$` = n, Rating = sub(" to continue", "", DV), Contrast = contrast, `Diff.` = num(diff),
            `$d_z$` = num(dz), `$p$` = fpt(p)), "supp_traj_s5_groups.tex", "lrllrrr")
cat("supplementary tables written\n")
