# Phase 4: main and supplementary figures for the revised manuscript (primary sample).
source("revision/R/helpers.R")
d <- load_trials("primary")
RC <- readRDS("revision/output/results_confidence_primary.rds")
RS <- readRDS("revision/output/results_stakes_primary.rds")
out <- "revision/figures"
save_fig <- function(p, name, w, h) ggsave(file.path(out, name), p, width = w, height = h, device = "pdf", useDingbats = FALSE)
sample_lab <- function(study, betting_f) ifelse(study == "Study 5", paste0("Study 5\n", betting_f), as.character(study))
lev_samples <- c("Study 1", "Study 2", "Study 3", "Study 4", "Study 5\nno betting", "Study 5\nbetting")

# ---------------- Figure 1: procedure and outcome classification -----------------
steps <- tibble(x = 1:6, lab = c("Race card:\nback a dog", "Confidence\n(0-100)", "Stake\n(betting only)",
                                 "Watch the\nrace", "Result", "Pleasure, luck,\nmotivation"),
                fill = c("a", "a", "b", "a", "a", "a"))
pA <- ggplot(steps) +
  geom_tile(aes(x, 0, fill = fill), width = .86, height = .9, colour = "black", linewidth = .3) +
  geom_text(aes(x, 0, label = lab), size = 2.9, lineheight = .9) +
  geom_segment(data = tibble(x = 1:5), aes(x = x + .44, xend = x + .56, y = 0, yend = 0),
               arrow = arrow(length = unit(1.4, "mm")), linewidth = .3) +
  annotate("text", x = 1.5, y = -.65, label = "before the race", size = 2.6, fontface = "italic") +
  annotate("text", x = 5.5, y = -.65, label = "after the race", size = 2.6, fontface = "italic") +
  scale_fill_manual(values = c(a = "grey95", b = "#FBE3D6"), guide = "none") +
  coord_cartesian(ylim = c(-.85, .5)) + theme_void() + labs(title = "A   Sequence of each of the 20 trials")
grid <- tibble(race = rep(c("Close race", "Clear race"), each = 2), dog = rep(c("Backed dog won", "Backed dog lost"), 2),
               out = c("NW", "NM", "CW", "CL"))
pB <- ggplot(grid, aes(race, dog, fill = out)) + geom_tile(colour = "white", linewidth = 1.5) +
  geom_text(aes(label = lab_out[out]), colour = "white", fontface = "bold", size = 3.2) +
  scale_fill_manual(values = col_out, guide = "none") + scale_y_discrete(limits = rev) +
  labs(title = "B   Race outcomes", x = NULL, y = NULL) + theme_paper() +
  theme(axis.line = element_blank(), axis.ticks = element_blank(), panel.grid.major.y = element_blank())
save_fig(patchwork::wrap_plots(pA, pB, ncol = 1, heights = c(1, 1.1)), "fig1_procedure.pdf", 6.5, 4)

# ---------------- Figure 2: near-miss effect across studies ------------------------
pm <- d |> group_by(study, betting_f, pid, outcome) |> summarise(across(c(confidence, motivation, pleased, luck), mean)) |> ungroup()
w <- pm |> pivot_wider(id_cols = c(study, betting_f, pid), names_from = outcome, values_from = c(confidence, motivation, pleased, luck))
eff <- map_dfr(c(motivation = "Motivation", pleased = "Pleasure", luck = "Luck", confidence = "Confidence (pre-race)"), function(lbl) NULL)
eff <- map_dfr(c("motivation", "pleased", "luck", "confidence"), function(v)
  w |> group_by(study, betting_f) |> group_modify(~ paired_bf(.x[[paste0(v, "_NM")]], .x[[paste0(v, "_CL")]], v)) |> ungroup()) |>
  mutate(sample = factor(sample_lab(study, betting_f), levels = rev(lev_samples)),
         rating = factor(contrast, levels = c("motivation", "pleased", "luck", "confidence"),
                         labels = c("Motivation", "Pleasure", "Luck", "Confidence (pre-race)")))
write_csv(eff, "revision/output/fig2_nm_minus_cl_by_sample.csv")
p2 <- ggplot(eff, aes(diff, sample, colour = betting_f)) +
  geom_vline(xintercept = 0, linewidth = .3, colour = "grey40") +
  geom_errorbarh(aes(xmin = lo, xmax = hi), height = 0, linewidth = .5) + geom_point(size = 2) +
  facet_wrap(~ rating, nrow = 1) + scale_colour_manual(values = col_bet) +
  labs(x = "Near miss minus clear loss (points on the 0-100 scale)", y = NULL) + theme_paper() +
  theme(panel.grid.major.y = element_blank(), panel.grid.major.x = element_line(colour = "grey92", linewidth = .3))
