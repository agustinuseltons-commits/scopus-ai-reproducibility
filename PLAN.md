# Reproducibility Audit and Improvement Plan

**Project:** Mapping Artificial Intelligence Research Across Scopus Subject Areas, 2020–2025
**Course:** PAF 573 Applied Econometrics, Final Project, Option 6 (Set Up a Reproducibility Framework)
**Audit date:** 2026-11-30
**Data used for this audit:** synthetic example data only (`data_status = EXAMPLE`). No real Scopus data was accessed or copied.

> **Implementation status (updated 2026-12-02):** All eight steps are implemented.
>
> - Steps 1–6 were implemented on 2026-11-30.
> - Step 7 (clean-environment test) was run on this machine with package downloads blocked; see "Reproducibility test results" in `README.md`. The online `renv::restore()` path on a different computer has still not been tested.
> - Step 8 (Git/GitHub) is complete. The repository was initialized, committed and pushed to GitHub (`agustinuseltons-commits/scopus-ai-reproducibility`, branch `main`), and GitHub Pages is deployed from `main` / `docs`: <https://agustinuseltons-commits.github.io/scopus-ai-reproducibility/>.
> - On 2026-12-02, a "Reproducibility Framework and Project Management" section was added to the report (and therefore to the website), and short READMEs were added to `docs/` and `renv/`.
>
> The sections below are the original audit and plan, kept as written. Statements such as "not a Git repository yet" or "none of these steps has been implemented yet" describe the project **at the time of the audit**, not its current state. The deliverables checklist in Section 6 has been ticked to show the current state.
>
> Differences from the plan: (1) validation lives in `code/validate_data.R`, shared by the Rmd and `run_all.R`; (2) the repository is stricter than planned and accepts **only** `data_status = EXAMPLE`; (3) `ragg` was added as an explicit graphics device so the figures are identical across environments; (4) `shiny` is listed in renv's `ignored.packages`, because renv assumes any parameterized Rmd needs it but rendering does not.

---

## 1. Project state at the time of the audit

```
scopus-ai-reproducibility/
├── .DS_Store                      macOS metadata (should not be versioned)
├── .gitignore
├── code/
│   └── scopus_ai_analysis.Rmd     the full analysis (import → validate → tables → figures → save)
├── data/
│   ├── search_info.csv            3 rows: data_status, query, retrieved_on
│   ├── subject_totals.csv         12 synthetic subject areas ("Example field A" … "L")
│   └── year_totals.csv            6 synthetic annual totals, 2020–2025 (sum = 9,000)
└── results/                       empty before this audit
```

The folder is **not** a Git repository yet. It has no README, no dependency lockfile, no orchestration script and no `docs/` folder.

## 2. Test run

| Item | Result |
|---|---|
| R version | 4.5.1 (2025-06-13), macOS arm64 |
| Packages found (already installed, nothing new installed) | rmarkdown 2.30, knitr 1.51, ggplot2 4.0.2, scales 1.4.0, renv 1.1.7 |
| Pandoc | **Not on the system PATH.** The render only worked after pointing `RSTUDIO_PANDOC` at the copy bundled with RStudio (pandoc 3.10) |
| Command used | `rmarkdown::render("code/scopus_ai_analysis.Rmd", output_dir = "results")`, run from the project root |
| Outcome | Rendered with no errors. Every `stopifnot()` validation check passed |

Files produced in `results/`:

| File | Description |
|---|---|
| `scopus_ai_analysis.html` | Rendered report (self-contained, about 1.4 MB) |
| `figure1_annual_trends.png` | Annual trend line chart, 300 dpi |
| `figure2_top10_subject_areas.png` | Top 10 subject areas bar chart, 300 dpi |
| `table1_subject_areas.csv` | 12 subject areas with counts and percent of the 9,000 articles |

The report correctly shows the "this version uses example data" notice, and both figure captions say "Example data (not real Scopus results)".

## 3. Audit findings

Severity levels: **High** means the workflow fails or cannot be reproduced by someone else. **Medium** means it works but is fragile or unclear. **Low** is cleanup.

### 3.1 File paths

