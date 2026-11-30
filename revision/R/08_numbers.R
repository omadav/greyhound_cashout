# Phase 7 support: writes revision/manuscript/numbers_revision.tex with \res{} keys for every new
# number quoted in the revised manuscript, plus the main-text summary table (tab_nm_summary.tex).
source("revision/R/helpers.R")
RC <- readRDS("revision/output/results_confidence_primary.rds")
RL <- readRDS("revision/output/results_confidence_lenient.rds")
RS <- readRDS("revision/output/results_stakes_primary.rds")
RP <- readRDS("revision/output/results_pgsi_primary.rds")
SEN <- readRDS("revision/output/results_sensitivity.rds")
LK <- readRDS("revision/output/results_link_primary.rds")
eff <- read_csv("revision/output/fig2_nm_minus_cl_by_sample.csv", show_col_types = FALSE)

nolead <- function(x) sub("^(-?)0\\.", "\\1.", x)
fp  <- function(p) ifelse(p < .001, "$p < .001$", paste0("$p = ", nolead(sprintf("%.3f", p)), "$"))
f1  <- function(x) gsub("-", "$-$", sprintf("%.1f", x), fixed = TRUE)
f2  <- function(x) gsub("-", "$-$", sprintf("%.2f", x), fixed = TRUE)
fdf <- function(df) ifelse(abs(df - round(df)) < .05, sprintf("%d", as.integer(round(df))), sprintf("%.1f", df))
fbf <- function(bf) ifelse(bf >= 1000, "> 1000", ifelse(bf >= 100, sprintf("%.0f", bf), ifelse(bf >= 10, sprintf("%.1f", bf), sprintf("%.2f", bf))))
ci  <- function(lo, hi) paste0("95\\% CI [", f1(lo), ", ", f1(hi), "]")
ci2 <- function(lo, hi) paste0("95\\% CI [", f2(lo), ", ", f2(hi), "]")
tstat <- function(t, df, p) paste0("$t(", fdf(df), ") = ", sprintf("%.2f", t), "$, ", fp(p))
res <- list(); put <- function(k, v) res[[k]] <<- as.character(v)
# model contrast: estimate, CI, p
mc <- function(row) paste0("$b = ", sub("^-", "-", sprintf("%.2f", row$est)), "$, ", ci2(row$lo, row$hi), ", ", fp(row$p))
mc <- function(row) paste0(f2(row$est), ", ", ci2(row$lo, row$hi), ", ", fp(row$p))
get <- function(tab, ...) { r <- filter(tab, ...); stopifnot(nrow(r) == 1); r }

# ---- Study 5 next stake after NM vs CL (third test) -------------------------------
r <- get(RS$a5_nmcl, study == "Study 5", contrast == "stake % after NM - after CL")
m <- RS$a5_means |> filter(study == "Study 5")
put("s5-bet-NM", f1(m$pct_m[m$prev_outcome == "NM"])); put("s5-bet-CL", f1(m$pct_m[m$prev_outcome == "CL"]))
put("s5-bet-stat", tstat(r$t, r$df, r$p)); put("s5-bet-BF01", fbf(r$BF01)); put("s5-bet-diff", f1(r$diff)); put("s5-bet-ci", ci(r$lo, r$hi))
r <- get(RS$a5_nmcl, study == "Study 5", contrast == "stake points after NM - after CL"); put("s5-betpts-BF01", fbf(r$BF01))
put("s5-bet-wilcox-p", fp(RS$a5_nmcl_wilcox$p_wilcox_pct[RS$a5_nmcl_wilcox$study == "Study 5"]))
# ---- losses vs wins: proportion and points -----------------------------------------
for (s in c("Study 3", "Study 4", "Study 5")) { k <- tolower(gsub("Study ", "s", s))
  a <- get(RS$a5_lossvwin, study == s, contrast == "stake % after loss - after win")
  b <- get(RS$a5_lossvwin, study == s, contrast == "stake points after loss - after win")
  put(paste0(k, "-lw-pct"), f1(a$diff)); put(paste0(k, "-lw-pct-stat"), tstat(a$t, a$df, a$p))
  put(paste0(k, "-lw-pts"), f1(b$diff)); put(paste0(k, "-lw-pts-stat"), tstat(b$t, b$df, b$p)) }
