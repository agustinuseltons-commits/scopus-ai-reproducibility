# renv/

This folder belongs to [renv](https://rstudio.github.io/renv/), which manages the project's R package versions. The versions themselves are recorded in `renv.lock` in the project root.

| File | Purpose |
|---|---|
| `activate.R` | Activates the project library. It is run automatically by `.Rprofile` when R starts in the project root, and by `run_all.R` |
| `settings.json` | renv settings. `shiny` is listed in `ignored.packages` because renv assumes a parameterized R Markdown file needs it, but rendering this report does not |
| `.gitignore` | Keeps the package library and other local renv folders out of Git |
| `library/` | The installed packages. **Not versioned**; rebuild it with `renv::restore()` |

To install the recorded package versions, run `renv::restore()` from the project root. Do not edit the files in this folder by hand.
