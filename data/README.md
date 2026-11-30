# data/

> **⚠️ All files in this folder contain synthetic example data.**
> The counts and subject-area names are invented to demonstrate the workflow.
> They are **not** Scopus results. This repository never contains real Scopus data.

## Files

### `year_totals.csv`: annual publication counts

| Column | Type | Allowed values |
|---|---|---|
| `year` | integer | Four-digit year. Exactly one row for each year 2020–2025 |
| `documents` | integer | Positive whole number with no commas or decimals (synthetic count) |

Example values: 1,000 articles in 2020, rising by 200 a year to 2,000 in 2025 (total 9,000).

### `subject_totals.csv`: publication counts by subject area

| Column | Type | Allowed values |
|---|---|---|
| `subject_area` | text | Unique (ignoring case). Under `data_status = EXAMPLE`, it must be `Example field <capital letter>` |
| `documents` | integer | Positive whole number, not larger than the total of `year_totals.csv` |

Contains 12 placeholder subject areas, `Example field A` to `Example field L`. One article can belong to several subject areas, so the counts sum to more than the total.

### `search_info.csv`: search metadata (`field,value` pairs)

| `field` | Meaning | Value in this repository |
|---|---|---|
| `data_status` | `EXAMPLE` (synthetic) or `REAL`. **Only `EXAMPLE` is accepted here** | `EXAMPLE` |
| `query` | Scopus search string the study design is based on | `TITLE-ABS-KEY("artificial intelligence") AND PUBYEAR > 2019 AND PUBYEAR < 2026 AND DOCTYPE(ar)` |
| `retrieved_on` | Retrieval date. Must be `not retrieved` for example data | `not retrieved` |

The query documents the intended study design. It was **not** run to produce these numbers.

## How real data would be handled (outside this repository)

The study design calls for aggregate counts transcribed by hand from Scopus search result pages. Real data must:

- stay on the researcher's computer, in `data/raw/` or `data/private/`, both of which are git-ignored;
- never be committed, pushed or copied into `docs/`.

The code enforces this. `run_all.R` and the Rmd stop unless `data_status = EXAMPLE`. Example data must use placeholder subject-area names and have no retrieval date. And `.gitignore` excludes raw exports, screenshots (`*.png`, `*.jpg`) and spreadsheets (`*.xlsx`, `*.xls`) anywhere under `data/`.

## Validation

See `code/README.md` for the full list of checks. A run stops **before any outputs are deleted or created** if any check fails.
