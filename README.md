# Mapping Artificial Intelligence Research Across Scopus Subject Areas, 2020–2025

> **⚠️ Synthetic example data only.**
> Every number and subject-area name in this repository is **invented**. The data
> show how the workflow runs; they are **not Scopus results** and must not be cited
> or interpreted as findings. No real Scopus data is stored, processed or published
> here, and the code refuses to run on data that is not marked as example data.

PAF 573 Applied Econometrics, Final Project, Option 6: **Set Up a Reproducibility Framework**.
Author: Agustinus Elton Sesa.

## Research question

*Which Scopus subject areas have the highest number of publications related to
artificial intelligence?*

The analysis is descriptive. It uses one aggregate publication count per year
(2020–2025) and one per subject area, and it produces a summary table, a
subject-area table and two figures.

## Quick start

From the project root:

```r
# 1. Install the exact package versions recorded in renv.lock (first time only)
renv::restore()
```

```bash
# 2. Rebuild every output
Rscript run_all.R
```

Then open `results/scopus_ai_analysis.html`, or view the published report at
<https://agustinuseltons-commits.github.io/scopus-ai-reproducibility/>.

## Requirements

| Requirement | Version used | Notes |
|---|---|---|
| R | 4.5.1 | Recorded in `renv.lock` |
| R packages | see `renv.lock` (43 packages) | Direct dependencies: rmarkdown, knitr, ggplot2, scales, ragg. Managed by renv 1.1.7 |
| Pandoc | 3.10 | **Not managed by renv.** `run_all.R` uses pandoc from the PATH, or the copy bundled with RStudio if pandoc isn't on the PATH |

## Project structure

```
scopus-ai-reproducibility/
├── run_all.R            One-command pipeline: validate → render → check → publish to docs/
├── README.md            This file
├── PLAN.md              Reproducibility audit and improvement plan
├── renv.lock            Exact R and package versions
├── .Rprofile            Activates renv when R starts in this folder
├── renv/                renv activation script and settings (library is not versioned) → see renv/README.md
├── code/                Analysis code              → see code/README.md
├── data/                Synthetic example inputs   → see data/README.md
├── results/             Generated outputs          → see results/README.md
└── docs/                GitHub Pages site (copy of the report) → see docs/README.md
```

## What `run_all.R` does

1. Finds the project root from the script's own location, so it works from any working directory.
2. Activates renv and warns if the library does not match `renv.lock`.
3. Checks that the required packages are installed. It **never installs anything**.
4. Finds pandoc, falling back to the copy bundled with RStudio.
5. **Validates all inputs before touching any outputs** (see `data/README.md`). It only accepts `data_status = EXAMPLE`.
6. Deletes **only known generated files** from `results/` and `docs/`. README files and any other files are preserved.
7. Renders `code/scopus_ai_analysis.Rmd` into `results/`, keeping temporary files out of `code/`.
8. Checks that every expected output exists, is not empty, and that the report shows the example-data notice. Writes `results/session_info.txt`.
9. Copies the report to `docs/index.html`, **only for example data**.

## Synthetic-data policy

This repository is public-facing and contains **only synthetic data**. The policy is enforced in four places:

| Safeguard | Where |
|---|---|
| `data_status` must be exactly `EXAMPLE`; `REAL` is rejected | `code/validate_data.R`, used by both `run_all.R` and the Rmd |
| Example subject areas must be placeholders (`Example field A`, `B`, …), and `retrieved_on` must be `not retrieved` | `code/validate_data.R` |
| The report is copied to `docs/` (GitHub Pages) only for example data | `run_all.R` |
| Raw exports, screenshots and spreadsheets in `data/` are git-ignored (`data/raw/`, `data/private/`, `*.xlsx`, `*.png`, …) | `.gitignore` |

Every rendered page shows a bold notice that the data are invented, and every figure caption reads "Example data (not real Scopus results)".

## Reproducibility test results

All tests below were **actually run** on 2026-11-30. Platform: macOS 26.6.2 (Apple silicon), R 4.5.1, pandoc 3.10 (bundled with RStudio).

| # | Test | How it was run | Result |
|---|---|---|---|
| 1 | Full pipeline in the project | `Rscript run_all.R` from the project root, renv active | ✅ Passed: exit code 0, all 5 result files and `docs/index.html` created, renv "consistent state" |
| 2 | Pipeline started from another folder | `Rscript /path/to/run_all.R` from a different directory | ✅ Passed: exit code 0, renv activated by the script |
| 3 | Direct render (like the Knit button) | `rmarkdown::render("code/scopus_ai_analysis.Rmd")` | ✅ Passed: HTML written to `code/` (git-ignored), figures and table to `results/` |
| 4 | Cleanup keeps unrelated files | Added `results/unrelated_note.txt`, then ran the pipeline | ✅ Passed: file preserved, only known outputs replaced (test file removed afterwards) |
| 5 | `docs/` matches the report | `cmp results/scopus_ai_analysis.html docs/index.html` | ✅ Passed: byte-identical |
| 6 | Clean environment | Fresh copy without `renv/library/`, `results/*`, `docs/index.html`; `renv::load(); renv::restore()`; `Rscript run_all.R` | ✅ Passed: all 43 packages restored, all outputs regenerated. The HTML, both PNGs and the CSV are **byte-identical** to the originals |
| 7 | Negative tests (11 cases) | `run_all.R` on deliberately broken copies of the data | ✅ Passed: all 11 stopped with exit code 1 and a specific message, and existing outputs were left untouched (see below) |

Negative test cases. Each produced the error message shown, abbreviated:

| Broken input | Message |
|---|---|
| `year_totals.csv` deleted | Required file not found |
| Column renamed `documents` → `Documents` | expected columns [year, documents] … found [year, Documents] |
| `data_status = example` (lower case) | must be exactly one of EXAMPLE or REAL |
| `data_status = REAL` | synthetic-data-only project and only accepts data_status = EXAMPLE |
| Count written as `"1,200"` | must contain positive whole numbers without commas or decimals |
| Year 2023 removed | Missing: 2023 |
| Duplicate subject (`example field a`) | duplicated subject area(s) |
| Subject renamed to `Computer Science` | every subject area must be a placeholder named 'Example field <letter>' |
| Subject count 9,500 > total 9,000 | cannot have more articles than the total |
| `retrieved_on = 2026-11-01` with EXAMPLE | A retrieval date suggests real data |
| Empty count cell | missing value(s) on line(s) 4 |

**Test limitations (stated honestly):**
- All tests ran on **one machine**. The clean-environment test used a fresh copy of the project, not a different computer or operating system.
- During the clean-environment test, package downloads were deliberately **blocked**, so `renv::restore()` restored packages from the local renv cache. On a new computer, `renv::restore()` downloads the packages from CRAN instead, and the first start also downloads renv itself. That online path has **not** been tested.
- Pandoc is outside renv. Another pandoc version could change the HTML slightly.
- The report shows the render date, so HTML files rendered on different days will differ in that line.

## Status

| Item | Status |
|---|---|
| Hardened validation, `run_all.R`, READMEs, `renv.lock`, `docs/`, `.gitignore` | Done |
| Git repository and GitHub remote | Done: <https://github.com/agustinuseltons-commits/scopus-ai-reproducibility> (branch `main`) |
| GitHub Pages enabled | Done: <https://agustinuseltons-commits.github.io/scopus-ai-reproducibility/> (deployed from `main` / `/docs`) |
| License | Not chosen yet |
