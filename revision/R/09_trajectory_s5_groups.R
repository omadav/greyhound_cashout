# Secondary: Study 2 trajectory tests (catch-up vs fall-back, catch-up vs stable) on near-miss
# races, run within each Study 5 group. Uses traj_table() from analysis/greyhound_report.Rmd.
source("revision/R/00_load_studies.R")
.run_chunk_lines <- function(from_pattern) invisible(NULL)
src <- readLines("analysis/greyhound_report.Rmd"); s <- grep("^traj_table <- function", src); e <- s + which(src[(s + 1):length(src)] == "}")[1]
eval(parse(text = src[s:e]))
pairs <- list(list("catch-up", "fall-back", "catch-up vs fall-back", TRUE), list("catch-up", "stable", "catch-up vs stable", TRUE),
              list("fall-back", "stable", "fall-back vs stable", FALSE))
out <- map_dfr(c("no_betting", "betting"), function(g) {
  dd <- s6_nm |> filter(group == g)
  traj_table(dd, pairs) |> mutate(group = g, n = n_distinct(dd$prolificPID))
})
bf <- map_dfr(c("no_betting", "betting"), function(g) {
  w <- s6_nm |> filter(group == g) |> group_by(prolificPID, trajectory) |> summarise(p = mean(pleased), .groups = "drop") |>
    pivot_wider(names_from = trajectory, values_from = p)
  tibble(group = g, BF01_cu_fb = 1 / extractBF(ttestBF(w$`catch-up`, w$`fall-back`, paired = TRUE))$bf,
         BF01_cu_st = 1 / extractBF(ttestBF(w$`catch-up`, w$stable, paired = TRUE))$bf)
})
saveRDS(list(tests = out, bf_pleasure = bf), "revision/output/results_trajectory_s5_groups.rds"); print(bf)