| # | Finding | Severity |
|---|---|---|
| P1 | There are no absolute paths and no `setwd()` calls. Good. | ✓ |
| P2 | The data paths are YAML params relative to the Rmd's own folder (`../data/...`). They work with the Knit button and with `rmarkdown::render()` defaults. They break if `knit_root_dir` is changed, or if chunks are run interactively from the console while the working directory is the project root (the usual case in an RStudio Project). | Medium |
| P3 | By default `rmarkdown::render()` writes the HTML next to the Rmd, in `code/`. The figures and table go to `results/` (through `params$output_dir`). Without an explicit `output_dir`, the outputs end up in two places. | Medium |
| P4 | The missing-file check (Section 3 of the Rmd) runs only **after** `search_info.csv` has already been read in the `setup` chunk. If that file is missing, the user gets a raw `read.csv` error instead of the helpful message. | Low |

### 3.2 Software and dependencies

| # | Finding | Severity |
|---|---|---|
| D1 | No package versions are recorded (no `renv.lock`, no `DESCRIPTION`). Someone else cannot rebuild the same environment. | High |
| D2 | Pandoc is a hidden system dependency. Running `Rscript` from a terminal fails unless pandoc is on the PATH or `RSTUDIO_PANDOC` is set. This is not documented anywhere. | High |
| D3 | `scales` is used (`scales::comma`) but not loaded or declared. It arrives as a ggplot2 dependency, so it works, but it is an implicit dependency. `rmarkdown` is required to render but is not mentioned anywhere. | Medium |
| D4 | `linewidth =` requires ggplot2 ≥ 3.4.0. Older installations would fail with a confusing error. A lockfile solves this. | Medium |
| D5 | `sessionInfo()` at the end of the report is good practice and should stay. | ✓ |

### 3.3 Data validation

The validation chunk is a strength: it checks year coverage, missing values, positive counts, duplicate subject areas, and subject counts ≤ total. Gaps:

| # | Finding | Severity |
|---|---|---|
| V1 | Column names are never checked. A renamed column (for example `Documents`) gives `NULL` columns and errors far from the cause. | Medium |
| V2 | `stopifnot()` messages are cryptic (for example `identical(years$year, 2020:2025) is not TRUE`). Custom messages would tell the user what to fix. | Medium |
| V3 | Counts are not checked to be whole numbers. A typo such as `1,200` in a manually transcribed file becomes `NA` under `as.numeric()`. That is caught by `anyNA()`, but the warning that would explain it is hidden by `warning = FALSE`. | Medium |
| V4 | `data_status` is not checked to be one of an allowed set (`EXAMPLE`, `REAL`). A typo such as `example` silently switches the report to "real data" wording and captions. Because the project needs a strict example/real separation, this is the most important validation gap. | High |
| V5 | The year range 2020–2025 is hard-coded in at least six places (validation, axis breaks, titles, subtitles). | Low |
| V6 | `search_info.csv` is read twice (`info` in `setup`, `search_info` in import). | Low |
| V7 | Dead code: `has_subject <- TRUE` is always true, and the `!is.null(subjects)` branch can never be skipped. `table1` is created inside an `if` block but used unconditionally by Figure 2. | Low |

### 3.4 Documentation

| # | Finding | Severity |
|---|---|---|
| R1 | There is no README anywhere. Nothing explains the purpose, how to run the analysis, the software needed, or what each folder contains. | High |
| R2 | No data dictionary: the column definitions, units and source of each CSV are not described. | Medium |
| R3 | Nothing documents the example-vs-real data policy (real exports stay in the git-ignored `data/raw/`, and only synthetic data is committed). This policy lives only in a `.gitignore` comment. | Medium |
| R4 | The `date:` in the YAML header is hard-coded (`2026-11-29`). It will not reflect when the report was actually rendered. | Low |
| R5 | No license or citation information for the code. | Low |

### 3.5 Output generation

| # | Finding | Severity |
|---|---|---|
| O1 | There is no single command that rebuilds every output. The user must know to call `render()` with the right `output_dir`. | High |
| O2 | `results/` is not cleared before a run, so stale files from older runs can survive. | Medium |
| O3 | `message = FALSE, warning = FALSE` globally hide problems during development. | Low |
| O4 | The analysis is deterministic (no randomness), so no seed is needed. | ✓ |

### 3.6 Version control and data safety

| # | Finding | Severity |
|---|---|---|
| G1 | Not a Git repository, and there is no remote. | High |
| G2 | `.gitignore` already excludes `data/raw/`, `.Rhistory`, `.RData` and `.Rproj.user/`. Good. It does **not** exclude `.DS_Store`, `renv/library/` or the `*.html` intermediate files that knitr leaves in `code/`. | Medium |
| G3 | Nothing technically stops real Scopus data from being put in `data/*.csv` and then committed or published. | Medium |

