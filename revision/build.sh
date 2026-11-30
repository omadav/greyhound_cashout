#!/usr/bin/env bash
# Rebuilds every revision output from the raw data, then the revised manuscript and supplement.
# Run from the project root: bash revision/build.sh
set -euo pipefail
Rscript revision/R/01_build_dataset.R > /dev/null
for s in primary lenient; do
  Rscript revision/R/02_confidence_learning.R $s > /dev/null 2>&1
  Rscript revision/R/03_stakes.R $s > /dev/null 2>&1
  Rscript revision/R/04_pgsi.R $s > /dev/null 2>&1
  Rscript revision/R/06_confidence_attenuation_link.R $s > /dev/null 2>&1
done
Rscript revision/R/05_sensitivity.R > /dev/null 2>&1
Rscript revision/R/09_trajectory_s5_groups.R > /dev/null 2>&1
Rscript revision/R/07_figures.R > /dev/null 2>&1
Rscript revision/R/08_numbers.R > /dev/null 2>&1
Rscript revision/R/10_supp_tables.R > /dev/null 2>&1
cp revision/figures/fig*.pdf revision/manuscript/figures/
Rscript -e 'rmarkdown::render("revision/analysis_report.Rmd", quiet = TRUE)' > /dev/null 2>&1
python3 revision/assemble.py
cd revision/manuscript
for f in manuscript_revised supplementary; do latexmk -pdf -interaction=nonstopmode $f.tex > /dev/null 2>&1 || true; done
echo "built"