r <- get(RS$a5_bal_models, term == "prev_loss", model == "stake % ~ prev loss + log balance"); put("lw-model", mc(r))
r <- get(RS$a5_bal_models, term == "prev_loss", model == "same, balance above the 20-point floor"); put("lw-model-nofloor", mc(r))
put("pwin-after-loss", nolead(sprintf("%.2f", RS$ev_by_prev$p_win[!RS$ev_by_prev$prev_win])))
put("pwin-after-win", nolead(sprintf("%.2f", RS$ev_by_prev$p_win[RS$ev_by_prev$prev_win])))
put("floor-stake", sprintf("%.0f", mean(RS$a5_floor$stake_at_floor))); put("above-stake", sprintf("%.0f", mean(RS$a5_floor$stake_above)))
put("pct-below-100-min", sprintf("%.0f", min(RS$ev_final$pct_below_100))); put("pct-below-100-max", sprintf("%.0f", max(RS$ev_final$pct_below_100)))
put("prop25-final", sprintf("%.0f", RS$ev_constant_prop$final_no_floor[RS$ev_constant_prop$p == .25]))
# ---- confidence and stakes ----------------------------------------------------------
r <- get(RS$a5_conf, term == "conf_w"); put("stake-conf-w", mc(r)); put("stake-conf-w-b", f2(r$est))
r <- get(RS$a5_conf, term == "conf_b"); put("stake-conf-b", mc(r))
r <- get(RS$a5_mediation, contrast == "wins - CL", model == "without confidence"); put("stake-winsCL", mc(r))
r <- get(RS$a5_mediation, contrast == "wins - CL", model == "with confidence (within + between)"); put("stake-winsCL-conf", mc(r))
# ---- Analysis 1: confidence across trials (Study 5) ---------------------------------
r <- RC$a1_first; put("a1-first-diff", f1(r$diff)); put("a1-first-ci", ci(r$lo, r$hi)); put("a1-first-stat", tstat(r$t, r$df, r$p)); put("a1-first-BF01", fbf(r$BF01))
r <- RL$a1_first; put("a1-first-len-diff", f1(r$diff)); put("a1-first-len-ci", ci(r$lo, r$hi)); put("a1-first-len-p", fp(r$p))
r <- get(RC$a1_contr, contrast == "slope per trial, no betting"); put("a1-slope-nobet", mc(r))
r <- get(RC$a1_contr, contrast == "slope per trial, betting"); put("a1-slope-bet", mc(r))
r <- get(RC$a1_contr, contrast == "slope difference (betting - no betting)"); put("a1-slope-diff", mc(r))
r <- get(RC$a1_contr, contrast == "group difference at trial 20 (model)"); put("a1-t20", mc(r))
q <- RC$a1_compare; put("a1-quad-lrt", paste0("$\\chi^2(2) = ", sprintf("%.1f", q$Chisq[2]), "$, ", fp(q$`Pr(>Chisq)`[2])))
# ---- Analysis 2: confidence after NM vs CL ----------------------------------------
for (i in seq_len(nrow(RC$a2_paired))) { r <- RC$a2_paired[i, ]
  k <- paste0("a2-", tolower(gsub("Study ", "s", r$study)), if (r$study == "Study 5") ifelse(r$betting_f == "betting", "bet", "nobet") else "")
  put(paste0(k, "-diff"), f1(r$diff)); put(paste0(k, "-stat"), tstat(r$t, r$df, r$p)); put(paste0(k, "-BF"), fbf(ifelse(r$p < .05, r$BF10, r$BF01))) }