save_fig(p2, "fig2_near_miss_effect.pdf", 7, 3.2)

# ---------------- Figure 3: next stake by previous outcome --------------------------
ws <- RS$a5_wsci |> mutate(sample = recode(study, `Study 5` = "Study 5 (betting group)"),
                          condition = factor(condition, levels = c("CW", "NW", "NM", "CL")))
p3 <- ggplot(ws, aes(condition, m, colour = condition)) +
  geom_errorbar(aes(ymin = lo, ymax = hi), width = .15, linewidth = .5) + geom_point(size = 2.3) +
  facet_wrap(~ sample, nrow = 1) + scale_colour_manual(values = col_out, guide = "none") +
  scale_x_discrete(labels = c(CW = "Clear\nwin", NW = "Narrow\nwin", NM = "Near\nmiss", CL = "Clear\nloss")) +
  labs(x = "Outcome of the previous race", y = "Stake on the next race\n(% of balance)") + theme_paper()
save_fig(p3, "fig3_next_stake.pdf", 6.5, 2.8)

# ---------------- Figure 4: betting availability and confidence (Study 5) ------------
s5 <- d |> filter(study == "Study 5")
pp <- s5 |> group_by(pid, betting_f) |> summarise(conf = mean(confidence)) |> ungroup()
gm <- pp |> group_by(betting_f) |> summarise(mci(conf))
p4a <- ggplot(pp, aes(betting_f, conf, colour = betting_f)) +
  geom_jitter(width = .12, alpha = .35, size = 1.1) +
  geom_errorbar(data = gm, aes(y = m, ymin = lo, ymax = hi), width = .12, linewidth = .7, colour = "black") +
  geom_point(data = gm, aes(y = m), size = 2.6, colour = "black") +
  scale_colour_manual(values = col_bet, guide = "none") + coord_cartesian(ylim = c(0, 100)) +
  labs(title = "A", x = NULL, y = "Mean confidence (0-100)") + theme_paper()
p4b <- ggplot(RC$a1_means, aes(trial, m, colour = betting_f, fill = betting_f)) +
  geom_ribbon(aes(ymin = lo, ymax = hi), alpha = .15, colour = NA) + geom_line(linewidth = .6) + geom_point(size = 1.2) +
  scale_colour_manual(values = col_bet) + scale_fill_manual(values = col_bet) + coord_cartesian(ylim = c(20, 80)) +
  scale_x_continuous(breaks = c(1, 5, 10, 15, 20)) +
  labs(title = "B", x = "Race", y = "Confidence (0-100)") + theme_paper()
save_fig(p4a + labs(title = NULL), "fig4_confidence_betting.pdf", 3.2, 3.2)
save_fig(patchwork::wrap_plots(p4a, p4b, widths = c(.7, 1.3)), "figS_confidence_trials.pdf", 6.5, 3)

# ---------------- Figure 5: attenuation of the near-miss effect by betting (Study 5) --
pm5 <- pm |> filter(study == "Study 5") |> pivot_longer(c(confidence, motivation, pleased, luck), names_to = "rating") |>
  filter(rating != "confidence") |> mutate(rating = factor(rating, c("motivation", "pleased", "luck"), c("Motivation", "Pleasure", "Luck")))
m5 <- pm5 |> group_by(betting_f, outcome, rating) |> summarise(mci(value)) |> ungroup() |>
  mutate(outcome = factor(outcome, levels = c("CW", "NW", "NM", "CL")))
p5a <- ggplot(m5, aes(outcome, m, colour = betting_f, group = betting_f)) +
  geom_errorbar(aes(ymin = lo, ymax = hi), width = .15, position = position_dodge(.4), linewidth = .5) +
  geom_point(size = 2, position = position_dodge(.4)) + facet_wrap(~ rating, nrow = 1) +
  scale_colour_manual(values = col_bet) + coord_cartesian(ylim = c(0, 100)) +
  scale_x_discrete(labels = c(CW = "Clear\nwin", NW = "Narrow\nwin", NM = "Near\nmiss", CL = "Clear\nloss")) +
  labs(title = "A", x = NULL, y = "Mean rating (0-100)") + theme_paper()
d5 <- eff |> filter(study == "Study 5", rating != "Confidence (pre-race)") |> mutate(rating = droplevels(rating))
p5b <- ggplot(d5, aes(betting_f, diff, colour = betting_f)) + geom_hline(yintercept = 0, linewidth = .3, colour = "grey40") +
  geom_errorbar(aes(ymin = lo, ymax = hi), width = .12, linewidth = .6) + geom_point(size = 2.3) +
  facet_wrap(~ rating, nrow = 1) + scale_colour_manual(values = col_bet, guide = "none") +
  labs(title = "B", x = NULL, y = "Near miss minus\nclear loss") + theme_paper()
