# Record of substantive changes: manuscript.tex → manuscript_revised.tex

## Unchanged
- **Introduction:** verbatim, checked automatically by `assemble.py`.
- **Declarations:** verbatim.
- **Preregistration:** the description of what was preregistered in Study 2 is verbatim.
- **Methods of Studies 1–5:** unchanged apart from the corrections listed below.

## Abstract
- Rewritten around the four questions:
  - generality of the near-miss effect;
  - no transfer to stakes;
  - betting availability lowers confidence and reduces the near-miss effect;
  - the exploratory learning results.
- The trajectory finding was removed from the abstract.
- The claim that the stake proportion was higher after losses was removed, because it is a denominator effect.

## General Method
- **Participants:** the "TODO" was replaced with the £2.00 completion fee, taken from the task configuration and the Study 2 preregistration. It is flagged for checking against the Prolific exports. Country filters, approval-rate filters and demographics are still TODO.
- **Stimuli:** a flag was added. The 2013 rating sheet does not support "majority vote; ties resolved by a fourth rater" for races 3, 20 and 31, and the race 16 record is inconsistent.
- **Task:** a reference to the new Figure 1 (procedure and outcomes) was added.
- **Measures:** added "Each slider started at a random position on every trial…", which was verified in the code and the data.
- **Measures:** the PGSI table moved to the Supplementary Materials (Table S1).
- **Data quality:** added the sensitivity analysis with outcome-check failures retained.
- **Statistical analysis:** added the R version and a paragraph on the exploratory mixed models, including the temporal alignment of history variables and the choice of CIs for within vs between comparisons.

## Study 1
- Added that participants received a fixed £2.00 bonus (from config comments; to verify).
- Results shortened.
- The per-study figure and table moved to the Supplementary Materials, replaced by Figure 2 and Table 2, which cover all studies.

## Study 2
- Results shortened.
- The confidence manipulation check is reported once and then dropped from later studies.
- Trajectory is reported in one paragraph.
- The PGSI × trajectory analysis, the trajectory figure and table, and the omnibus trajectory table moved to Section S3.

## Study 3
- **Corrected:** the sentence "Since the design assigned a win… the expected value of any stake was zero." It is not accurate:
  - the first race was always a win;
  - P(win) was .54 after a loss vs .41 after a win;
  - the 20-point floor truncated losses;
  - the bonus was capped at the starting balance, so betting could not raise it;
  - constant proportional staking loses money over 10 wins and 10 losses.

  It was replaced by an accurate description, with details in Section S4.
- Stake distributions and balance details moved to Section S4.

## Study 4
- Stake distribution details and the Wilcoxon/logit robustness checks moved to Section S4.

## Confidence Across Studies
- Shortened; the figure moved to Section S2 (Figure S6).
- The trajectory omnibus table moved to Section S3.

## Study 5
- Removed the sentence "Because exclusion rates were comparable between groups, this difference cannot be attributed to differential attrition." It was replaced by the sensitivity result. Section S7 notes that similar rates do not rule out selection.
- **New exploratory results:**
  - confidence across races and on race 1 (Figure 4B);
  - the third NM vs CL test of the next stake;
  - stakes in points vs proportion and the balance model;
  - PGSI by group.
- Figure 5 now uses between-subject CIs for the between-group comparison, and adds a panel with the NM − CL difference by group.
- **Corrected:** "ratings after wins and clear losses were similar between groups" was not accurate.
  - Betting lowered motivation after every outcome (by 7–10 points).
  - It lowered pleasure after clear losses by 8.4 points.
  - The text now gives the group differences after each outcome: pleasure dropped 37 points after near misses vs 2–8 after the other outcomes.
  - The floor-effect argument still holds. The same correction was made in the Discussion.

## New section: "Confidence and the Psychological Effects of Repeated Near Misses"
- Immediate effect of a near miss on later confidence, by betting availability.
- Cumulative near misses.
- Near-miss effect as a function of prior near misses and of near misses since the last win.
- Confidence and stakes.
- Figure 6 accompanies the section.

## General Discussion
- Rewritten (993 words) around:
  - (A) generality, with the novelty claim qualified by Reid's (1986) simulated horse races;
  - (B) the motivation–betting dissociation and persistence vs intensity;
  - (C) betting availability, confidence and attenuation, with no common mechanism supported;
  - (D) learning from near misses (Kassinove & Schare, 2001);
  - (E) severity;
  - (F) cash-out (Bennett et al., 2024, verified on Crossref);
  - (G) conclusion.
