# Run from the project root with Rscript build_site.R.
# For an offline build, pass a local copy of the original TidyTuesday CSV.
args <- commandArgs(trailingOnly = TRUE)
stopifnot(length(args) <= 1L)

coffee_source <- list.files(pattern = "^coffees[.]Rmd$", ignore.case = TRUE)
stopifnot(length(coffee_source) == 1L)
pages <- c(index = "index.Rmd", coffees = coffee_source,
           preferences = "preferences.Rmd", expertise = "expertise.Rmd",
           full_report = "full_report.Rmd")

for (page in names(pages)) {
  params <- if (length(args) && page %in% c("coffees", "full_report")) {
    list(raw_data = normalizePath(args[[1]], mustWork = TRUE))
  }
  rmarkdown::render(
    pages[[page]], output_file = paste0(page, ".html"), output_dir = "docs",
    params = params, envir = new.env(), quiet = TRUE
  )
}

assets <- list.files("assets", recursive = TRUE, full.names = TRUE)
for (asset in assets) {
  destination <- file.path("docs", asset)
  dir.create(dirname(destination), recursive = TRUE, showWarnings = FALSE)
  stopifnot(file.copy(asset, destination, overwrite = TRUE))
}