save_fig(patchwork::wrap_plots(p5a, p5b, ncol = 1, heights = c(1.25, 1)), "fig5_attenuation.pdf", 6.5, 5)

# ---------------- Figure 6: near misses and later confidence; repeated near misses -----
cn <- RC$a2_paired |> mutate(sample = factor(sample_lab(study, betting_f), levels = rev(lev_samples)))
p6a <- ggplot(cn, aes(diff, sample, colour = betting_f)) + geom_vline(xintercept = 0, linewidth = .3, colour = "grey40") +
  geom_errorbarh(aes(xmin = lo, xmax = hi), height = 0, linewidth = .5) + geom_point(size = 2) +
  scale_colour_manual(values = col_bet) +
  labs(title = "A", x = "Confidence before the next race:\nafter near miss minus after clear loss", y = NULL) +
  theme_paper() + theme(panel.grid.major.y = element_blank(), legend.position = "none")
cv <- RC$a4_curve |> filter(model == "S5", dv %in% c("motivation", "conf_next")) |>
  mutate(dv = factor(dv, c("motivation", "conf_next"), c("Motivation", "Confidence, next race")),
         group = factor(contrast, levels = c("no betting", "betting")))
cells <- RC$a4_cells |> rename(group = betting_f) |> filter(cum_NM <= 5)
p6b <- ggplot(cv, aes(k, est, colour = group, fill = group)) + geom_hline(yintercept = 0, linewidth = .3, colour = "grey40") +
  geom_ribbon(aes(ymin = lo, ymax = hi), alpha = .15, colour = NA) + geom_line(linewidth = .6) +
  facet_wrap(~ dv, nrow = 1) + scale_colour_manual(values = col_bet) + scale_fill_manual(values = col_bet) +
  scale_x_continuous(breaks = 0:5) +
  labs(title = "B", x = "Near misses experienced before the current race", y = "Near miss minus clear loss\n(model estimate)") +
  theme_paper()
save_fig(patchwork::wrap_plots(p6a, p6b, widths = c(.8, 1.6)), "fig6_learning.pdf", 7, 3.2)

# ---------------- Supplementary figures ------------------------------------------------
# S: stakes in points by previous outcome, and P(win) by losing streak (design property)
pts <- RS$a5_means |> mutate(prev_outcome = factor(prev_outcome, levels = c("CW", "NW", "NM", "CL")))
ps1 <- ggplot(pts, aes(prev_outcome, pts_m, colour = prev_outcome)) + geom_point(size = 2.3) +
  geom_errorbar(aes(ymin = pts_m - 1.96 * pts_sd / sqrt(n), ymax = pts_m + 1.96 * pts_sd / sqrt(n)), width = .15) +
  facet_wrap(~ study) + scale_colour_manual(values = col_out, guide = "none") +
  labs(x = "Outcome of the previous race", y = "Stake on the next race (points)") + theme_paper()
save_fig(ps1, "figS_stake_points.pdf", 6.5, 2.8)
ps2 <- ggplot(RS$ev_by_streak |> filter(n >= 25), aes(loss_streak, p_win)) + geom_hline(yintercept = .5, linetype = 2, colour = "grey50") +
  geom_point(aes(size = n)) + geom_line() + scale_size_area(max_size = 4) +
  labs(x = "Consecutive losses before the race", y = "Proportion of races won", size = "Races") + theme_paper()
save_fig(ps2, "figS_pwin_streak.pdf", 4.5, 3)
# S: sensitivity forest (primary vs lenient), NM - CL on ratings
SEN <- readRDS("revision/output/results_sensitivity.rds")
sen <- bind_rows(SEN$primary$ratings |> mutate(sample = "Primary"), SEN$lenient$ratings |> mutate(sample = "Outcome-check failures retained")) |>
  filter(contrast != "confidence") |> mutate(rating = factor(contrast, c("motivation", "pleased", "luck"), c("Motivation", "Pleasure", "Luck")),
                                             study = factor(study, levels = rev(levels(d$study))))
ps3 <- ggplot(sen, aes(diff, study, colour = sample)) + geom_vline(xintercept = 0, colour = "grey40", linewidth = .3) +
  geom_errorbarh(aes(xmin = lo, xmax = hi), height = 0, position = position_dodge(.5)) + geom_point(position = position_dodge(.5)) +
  facet_wrap(~ rating) + scale_colour_manual(values = c(Primary = "black", `Outcome-check failures retained` = "#2166AC")) +
  labs(x = "Near miss minus clear loss", y = NULL) + theme_paper()
save_fig(ps3, "figS_sensitivity.pdf", 6.5, 3)
cat("figures written\n")
