# ============================================================
# validate_data.R
# Import and validation functions for the synthetic example data.
#
# Used by:
#   - code/scopus_ai_analysis.Rmd  (sourced in the setup chunk)
#   - run_all.R                    (pre-render check)
#
# This repository is a SYNTHETIC-DATA-ONLY project. These functions
# refuse to run on data that is not explicitly marked as example data,
# unless require_example = FALSE is set on purpose for local, private
# use (never in the public repository).
# ============================================================

# Stop with a message that names the file and explains what to fix.
fail <- function(file, ...) {
  stop("\n[data validation] ", basename(file), ": ", ..., call. = FALSE)
}

# Read a CSV as character columns and check its column names exactly.
read_checked_csv <- function(path, required_cols) {
  if (!file.exists(path)) {
    stop("\n[data validation] Required file not found: ", path,
         "\nCurrent working directory: ", getwd(), call. = FALSE)
  }

  df <- read.csv(path, stringsAsFactors = FALSE, colClasses = "character",
                 strip.white = TRUE, na.strings = c("", "NA"))

  if (!identical(names(df), required_cols)) {
    fail(path, "expected columns [", paste(required_cols, collapse = ", "),
         "] in this order, found [", paste(names(df), collapse = ", "), "].")
  }
  if (nrow(df) == 0) fail(path, "file has a header but no data rows.")
  if (anyNA(df)) {
    bad <- which(!stats::complete.cases(df)) + 1  # +1 for the header line
    fail(path, "missing value(s) on line(s) ", paste(bad, collapse = ", "), ".")
  }
  df
}

# Convert a character vector of counts to integers, rejecting anything
# that is not a positive whole number (e.g. "1,200", "12.5", "-3", "abc").
parse_counts <- function(x, path, column) {
  ok <- grepl("^[0-9]+$", x)
  if (!all(ok)) {
    fail(path, "column '", column, "' must contain positive whole numbers ",
         "without commas or decimals. Invalid value(s): ",
         paste(shQuote(x[!ok]), collapse = ", "), ".")
  }
  out <- as.numeric(x)
  if (any(out <= 0)) {
    fail(path, "column '", column, "' must be greater than zero. Found: ",
         paste(x[out <= 0], collapse = ", "), ".")
  }
  out
}

# ------------------------------------------------------------
# search_info.csv
# ------------------------------------------------------------
validate_search_info <- function(path, require_example = TRUE) {
  info <- read_checked_csv(path, c("field", "value"))

  required_fields <- c("data_status", "query", "retrieved_on")
  missing_fields <- setdiff(required_fields, info$field)
  if (length(missing_fields) > 0) {
    fail(path, "missing required field(s): ",
         paste(missing_fields, collapse = ", "), ".")
  }
  if (anyDuplicated(info$field)) {
    fail(path, "duplicated field(s): ",
         paste(unique(info$field[duplicated(info$field)]), collapse = ", "), ".")
  }

  get <- function(f) info$value[info$field == f]
  status <- get("data_status")

  allowed_status <- c("EXAMPLE", "REAL")
  if (!status %in% allowed_status) {
    fail(path, "data_status must be exactly one of ",
         paste(allowed_status, collapse = " or "), " (upper case). Found: ",
         shQuote(status), ".")
  }
  if (isTRUE(require_example) && status != "EXAMPLE") {
    fail(path, "data_status is ", shQuote(status), ". This repository is a ",
         "synthetic-data-only project and only accepts data_status = EXAMPLE.")
  }
  if (status == "EXAMPLE" && get("retrieved_on") != "not retrieved") {
    fail(path, "example data must have retrieved_on = 'not retrieved'. Found: ",
         shQuote(get("retrieved_on")), ". A retrieval date suggests real data.")
  }
  if (!nzchar(get("query"))) fail(path, "query must not be empty.")

  list(
    table        = info,
    data_status  = status,
    is_example   = identical(status, "EXAMPLE"),
    query        = get("query"),
    retrieved_on = get("retrieved_on")
  )
}

# ------------------------------------------------------------
# year_totals.csv
# ------------------------------------------------------------
validate_years <- function(path, start_year, end_year) {
  raw <- read_checked_csv(path, c("year", "documents"))

  if (!all(grepl("^[0-9]{4}$", raw$year))) {
    fail(path, "column 'year' must contain four-digit years. Invalid value(s): ",
         paste(shQuote(raw$year[!grepl("^[0-9]{4}$", raw$year)]),
               collapse = ", "), ".")
  }
  years <- data.frame(
    year      = as.integer(raw$year),
    documents = parse_counts(raw$documents, path, "documents")
  )
  if (anyDuplicated(years$year)) {
    fail(path, "duplicated year(s): ",
         paste(unique(years$year[duplicated(years$year)]), collapse = ", "), ".")
  }

  expected <- start_year:end_year
  missing_years <- setdiff(expected, years$year)
  extra_years <- setdiff(years$year, expected)
  if (length(missing_years) > 0 || length(extra_years) > 0) {
    fail(path, "must contain exactly one row for each year ", start_year, "-",
         end_year, ".",
         if (length(missing_years)) paste0(" Missing: ",
                                           paste(missing_years, collapse = ", "), "."),
         if (length(extra_years)) paste0(" Unexpected: ",
                                         paste(extra_years, collapse = ", "), "."))
  }

  years[order(years$year), , drop = FALSE]
}

# ------------------------------------------------------------
# subject_totals.csv
# ------------------------------------------------------------
validate_subjects <- function(path, total_articles, is_example) {
  raw <- read_checked_csv(path, c("subject_area", "documents"))

  subjects <- data.frame(
    subject_area = raw$subject_area,
    documents    = parse_counts(raw$documents, path, "documents"),
    stringsAsFactors = FALSE
  )

  if (anyDuplicated(tolower(subjects$subject_area))) {
    dups <- subjects$subject_area[duplicated(tolower(subjects$subject_area))]
    fail(path, "duplicated subject area(s): ", paste(dups, collapse = ", "), ".")
  }

  # Synthetic-data guard: example subject areas use placeholder names,
  # so real Scopus subject-area names cannot slip in under EXAMPLE status.
  if (isTRUE(is_example)) {
    real_looking <- !grepl("^Example field [A-Z]$", subjects$subject_area)
    if (any(real_looking)) {
      fail(path, "data_status is EXAMPLE, so every subject area must be a ",
           "placeholder named 'Example field <letter>'. Not allowed: ",
           paste(shQuote(subjects$subject_area[real_looking]), collapse = ", "),
           ".")
    }
  }

  too_big <- subjects$documents > total_articles
  if (any(too_big)) {
    fail(path, "a subject area cannot have more articles than the total (",
         total_articles, "). Check: ",
         paste(subjects$subject_area[too_big], collapse = ", "), ".")
  }

  subjects[order(-subjects$documents, subjects$subject_area), , drop = FALSE]
}

# ------------------------------------------------------------
# Validate all three files together
# ------------------------------------------------------------
validate_all <- function(year_file, subject_file, info_file,
                         start_year, end_year, require_example = TRUE) {
  info <- validate_search_info(info_file, require_example = require_example)
  years <- validate_years(year_file, start_year, end_year)
  total_articles <- sum(years$documents)
  subjects <- validate_subjects(subject_file, total_articles, info$is_example)

  list(info = info, years = years, subjects = subjects,
       total_articles = total_articles)
}