- Removed:
  - the paragraph on PGSI and stake interaction;
  - the "first time" claim;
  - the speculation that lower confidence explains the stake null, which the new analyses do not support.

## Figures and tables
- **Main text:** 12 figures and 10 tables became 6 figures and 2 tables.
  - Figure 1: procedure.
  - Figure 2: NM effect, all studies.
  - Figure 3: next stake, Studies 3–5.
  - Figure 4: Study 5 confidence, including across races.
  - Figure 5: attenuation.
  - Figure 6: learning.
  - Table 1: exclusions.
  - Table 2: NM − CL summary.
- Everything else is in the Supplementary Materials.

## References added (revised bib copy only)
- `bennett2024`, verified on Crossref and the abstract read.
- `rcore2026`.

# Unresolved statistical, methodological or theoretical concerns

1. **Missing information.** I did not invent any of these:
   - Prolific filters, demographics and payments, which must be checked against the exports;
   - the Study 5 stopping rule, which no document records;
   - Mike Aitken's funding;
   - Kate Champion's affiliation and ORCID;
   - the data/code repository link;
   - making AsPredicted #303750 public.
2. **Rater description.** The 2013 sheet does not support "majority vote, ties resolved by a fourth rater" for races 3, 20 and 31; race 16 is recorded inconsistently. The preregistered sensitivity analysis dropping race 16 has not been run.
3. **Payment / expected value.** The bonus cap equals the starting balance, which was not disclosed to participants. Betting could only lower the bonus, which may itself contribute to small stakes and lower confidence. This is worth a sentence in the Discussion if you agree.
4. **Learning analyses have little leverage.**
   - Near-miss frequency is fixed (30%), and prior exposure correlates strongly with race number.
   - "Since the last win" never exceeds 4 near misses.
   - Near misses always replace clear losses in the history contrasts.

   The null attenuation results are therefore weak evidence of absence.
5. **Study 5 interaction tests are underpowered.** For example, betting × NM on later confidence has BF01 = 2.6. The pooled interaction is confounded with study differences.
6. **PGSI imbalance in Study 5.**
   - The randomized groups differ: 3.0 vs 1.2 analyzed, and 2.9 vs 1.9 among all completed sessions.
   - PGSI is post-treatment, and excluded no-betting participants scored higher. This is either a treatment effect on the questionnaire, chance, or selection by exclusion.
   - Controlling for it does not weaken the confidence effect.
7. **Trial-level residuals** are bounded (0–100) with heavy tails. Primary tests use participant means; trial-level p-values near .05 deserve caution.
8. **Introduction not touched, as instructed.** It does not mention the fourth (learning) question; you may want a sentence there. Its last paragraph is still accurate.
9. **Results length.** The five study sections went from 1,165 to 769 words (−34%), and the new section adds 543 words. Most of the reduction in length comes from moving 16 floats to the supplement (40 → 35 pages in the manuscript PDF). Further cuts would mean dropping reported statistics.

# Revision 2 (after Omar's comments, 2026-11-29)

- **Learning analyses removed from the paper.** This covers:
  - the section "Confidence and the Psychological Effects of Repeated Near Misses";
  - Figure 6;
  - confidence across races (old Figure 4B);
  - the confidence–stake link.

  They remain in `analysis_report.html` and `output/`.
- **Kept from the new analyses:**
  - the third near miss vs clear loss stake test (Study 5);
  - the losses vs wins denominator analysis (points vs proportion, balance model);
  - the corrected expected-value description.
- **PGSI:** reported as collected but not analyzed because of heavy skew.
  - Per-study PGSI descriptives were removed.
  - The Study 2 PGSI × trajectory analysis and the Study 5 PGSI paragraph were removed, and the supplement's Section S6 was removed.
  - Table S1 (distribution) is kept.
- **Study 5 sample:** "The target was 60 participants per group." This replaces the power-analysis sentence and the stopping-rule TODO.
- **Prolific TODO removed.**
- **Discussion:** replaced by an outline with one main idea per paragraph, the evidence, and what each cited study showed:
  1. generality;
  2. persistence vs intensity;
  3. betting availability;
  4. cash-out, kept in detail;
  5. robustness line;
  6. conclusion.

  The severity paragraph was dropped.
- **Robustness:** the "all participants included" line moved from Data Quality to the Discussion.
- **Supplement:** now Sections S1–S5 (PGSI table, ratings, trajectory, stakes, sensitivity).
- **Length:** manuscript 30 pages, supplement 21.
- **Previous versions** are saved as `manuscript/parts/body_v1_before_trim.tex`, `abstract_v1.tex` and `supplementary_v1.tex`.