---

## 4. Improvement plan

The steps are listed in the order they should be carried out. Each step ends with acceptance criteria. **None of these steps has been implemented yet.**

### Step 1. Fix small issues in the Rmd (before building around it)

- Move the file-existence check into `setup`, before any `read.csv()` (P4).
- Add a column-name check for each CSV and give every `stopifnot()` a clear message, using `stopifnot("year_totals.csv must contain years 2020–2025" = ...)` (V1, V2).
- Validate `data_status %in% c("EXAMPLE", "REAL")` and stop on anything else (V4).
- Check that counts are whole numbers (V3).
- Define `start_year` and `end_year` once and reuse them everywhere (V5).
- Read `search_info.csv` once, and remove the dead `has_subject` and `is.null` logic (V6, V7).
- Add `library(scales)`, or keep `scales::` and declare scales in renv (D3).
- Use `date: "`r Sys.Date()`"` (R4).
- Keep the relative params, but let `run_all.R` override them with absolute paths (P2).

*Acceptance:* the report still renders with the example data. Deliberately breaking each CSV (renamed column, missing year, `data_status = example`) produces a clear, specific error.

### Step 2. Create `run_all.R`, a single orchestration script

Place it in the project root. One command reproduces everything: `Rscript run_all.R`.

Planned structure:

1. **Locate the project root.** Use the script's own location (or `here::here()` if `here` is added). Stop if `code/scopus_ai_analysis.Rmd` is not found.
2. **Activate renv** if `renv/activate.R` exists, and call `renv::status()` to warn if the library differs from `renv.lock`.
3. **Check dependencies:** stop with a clear message if `rmarkdown`, `knitr`, `ggplot2` or `scales` are missing. Do not auto-install.
4. **Find pandoc:** if `rmarkdown::pandoc_available()` is FALSE, try RStudio's bundled pandoc, then fail with install instructions (D2).
5. **Check inputs:** confirm the three CSVs exist and print `data_status`.
6. **Clear old outputs:** remove generated files from `results/` (keep `results/README.md`) (O2).
7. **Render:** `rmarkdown::render(rmd, output_dir = results_dir, params = list(year_file = ..., subject_file = ..., info_file = ..., output_dir = results_dir), envir = new.env(), knit_root_dir = code_dir)`.
8. **Check outputs:** confirm that the HTML, the two PNGs and the CSV exist and are not empty.
9. **Update docs:** copy the HTML to `docs/index.html`, **only if** `data_status == "EXAMPLE"` (G3). This guard keeps real data off GitHub Pages.
10. **Write a log:** save `sessionInfo()` to `results/session_info.txt` and print a summary of the files created.

*Acceptance:* `Rscript run_all.R` from a terminal in the project root regenerates every output with no manual steps, and it fails early with a readable message when anything is missing.

### Step 3. Create README files

| File | Contents |
|---|---|
| `README.md` (root) | Project title and research question; a prominent **example-data notice**; folder structure; requirements (R ≥ 4.5, pandoc, renv); quick start (`renv::restore()`, then `Rscript run_all.R`); how to swap in real data locally (`data/raw/`, `data_status = REAL`) and why real data is never committed; link to the GitHub Pages report; how to cite; license |
| `code/README.md` | What the Rmd does, section by section; its params and defaults; how to render it alone versus through `run_all.R`; a list of the validation checks |
| `data/README.md` | Data dictionary for each CSV (column, type, unit, allowed values); statement that every value is synthetic; how the real data were or would be collected (Scopus query, transcription, cross-check); the `data/raw/` policy |
| `results/README.md` | List of every generated file and the Rmd section that creates it; statement that the outputs are regenerated by `run_all.R` and should not be edited by hand |

*Acceptance:* someone new to the project can go from cloning the repository to a rendered report using only the root README.

### Step 4. Manage dependencies with `renv` (requires your permission)

renv 1.1.7 is already installed, so `renv::init()` would not install renv itself. It could still download or copy packages into a project library, so **this step will be done only after you approve it.**

