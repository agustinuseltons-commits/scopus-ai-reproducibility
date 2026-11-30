# ============================================================
# run_all.R
# Rebuilds every output of the project with one command:
#
#     Rscript run_all.R
#
# Run it from the project root (the folder that contains this file).
#
# This is a SYNTHETIC-DATA-ONLY repository. The script refuses to run
# unless data/search_info.csv says data_status = EXAMPLE, and it only
# copies the report to docs/ (GitHub Pages) for example data.
#
# The script never installs or downloads packages. If something is
# missing it stops and tells you what to do.
# ============================================================

msg <- function(...) cat("[run_all]", ..., "\n")
abort <- function(...) stop("\n[run_all] ", ..., call. = FALSE)

# ------------------------------------------------------------
# 1. Locate the project root
# ------------------------------------------------------------
find_script_dir <- function() {
  file_arg <- grep("^--file=", commandArgs(trailingOnly = FALSE), value = TRUE)
  if (length(file_arg) == 1) {
    return(dirname(normalizePath(sub("^--file=", "", file_arg))))
  }
  # When run with source("run_all.R")
  for (i in rev(seq_len(sys.nframe()))) {
    of <- sys.frame(i)$ofile
    if (!is.null(of)) return(dirname(normalizePath(of)))
  }
  getwd()
}

root <- find_script_dir()
rmd_file <- file.path(root, "code", "scopus_ai_analysis.Rmd")
if (!file.exists(rmd_file)) {
  abort("Could not find code/scopus_ai_analysis.Rmd next to run_all.R.\n",
        "Looked in: ", root)
}

code_dir    <- file.path(root, "code")
data_dir    <- file.path(root, "data")
results_dir <- file.path(root, "results")
docs_dir    <- file.path(root, "docs")

old_wd <- setwd(root)
on.exit(setwd(old_wd), add = TRUE)
msg("Project root:", root)

# ------------------------------------------------------------
# 2. Activate renv (if the project uses it)
# ------------------------------------------------------------
if (file.exists(file.path(root, "renv", "activate.R"))) {
  if (!identical(normalizePath(Sys.getenv("RENV_PROJECT"), mustWork = FALSE),
                 normalizePath(root))) {
    source(file.path(root, "renv", "activate.R"))
  }
  msg("renv project library:", .libPaths()[1])
  status <- tryCatch(renv::status(), error = function(e) NULL)
  if (is.list(status) && isFALSE(status$synchronized)) {
    msg("WARNING: the project library does not match renv.lock.",
        "Run renv::restore() to fix this.")
  }
} else {
  msg("renv not set up; using the default R library.")
}

# ------------------------------------------------------------
# 3. Check required packages (never installs anything)
# ------------------------------------------------------------
required_pkgs <- c("rmarkdown", "knitr", "ggplot2", "scales", "ragg")
missing_pkgs <- required_pkgs[!vapply(required_pkgs, requireNamespace,
                                      logical(1), quietly = TRUE)]
if (length(missing_pkgs) > 0) {
  abort("Missing R package(s): ", paste(missing_pkgs, collapse = ", "), ".\n",
        "Run renv::restore() in the project root to install the recorded ",
        "versions.")
}
msg("R", as.character(getRversion()), "| packages:",
    paste0(required_pkgs, " ",
           vapply(required_pkgs, function(p) as.character(packageVersion(p)),
                  character(1)), collapse = ", "))

# ------------------------------------------------------------
# 4. Find pandoc (falls back to the copy bundled with RStudio)
# ------------------------------------------------------------
if (!rmarkdown::pandoc_available()) {
  arch <- if (R.version$arch %in% c("aarch64", "arm64")) "aarch64" else "x86_64"
  candidates <- c(
    # macOS, current RStudio (pandoc ships inside Quarto)
    file.path("/Applications/RStudio.app/Contents/Resources/app/quarto/bin/tools", arch),
    "/Applications/RStudio.app/Contents/Resources/app/quarto/bin/tools",
    # macOS, older RStudio
    "/Applications/RStudio.app/Contents/MacOS/quarto/bin/tools",
    "/Applications/RStudio.app/Contents/MacOS/pandoc",
    # Linux
    "/usr/lib/rstudio/resources/app/quarto/bin/tools",
    "/usr/lib/rstudio/bin/quarto/bin/tools",
    # Windows
    "C:/Program Files/RStudio/resources/app/quarto/bin/tools",
    "C:/Program Files/RStudio/bin/quarto/bin/tools"
  )
  for (dir in candidates) {
    exe <- file.path(dir, if (.Platform$OS.type == "windows") "pandoc.exe" else "pandoc")
    if (file.exists(exe)) {
      Sys.setenv(RSTUDIO_PANDOC = dir)
      break
    }
  }
  if (!rmarkdown::pandoc_available()) {
    abort("Pandoc was not found. Install RStudio (which bundles pandoc) or ",
          "install pandoc from https://pandoc.org/installing.html, ",
          "or set the RSTUDIO_PANDOC environment variable to its folder.")
  }
  msg("Using pandoc bundled with RStudio:", Sys.getenv("RSTUDIO_PANDOC"))
}
msg("Pandoc version:", as.character(rmarkdown::pandoc_version()))