r <- RC$a2_interaction_pm; put("a2-s5-int", paste0(f1(r$diff), " points, ", ci(r$lo, r$hi), ", ", tstat(r$t, r$df, r$p))); put("a2-s5-int-BF01", fbf(r$BF01))
r <- get(RC$a2_pooled, contrast == "(NM - CL) x betting"); put("a2-pooled-int", mc(r))
r <- get(RC$a2_pooled, contrast == "NM - CL, no betting"); put("a2-pooled-nobet", mc(r))
r <- get(RC$a2_pooled, contrast == "NM - CL, betting"); put("a2-pooled-bet", mc(r))
r <- get(RC$a2_pooled, contrast == "wins - CL, no betting"); put("a2-pooled-wins-nobet", f1(r$est))
r <- get(RC$a2_pooled, contrast == "wins - CL, betting"); put("a2-pooled-wins-bet", f1(r$est))
r <- get(RC$a2_contr, model == "conf_next", contrast == "NM - NW, betting"); put("a2-s5-NMNW-bet", mc(r))
r <- get(RC$a2_contr, model == "conf_next", contrast == "NM - NW, no betting"); put("a2-s5-NMNW-nobet", mc(r))
# ---- Analysis 3 and 4 -------------------------------------------------------------
r <- get(RC$a3_contr, model == "linear trial", contrast == "cum NM (replacing a CL), no betting"); put("a3-nobet", mc(r))
r <- get(RC$a3_contr, model == "linear trial", contrast == "cum NM (replacing a CL), betting"); put("a3-bet", mc(r))
r <- get(RC$a3_contr, model == "linear trial", contrast == "cum NM x betting"); put("a3-int", mc(r))
r <- get(RC$a3_contr, model == "+ previous outcome", contrast == "cum NM (replacing a CL), no betting"); put("a3-nobet-rec", mc(r))
r <- get(RC$a3_contr, model == "linear trial", contrast == "cum wins (replacing a CL), no betting"); put("a3-wins-nobet", f2(r$est))
r <- get(RC$a3_contr, model == "linear trial", contrast == "cum wins (replacing a CL), betting"); put("a3-wins-bet", f2(r$est))
r <- get(RL$a3_contr, model == "linear trial", contrast == "cum NM x betting"); put("a3-int-len", mc(r))
r <- get(RC$a41_quad_terms, contrast == "quadratic, no betting"); put("a41-quad-nobet", mc(r))
r <- get(RC$a41_quad_terms, contrast == "quadratic, betting"); put("a41-quad-bet", mc(r))
r <- get(RC$a4_contr, model == "S5", dv == "motivation", contrast == "change in NM effect per prior NM, no betting"); put("a43-mot-nobet", mc(r))
r <- get(RC$a4_contr, model == "S5", dv == "motivation", contrast == "change in NM effect per prior NM, betting"); put("a43-mot-bet", mc(r))
r <- get(RC$a4_contr, model == "S5", dv == "motivation", contrast == "three-way: change per prior NM x betting"); put("a43-mot-3w", mc(r))
r <- get(RC$a4_contr, model == "S5", dv == "conf_next", contrast == "change in NM effect per prior NM, no betting"); put("a42-nobet", mc(r))
r <- get(RC$a4_contr, model == "S5", dv == "conf_next", contrast == "change in NM effect per prior NM, betting"); put("a42-bet", mc(r))
r <- get(RC$a4_contr, model == "pooled S2-S5", dv == "pleased", contrast == "change in NM effect per prior NM, no betting"); put("a43-ple-pooled", mc(r))
r <- get(RC$a4_contr, model == "pooled S2-S5", dv == "luck", contrast == "change in NM effect per prior NM, no betting"); put("a43-luck-pooled", mc(r))
r <- get(RC$a4_contr, model == "pooled S2-S5 + NM x trial", dv == "pleased", contrast == "change in NM effect per prior NM, no betting"); put("a43-ple-pooled-ctrl", mc(r))
r <- get(RC$a4_contr, model == "pooled S2-S5", dv == "motivation", contrast == "change in NM effect per prior NM, no betting"); put("a43-mot-pooled", mc(r))
r <- get(RC$a44_contr, contrast == "confidence: losing streak +1 (as CL), no betting"); put("a44-streak-nobet", mc(r))
r <- get(RC$a44_contr, contrast == "confidence: losing streak +1 (as CL), betting"); put("a44-streak-bet", mc(r))
r <- get(RC$a44_contr, contrast == "confidence: NM since win (replacing CL in streak), no betting"); put("a44-nm-nobet", mc(r))
r <- get(RC$a44_contr, contrast == "motivation: NM effect per prior NM since win, no betting"); put("a44-mot-nobet", mc(r))
r <- get(RC$a44_contr, contrast == "motivation: NM effect per prior NM since win, betting"); put("a44-mot-bet", mc(r))
put("a44-max-nm", max(RC$a44_dist$nm_since_win)); put("a44-max-streak", max(RC$a44_dist$loss_streak))
# ---- confidence and attenuation link ------------------------------------------------
for (v in c("motivation", "pleased", "luck")) { r <- LK |> filter(dv == v)
  put(paste0("link-", v, "-alone"), f1(r$bet_alone)); put(paste0("link-", v, "-conf"), f1(r$bet_with_conf)) }
