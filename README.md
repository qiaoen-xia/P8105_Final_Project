# Do We Know What Coffee We Like?

P8105 Data Science I · Columbia University · Fall 2026

[Website files](docs/) · [Full Report source](full_report.Rmd) · [Project proposal](P8105_Proposal.Rmd)

## Project overview

If you tasted three coffees without knowing their roast levels, would you pick the roast you usually order? Using the Great American Coffee Taste Test survey, we compare stated roast preferences with blind choices and examine how agreement varies with self-rated coffee expertise. We also explore black-coffee habits, sensory ratings, and how agreement differs between the three- and four-coffee questions.

## Data

The [TidyTuesday release](https://github.com/rfordatascience/tidytuesday/tree/main/data/2024/2024-05-14) contains 4,042 submissions. Meet the Coffees summarizes the original survey, using the respondents who answered each question. Preferences & Choices and the expertise page use the [3,575-respondent analytic sample](data/coffee_analytic_sample.rds). The Full Report reconstructs that sample from the original survey and documents the exclusions and the denominator for each analysis.

## Rebuild the website

Use R with Pandoc and the `rmarkdown`, `knitr`, and `tidyverse` packages. From the repository root, run:

```sh
Rscript build_site.R
```

The build downloads the public survey CSV as needed. If you already have a local copy of the original CSV, pass its path to the build:

```sh
Rscript build_site.R /path/to/coffee_survey.csv
```

Open `docs/index.html` to browse the built site or `docs/full_report.html` to read the report.

## Repository structure

| Path | Contents |
| --- | --- |
| Root `.Rmd` files | Website page sources, including the standalone Full Report, and the course proposal |
| [`analysis/`](analysis/) | Shared code for exploratory plots, preference comparisons, and expertise models |
| [`data/`](data/) | Analysis-ready survey sample |
| [`assets/`](assets/) | Source images and video |
| [`docs/`](docs/) | Rendered pages and assets for GitHub Pages |
| [`build_site.R`](build_site.R) | Builds all five website pages and copies assets |

## Team

- Qiaoen Xia (qx2277)
- Yiran Jin (yj2991)
- Xiaohan Qiang (xq2270)
- Xuening Tang (xt2340)