# ------------------------------------------------------------
# 5. Validate inputs BEFORE touching any outputs
# ------------------------------------------------------------
start_year <- 2020L
end_year   <- 2025L
inputs <- list(
  year_file    = file.path(data_dir, "year_totals.csv"),
  subject_file = file.path(data_dir, "subject_totals.csv"),
  info_file    = file.path(data_dir, "search_info.csv")
)
functions_file <- file.path(code_dir, "validate_data.R")

validation_env <- new.env()
sys.source(functions_file, envir = validation_env)
validated <- validation_env$validate_all(
  year_file       = inputs$year_file,
  subject_file    = inputs$subject_file,
  info_file       = inputs$info_file,
  start_year      = start_year,
  end_year        = end_year,
  require_example = TRUE   # synthetic-data-only repository
)
msg("Input validation passed. data_status =", validated$info$data_status,
    "| years:", nrow(validated$years),
    "| subject areas:", nrow(validated$subjects),
    "| total articles:", validated$total_articles)

# ------------------------------------------------------------
# 6. Remove previously generated outputs (known files only)
# ------------------------------------------------------------
generated_results <- c(
  "scopus_ai_analysis.html",
  "figure1_annual_trends.png",
  "figure2_top10_subject_areas.png",
  "table1_subject_areas.csv",
  "session_info.txt"
)
generated_docs <- c("index.html")

remove_known <- function(dir, files) {
  paths <- file.path(dir, files)
  existing <- paths[file.exists(paths)]
  if (length(existing) > 0) {
    file.remove(existing)
    msg("Removed old output:", paste(basename(existing), collapse = ", "),
        "from", basename(dir), "/")
  }
}
dir.create(results_dir, showWarnings = FALSE)
remove_known(results_dir, generated_results)
remove_known(docs_dir, generated_docs)

# ------------------------------------------------------------
# 7. Render the report
# ------------------------------------------------------------
msg("Rendering", basename(rmd_file), "...")
build_dir <- tempfile("render_")
dir.create(build_dir)

rmarkdown::render(
  input             = rmd_file,
  output_dir        = results_dir,
  intermediates_dir = build_dir,     # keeps code/ free of temporary files
  knit_root_dir     = code_dir,
  params = list(
    year_file       = inputs$year_file,
    subject_file    = inputs$subject_file,
    info_file       = inputs$info_file,
    functions_file  = functions_file,
    output_dir      = results_dir,
    start_year      = start_year,
    end_year        = end_year,
    require_example = TRUE
  ),
  envir = new.env(),
  quiet = TRUE
)
unlink(build_dir, recursive = TRUE)

# ------------------------------------------------------------
# 8. Check that every expected output exists and is not empty
# ------------------------------------------------------------
writeLines(capture.output(sessionInfo()),
           file.path(results_dir, "session_info.txt"))

expected <- file.path(results_dir, generated_results)
sizes <- file.size(expected)
bad <- expected[is.na(sizes) | sizes == 0]
if (length(bad) > 0) {
  abort("Expected output(s) missing or empty: ",
        paste(basename(bad), collapse = ", "))
}

html_file <- file.path(results_dir, "scopus_ai_analysis.html")
html_text <- paste(readLines(html_file, warn = FALSE), collapse = "\n")
if (!grepl("this version uses example data", html_text, fixed = TRUE)) {
  abort("The rendered report does not contain the example-data notice.")
}

# ------------------------------------------------------------
# 9. Publish to docs/ for GitHub Pages (example data only)
# ------------------------------------------------------------
if (isTRUE(validated$info$is_example)) {
  dir.create(docs_dir, showWarnings = FALSE)
  file.copy(html_file, file.path(docs_dir, "index.html"), overwrite = TRUE)
  nojekyll <- file.path(docs_dir, ".nojekyll")
  if (!file.exists(nojekyll)) file.create(nojekyll)
  msg("Copied report to docs/index.html")
} else {
  msg("docs/ NOT updated: only example data may be published.")
}

# ------------------------------------------------------------
# 10. Summary
# ------------------------------------------------------------
msg("Done. Outputs:")
info <- file.info(c(expected, file.path(docs_dir, "index.html")))
for (f in rownames(info)) {
  cat(sprintf("    %-45s %10s bytes\n",
              sub(paste0(root, "/"), "", f, fixed = TRUE),
              format(info[f, "size"], big.mark = ",")))
}