# ---- PGSI -----------------------------------------------------------------------------
pd <- RP$pgsi_dist; put("pgsi-s5-bet-M", f1(pd$mean[pd$betting_f == "betting"])); put("pgsi-s5-nobet-M", f1(pd$mean[pd$betting_f == "no betting"]))
put("pgsi-s5-n8-bet", pd$n8plus[pd$betting_f == "betting"]); put("pgsi-s5-n8-nobet", pd$n8plus[pd$betting_f == "no betting"])
r <- RP$pgsi_group_diff; put("pgsi-s5-diff-stat", tstat(r$t, r$df, r$p))
r <- RP$conf_x_pgsi |> filter(analysis == "mean confidence ~ betting x PGSI", term == "bet:pgsi_c")
put("pgsi-int", paste0(f2(r$est), ", ", ci2(r$lo, r$hi), ", ", fp(r$p))); put("pgsi-int-BF01", fbf(1 / r$BF10_interaction))
r <- RP$conf_x_pgsi |> filter(analysis == "mean confidence ~ betting x PGSI", term == "bet"); put("pgsi-bet-adj", f1(r$est))
r <- SEN$s5_pgsi_all_test; put("pgsi-s5-all-diff", tstat(r$t, r$df, r$p)); put("pgsi-s5-all-BF", fbf(r$BF10))
# ---- sensitivity ------------------------------------------------------------------
r <- SEN$lenient$conf; put("sens-s5-conf", paste0("$d = ", f2(r$d), "$, ", fp(r$p))); put("sens-s5-n", r$n1 + r$n2)
put("sens-s5-nbet", r$n1); put("sens-s5-nnobet", r$n2)
ss <- SEN$lenient$stakes; put("sens-stake-BF01-min", fbf(min(ss$BF01))); put("sens-stake-BF01-max", fbf(max(ss$BF01)))
r <- SEN$lenient$atten; put("sens-atten-mot", paste0(f1(r$diff[1]), " points, ", fp(r$p[1])))


# ---- Study 5: group difference after each outcome (betting - no betting) -----------------
d5 <- load_trials("primary") |> filter(study == "Study 5") |> group_by(pid, betting_f, outcome) |>
  summarise(across(c(motivation, pleased, luck), mean)) |> ungroup()
gd <- map_dfr(c("motivation", "pleased", "luck"), function(v) map_dfr(c("CW", "NW", "NM", "CL"), function(o) {
  x <- d5 |> filter(outcome == o); a <- x[[v]][x$betting_f == "betting"]; b <- x[[v]][x$betting_f == "no betting"]
  tibble(v = v, o = o, diff = mean(a) - mean(b), p = t.test(a, b)$p.value) }))
write_csv(gd, "revision/output/s5_group_diff_by_outcome.csv")
for (v in c("motivation", "pleased", "luck")) { g <- gd |> filter(v == !!v); k <- substr(v, 1, 3)
  put(paste0("s5-grp-", k, "-NM"), f1(abs(g$diff[g$o == "NM"])))
  put(paste0("s5-grp-", k, "-oth-min"), f1(min(abs(g$diff[g$o != "NM"])))); put(paste0("s5-grp-", k, "-oth-max"), f1(max(abs(g$diff[g$o != "NM"])))) }
# ---- Table: near-miss effect by sample (main text) ---------------------------------
tab <- eff |> filter(contrast != "confidence") |>
  mutate(cell = paste0(f1(diff), " [", f1(lo), ", ", f1(hi), "]"), dz = f2(dz), bf = fbf(BF10),
         sample = ifelse(study == "Study 5", paste0("Study 5, ", betting_f), study), n = n) |>
  select(sample, n, contrast, cell, dz, bf) |>
  pivot_wider(names_from = contrast, values_from = c(cell, dz, bf))
lev <- c("Study 1", "Study 2", "Study 3", "Study 4", "Study 5, no betting", "Study 5, betting")
tab <- tab[match(lev, tab$sample), ]
lines <- c("\\begin{tabular}{lrlrrlrrlrr}", "\\toprule",
  " & & \\multicolumn{3}{c}{Motivation} & \\multicolumn{3}{c}{Pleasure} & \\multicolumn{3}{c}{Luck} \\\\",
  "\\cmidrule(lr){3-5}\\cmidrule(lr){6-8}\\cmidrule(lr){9-11}",
  "Sample & $n$ & Diff. [95\\% CI] & $d_z$ & BF$_{10}$ & Diff. [95\\% CI] & $d_z$ & BF$_{10}$ & Diff. [95\\% CI] & $d_z$ & BF$_{10}$ \\\\", "\\midrule",
  sprintf("%s & %d & %s & %s & %s & %s & %s & %s & %s & %s & %s \\\\", tab$sample, tab$n,
          tab$cell_motivation, tab$dz_motivation, tab$bf_motivation, tab$cell_pleased, tab$dz_pleased, tab$bf_pleased,
          tab$cell_luck, tab$dz_luck, tab$bf_luck), "\\bottomrule", "\\end{tabular}")
dir.create("revision/manuscript/tables", showWarnings = FALSE, recursive = TRUE)
writeLines(lines, "revision/manuscript/tables/tab_nm_summary.tex")

out <- c("% Generated by revision/R/08_numbers.R -- do not edit by hand.", "\\makeatletter",
         sprintf("\\@namedef{res@%s}{%s}", names(res), unlist(res)), "\\makeatother")
writeLines(out, "revision/manuscript/numbers_revision.tex"); cat(length(res), "keys written\n")