1. `renv::init(bare = TRUE)` to create `renv/`, `.Rprofile` and `renv/activate.R`.
2. `renv::install(c("rmarkdown", "knitr", "ggplot2", "scales"))`, or `renv::hydrate()` to copy the versions already installed instead of downloading them.
3. Render once inside renv to confirm nothing is missing.
4. `renv::snapshot()` to write `renv.lock`, which records R 4.5.1 and the exact package versions.
5. Commit `renv.lock`, `.Rprofile`, `renv/activate.R` and `renv/settings.json`. Let `renv/.gitignore` exclude `renv/library/`.
6. Document pandoc separately in the README, because renv does not manage system tools.

*Acceptance:* `renv::status()` reports that the project is in a consistent state, and `renv.lock` lists every package the Rmd uses.

### Step 5. Create `docs/` for GitHub Pages

- `docs/index.html`: a copy of the rendered report, created by `run_all.R` only for example data.
- `docs/.nojekyll`: an empty file so GitHub serves the HTML as it is.
- Optionally, `docs/figure1_annual_trends.png` and `docs/figure2_top10_subject_areas.png` for linking from the README.
- On GitHub: Settings → Pages → *Deploy from branch* → `main` / `docs`.

*Acceptance:* `docs/index.html` opens in a browser, shows the example-data notice, and is byte-identical to `results/scopus_ai_analysis.html`.

### Step 6. Update `.gitignore`

Add `.DS_Store`, `renv/library/`, `renv/staging/`, `code/*.html`, `code/*_files/` and `code/*_cache/`. Keep `data/raw/` and add a broad guard such as `data/**/*scopus*export*`. Decide whether `results/` outputs are committed. Recommendation: commit them, so graders can see them without running anything. They are small and synthetic.

### Step 7. Test the full workflow from a clean environment

1. Copy the project to a temporary folder, without `renv/library/`, `results/*` or `docs/index.html`, or clone it from GitHub once Step 8 is done.
2. Start R with `R --vanilla` in that folder, then run `renv::restore()`. **This downloads packages, so it needs your permission.**
3. In a new terminal, run `Rscript run_all.R`.
4. Check that every expected output exists, and compare `table1_subject_areas.csv` with the committed version (`tools::md5sum()` or `diff`). PNGs and HTML may differ slightly at the byte level, because of embedded timestamps or font rendering. Compare those visually.
5. Negative tests: delete one CSV, rename one column, and set `data_status` to an invalid value. Each should stop with a clear error.
6. Record the test date, R version, OS and results in a "Reproducibility check" section of the root README.

*Acceptance:* a fresh copy reproduces the outputs with only `renv::restore()` and `Rscript run_all.R`.

### Step 8. Initialize Git and connect to GitHub (requires your permission)

1. `git init -b main` in the project root.
2. Review `git status` to confirm that no `.DS_Store`, `data/raw/` or renv library files are staged.
3. First commit: the code, synthetic data, READMEs, `run_all.R`, `renv.lock`, `PLAN.md`, results and docs.
4. Create an empty GitHub repository (for example `scopus-ai-reproducibility`). You choose public or private. GitHub Pages on a free account needs a public repository.
5. `git remote add origin <your-repo-url>`, then `git push -u origin main`.
6. Enable GitHub Pages from `/docs` and add the Pages URL to the README.

*Acceptance:* the repository on GitHub contains only synthetic data, and the Pages site shows the report.

---

## 5. Summary of permissions needed before implementation

| Action | Why permission is needed |
|---|---|
| `renv::init()` / `renv::install()` / `renv::hydrate()` / `renv::restore()` | Creates a project library and may download packages |
| Installing pandoc system-wide (optional) | System software installation. Using RStudio's bundled copy avoids this |
| `git init`, commit and push | Creates version history and publishes to GitHub |
| Enabling GitHub Pages | Makes the report publicly visible |

## 6. Deliverables checklist (target end state)

- [x] `run_all.R`
- [x] `README.md`, `code/README.md`, `data/README.md`, `results/README.md`
- [x] `renv.lock`, `renv/`, `.Rprofile`
- [x] `docs/index.html`, `docs/.nojekyll`
- [x] Updated `.gitignore`
- [x] Hardened validation in `code/scopus_ai_analysis.Rmd`
- [x] Clean-environment test recorded in the README
- [x] Git repository on GitHub, with Pages enabled

*Checklist status as of 2026-12-02. The clean-environment test was run on one machine only (see the test limitations in `README.md`).*
