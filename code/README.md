# code/

| File | Purpose |
|---|---|
| `scopus_ai_analysis.Rmd` | The full analysis and report |
| `validate_data.R` | Import and validation functions, shared by the Rmd and `run_all.R` |

## How to run

**Recommended:** from the project root, run

```bash
Rscript run_all.R
```

`run_all.R` passes absolute paths to the Rmd, writes the report to `results/`, and copies it to `docs/`.

**Rendering the Rmd directly** (Knit button, or `rmarkdown::render("code/scopus_ai_analysis.Rmd")`) also works. The default params are relative to `code/`. The HTML is then written next to the Rmd in `code/` (git-ignored), while the figures and table still go to `results/`. `docs/` is **not** updated.

## Report sections

| # | Section | What it does |
|---|---|---|
| setup | (hidden) | Loads packages, sources `validate_data.R`, and imports and validates all three CSVs. Stops immediately if anything is wrong |
| 1–2 | Introduction, Data Collection | Research question, Scopus query, data description (with the example-data wording) |
| 3 | Data Import | Prints the validated data |
| 4 | Data Validation | Lists the checks that passed, with summary counts |
| 5 | Descriptive Statistics | Total, mean, minimum and maximum annual publications |
| 6 | Table 1 | Articles and percent of total by subject area. Saved as `results/table1_subject_areas.csv` |
| 7 | Figure 1 | Annual trend line chart. Saved as `results/figure1_annual_trends.png` |
| 8 | Figure 2 | Top 10 subject areas bar chart. Saved as `results/figure2_top10_subject_areas.png` |
| 9 | Save Results | Writes the files above |
| 10–11 | Interpretation, Limitations | Text |
| 12 | Reproducibility Framework and Project Management | Text: the `data/` → `code/` → `results/` workflow, `run_all.R`, `renv.lock`, the README files, `PLAN.md`, and Git/GitHub |
| 13 | Session Information | `sessionInfo()` |

## Parameters (YAML `params`)

| Param | Default | Meaning |
|---|---|---|
| `year_file` | `../data/year_totals.csv` | Annual counts |
| `subject_file` | `../data/subject_totals.csv` | Subject-area counts |
| `info_file` | `../data/search_info.csv` | Search metadata and `data_status` |
| `functions_file` | `validate_data.R` | Validation functions |
| `output_dir` | `../results` | Where the figures and table are saved |
| `start_year`, `end_year` | `2020`, `2025` | Year range used in validation, axes and labels |
| `require_example` | `true` | Rejects any data not marked `EXAMPLE`. **Keep `true` in this repository** |

The title in the YAML header still says "2020–2025" as plain text. If the year params change, update the title by hand.

## Validation checks (`validate_data.R`)

`validate_all()` runs every check and stops at the first failure, with a message that names the file and the problem:

- The file exists; the column names match exactly (and in order); there is at least one data row; there are no empty cells.
- `search_info.csv`: `data_status`, `query` and `retrieved_on` are each present exactly once. `data_status` is exactly `EXAMPLE` or `REAL`, and must be `EXAMPLE` when `require_example = TRUE`. Example data must have `retrieved_on = not retrieved`. The query is not empty.
- `year_totals.csv`: four-digit years, no duplicates, exactly one row per year from `start_year` to `end_year`.
- Counts: positive whole numbers only (rejects `1,200`, `12.5`, `-3` and text).
- `subject_totals.csv`: unique names (ignoring case). Under `EXAMPLE`, the names must be placeholders `Example field <letter>`. No subject area may exceed the total number of articles.

## Figures

Figures use the `ragg` graphics device explicitly (`dev = "ragg_png"` and `ggsave(device = ragg::agg_png)`), so the PNGs don't depend on which devices happen to be installed.
