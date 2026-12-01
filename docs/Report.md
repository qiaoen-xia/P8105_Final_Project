Report
================

# Data

## Source

We will use the [May 14, 2024 TidyTuesday Coffee
Survey](https://github.com/rfordatascience/tidytuesday/tree/main/data/2024/2024-05-14).
The dataset includes respondents’ coffee habits, stated preferences,
self-rated expertise, and tasting ratings for samples A through D.

## Scraping method

Use an existing dataset from GitHub.

## Data Cleaning Steps

1.  Checked missing values: We calculated the number and percentage of
    missing values for each variable to assess data completeness.

2.  Created an expertise-level variable: We converted the numerical
    expertise variable into four ordered categories:

- Low (1–3)
- Moderate (4–5)
- High (6–7)
- Very High (8–10)

3.  Removed observations with missing expertise levels: We excluded
    observations with missing values in expertise_level to ensure that
    this variable could be used in subsequent analyses.

4.  Converted categorical variables to factors: We converted age,
    gender, education_level, and roast_level from character variables to
    factors so they could be properly treated as categorical variables
    in the analysis.
