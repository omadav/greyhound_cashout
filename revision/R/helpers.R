# Shared helpers for the revision analyses. Run everything from the project root.
suppressPackageStartupMessages({
  library(tidyverse); library(lme4); library(lmerTest); library(BayesFactor)
})
options(dplyr.summarise.inform = FALSE, width = 200)

load_trials <- function(sample = c("primary", "lenient")) {
  sample <- match.arg(sample)
  d <- readRDS("revision/output/trials.rds")
  if (sample == "primary") d <- filter(d, incl_primary)
  d |> mutate(trial_c = trial - 10.5,
              outcome = factor(outcome, levels = c("CL", "NM", "NW", "CW")),   # CL = reference
              bet = as.integer(betting))
}

# Linear combination of fixed effects with Satterthwaite df and 95% CI.
fe_contrast <- function(m, weights, label) {
  L <- setNames(rep(0, length(fixef(m))), names(fixef(m)))
  # match interaction terms regardless of the order of their components
  key <- function(x) vapply(strsplit(x, ":", fixed = TRUE), function(p) paste(sort(p), collapse = ":"), "")
  mt <- names(L)[match(key(names(weights)), key(names(L)))]
  names(weights) <- ifelse(is.na(mt), names(weights), mt)
  miss <- setdiff(names(weights), names(L))
  if (length(miss)) stop("unknown coefficient(s): ", paste(miss, collapse = ", "))
  L[names(weights)] <- weights
  r <- lmerTest::contest(m, L, joint = FALSE, confint = TRUE)
  tibble(contrast = label, est = r$Estimate, se = r$`Std. Error`, df = r$df,
         t = r$`t value`, p = r$`Pr(>|t|)`, lo = r$lower, hi = r$upper)
}
coefs <- function(m) {
  s <- summary(m)$coefficients
  ci <- tryCatch(confint(m, parm = "beta_", method = "Wald"), error = function(e) NULL)
  out <- tibble(term = rownames(s), est = s[, 1], se = s[, 2], df = s[, "df"], t = s[, "t value"], p = s[, "Pr(>|t|)"])
  if (!is.null(ci)) out <- mutate(out, lo = ci[term, 1], hi = ci[term, 2])
  out
}
# Model diagnostics record
diag_row <- function(m, name) {
  msgs <- m@optinfo$conv$lme4$messages
  tibble(model = name, n_obs = nobs(m), n_pid = ngrps(m)[["pid"]] %||% NA,
         singular = isSingular(m), converged = !any(!grepl("singular", msgs)),
         zero_var = paste(names(Filter(function(v) all(diag(as.matrix(v)) < 1e-6), VarCorr(m))), collapse = ","), messages = paste(msgs, collapse = "; "),
         resid_sd = sigma(m), AIC = AIC(m))
}
# Paired comparison with BF (as in the manuscript: JZS, r = .707)
paired_bf <- function(a, b, label) {
  ok <- !is.na(a) & !is.na(b); a <- a[ok]; b <- b[ok]
  r <- t.test(a, b, paired = TRUE)
  bf10 <- extractBF(ttestBF(a, b, paired = TRUE))$bf
  tibble(contrast = label, n = length(a), diff = mean(a - b), lo = r$conf.int[1], hi = r$conf.int[2],
         t = unname(r$statistic), df = unname(r$parameter), p = r$p.value,
         dz = mean(a - b) / sd(a - b), BF10 = bf10, BF01 = 1 / bf10)
}
welch_bf <- function(a, b, label, alternative = "two.sided") {
  r <- t.test(a, b, alternative = alternative)
  r2 <- t.test(a, b)  # two-sided CI always reported
  sp <- sqrt(((length(a) - 1) * var(a) + (length(b) - 1) * var(b)) / (length(a) + length(b) - 2))
  interval <- switch(alternative, less = c(-Inf, 0), greater = c(0, Inf), NULL)
  bfo <- if (is.null(interval)) ttestBF(a, b) else ttestBF(a, b, nullInterval = interval)
  bf10 <- extractBF(bfo)$bf[1]
  tibble(contrast = label, n1 = length(a), n2 = length(b), diff = mean(a) - mean(b),
         lo = r2$conf.int[1], hi = r2$conf.int[2], t = unname(r$statistic), df = unname(r$parameter),
         p = r$p.value, d = (mean(a) - mean(b)) / sp, BF10 = bf10, BF01 = 1 / bf10, alternative = alternative)
}
# Between-subject mean and 95% CI
mci <- function(x) { x <- x[!is.na(x)]; n <- length(x); m <- mean(x); h <- qt(.975, n - 1) * sd(x) / sqrt(n)
  tibble(m = m, lo = m - h, hi = m + h, n = n) }

# Plot theme shared by all revision figures
theme_paper <- function(base = 10) {
  theme_classic(base_size = base, base_family = "Helvetica") +
    theme(strip.background = element_blank(), strip.text = element_text(face = "bold", size = base),
          axis.text = element_text(colour = "black"), legend.position = "bottom",
          legend.title = element_blank(), plot.title = element_text(face = "bold", size = base + 1),
          panel.grid.major.y = element_line(colour = "grey92", linewidth = .3))
}
col_out <- c(CW = "#1B7837", NW = "#5AAE61", NM = "#E08214", CL = "#B2182B")
lab_out <- c(CW = "Clear win", NW = "Narrow win", NM = "Near miss", CL = "Clear loss")
col_bet <- c(`no betting` = "#4D4D4D", betting = "#D6604D")

# Cousineau-Morey within-subject CIs (same as analysis/greyhound_report.Rmd); requires prolificPID column
wsci <- function(dat, group, colname, conf = 0.95) {
  g <- rlang::ensym(group)
  M <- dplyr::n_distinct(dat[[rlang::as_string(g)]]); gm <- mean(dat[[colname]])
  dat |> group_by(prolificPID) |>
    mutate(subj = mean(.data[[colname]]), yn = .data[[colname]] - subj + gm) |>
    ungroup() |> group_by(!!g) |>
    summarise(m = mean(.data[[colname]]), sdn = sd(yn), nn = n(), .groups = "drop") |>
    mutate(sem = sdn / sqrt(nn) * sqrt(M / (M - 1)),
           ci = qt(1 - (1 - conf) / 2, nn - 1) * sem, lo = m - ci, hi = m + ci)
}
