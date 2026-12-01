Report
================

``` r
library(tidyverse)
```

# Load the data

``` r
url <- paste0(
  "https://raw.githubusercontent.com/rfordatascience/tidytuesday/",
  "main/data/2024/2024-05-14/coffee_survey.csv"
)
coffee_raw <- read_csv(url, show_col_types = FALSE)
```

# Data Cleaning

## Checking missing values

``` r
coffee_raw %>%
  summarise(
    across(everything(), ~ sum(is.na(.)))
  ) %>%
  pivot_longer(
    cols = everything(),
    names_to = "variable",
    values_to = "missing_n"
  ) %>%
  mutate(
    missing_pct = round(missing_n / nrow(coffee_raw) * 100, 2)
  ) %>%
  arrange(desc(missing_pct))
```

    ## # A tibble: 57 × 3
    ##    variable               missing_n missing_pct
    ##    <chr>                      <int>       <dbl>
    ##  1 gender_specify              4030        99.7
    ##  2 purchase_other              4011        99.2
    ##  3 additions_other             3994        98.8
    ##  4 ethnicity_race_specify      3937        97.4
    ##  5 favorite_specify            3926        97.1
    ##  6 why_drink_other             3875        95.9
    ##  7 sweetener                   3530        87.3
    ##  8 brew_other                  3364        83.2
    ##  9 purchase                    3332        82.4
    ## 10 dairy                       2356        58.3
    ## # ℹ 47 more rows

## Sample selection

Our research questions rely on the following key variables:

| Variable | Survey question | Role in analysis |
|----|----|----|
| `roast_level` | What roast level of coffee do you prefer? (asked before tasting) | Stated preference |
| `prefer_abc` | Between Coffee A, Coffee B, and Coffee C, which did you prefer? (asked after blind tasting) | Actual blind-tasting choice |
| `expertise` | How would you rate your own coffee expertise? (1–10) | Main predictor for RQ2 |
| `additions` | Do you usually add anything to your coffee? | Used to create `is_black_coffee` |
| `coffee_a/b/c_bitterness`, `coffee_a/b/c_acidity` | Bitterness and acidity ratings for each coffee | Sensory comparison (Plot 3) |

Coffees A, B, and C were a light, medium, and dark roast, respectively.
To compare stated and actual preferences, we restricted the sample to
respondents who:

1.  **Stated a Light, Medium, or Dark roast preference.** Other
    categories (Blonde, Nordic, French, Italian) have no direct
    counterpart among Coffees A–C, and missing responses cannot be
    classified.
2.  **Chose a coffee among A, B, and C.** Without a blind-tasting
    choice, consistency cannot be determined.
3.  **Reported an expertise score**, which is required for RQ2.

The table below shows how many respondents remained after each step.

``` r
step1 <- coffee_raw
step2 <- step1 %>% filter(roast_level %in% c("Light", "Medium", "Dark"))
step3 <- step2 %>% 
  filter(prefer_abc %in% c("Coffee A", "Coffee B", "Coffee C"))
step4 <- step3 %>% filter(!is.na(expertise))

tibble(
  step = c("Raw data",
           "Stated roast is Light / Medium / Dark",
           "Has blind-tasting choice (A/B/C)",
           "Has expertise score"),
  n = c(nrow(step1), nrow(step2), nrow(step3), nrow(step4))
) %>%
  mutate(pct_of_raw = round(n / nrow(coffee_raw) * 100, 1))
```

    ## # A tibble: 4 × 3
    ##   step                                      n pct_of_raw
    ##   <chr>                                 <int>      <dbl>
    ## 1 Raw data                               4042      100  
    ## 2 Stated roast is Light / Medium / Dark  3744       92.6
    ## 3 Has blind-tasting choice (A/B/C)       3578       88.5
    ## 4 Has expertise score                    3575       88.4

Of the 4,042 respondents, 3,575 (88.4%) met all three criteria and form
our analytic sample.

## Create analytic sample and key variables

``` r
# -------------------------------------------------------------------
# Create the analytic sample and key analysis variables
# -------------------------------------------------------------------
# Start from the raw data and save the cleaned version as a new object,
# so that coffee_raw always remains unchanged.
coffee_survey <- coffee_raw %>%

  # ---- Step 1: Restrict to the analytic sample ----
  filter(
    roast_level %in% c("Light", "Medium", "Dark"),
    prefer_abc %in% c("Coffee A", "Coffee B", "Coffee C"),
    !is.na(expertise)
  ) %>%
  mutate(
    # ---- Step 2: Convert categorical variables to factors ----
    roast_level = factor(roast_level, 
                         levels = c("Light", "Medium", "Dark")),
    prefer_abc  = factor(prefer_abc,
                         levels = c("Coffee A", "Coffee B", "Coffee C")),
    age             = factor(age),
    gender          = factor(gender),
    education_level = factor(education_level),

    # ---- Step 3: Create the outcome variable ----
    # is_consistent = 1 if the blind-tasting choice matches the stated 
    # roast preference, based on the official GACTT roast mapping:
    #   Coffee A = light roast, Coffee B = medium roast, Coffee C = dark roast.
    # All other combinations are coded 0 (mismatch).
    # Coded as 0/1 so that mean(is_consistent) gives the consistency 
    # rate and the variable can be used directly in logistic regression.
    is_consistent = case_when(
      roast_level == "Light"  & prefer_abc == "Coffee A" ~ 1,
      roast_level == "Medium" & prefer_abc == "Coffee B" ~ 1,
      roast_level == "Dark"   & prefer_abc == "Coffee C" ~ 1,
      TRUE ~ 0
    ),

    # ---- Step 4: Create the black-coffee indicator ----
    # additions is a multi-select question stored as comma-separated text.
    # is_black_coffee = 1 only if the respondent selected "No - just black" 
    # and nothing else. 
    # Respondents who added anything (including those who selected both 
    # "just black" and another addition) are coded 0.
    # Respondents who skipped the question remain NA.
    is_black_coffee = case_when(
      is.na(additions) ~ NA_real_,   # NA_real_ keeps the column numeric
      additions == "No - just black" ~ 1,
      TRUE ~ 0
    )
  )

# Confirm the sample size matches the last row of the Sample selection table.
nrow(coffee_survey)
```

    ## [1] 3575

## Expertise groups

Self-reported expertise scores were concentrated between 5 and 7.
Because respondents with the same score must belong to the same group,
we grouped respondents into Low (1–4), Medium (5–6), and High (7–10)
expertise, the split that yielded the most comparable group sizes. The
original 1–10 scores were retained for modeling.

``` r
coffee_survey <- coffee_survey %>%
  mutate(
    expertise_group = case_when(
      expertise <= 4 ~ "Low",
      expertise <= 6 ~ "Medium",
      TRUE           ~ "High"
    ),
    expertise_group = factor(expertise_group, 
                             levels = c("Low", "Medium", "High"))
  )

coffee_survey %>%
  count(expertise_group) %>%
  mutate(pct = round(n / sum(n) * 100, 1))
```

    ## # A tibble: 3 × 3
    ##   expertise_group     n   pct
    ##   <fct>           <int> <dbl>
    ## 1 Low               852  23.8
    ## 2 Medium           1320  36.9
    ## 3 High             1403  39.2

## Check cleaned data

``` r
# is_consistent should be 1 only for Light-A, Medium-B, and Dark-C
coffee_survey %>% count(roast_level, prefer_abc, is_consistent)
```

    ## # A tibble: 9 × 4
    ##   roast_level prefer_abc is_consistent     n
    ##   <fct>       <fct>              <dbl> <int>
    ## 1 Light       Coffee A               1  1083
    ## 2 Light       Coffee B               0   292
    ## 3 Light       Coffee C               0   325
    ## 4 Medium      Coffee A               0   440
    ## 5 Medium      Coffee B               1   518
    ## 6 Medium      Coffee C               0   528
    ## 7 Dark        Coffee A               0    59
    ## 8 Dark        Coffee B               0   176
    ## 9 Dark        Coffee C               1   154

``` r
# Distribution of the black-coffee indicator (NA = did not answer)
coffee_survey %>% count(is_black_coffee)
```

    ## # A tibble: 3 × 2
    ##   is_black_coffee     n
    ##             <dbl> <int>
    ## 1               0  1606
    ## 2               1  1962
    ## 3              NA     7

# Exploratory Data Analysis

## Sample overview

``` r
# Distribution of stated roast preference
coffee_survey %>%
  count(roast_level) %>%
  mutate(pct = round(n / sum(n) * 100, 1))
```

    ## # A tibble: 3 × 3
    ##   roast_level     n   pct
    ##   <fct>       <int> <dbl>
    ## 1 Light        1700  47.6
    ## 2 Medium       1486  41.6
    ## 3 Dark          389  10.9

``` r
# Distribution of blind-tasting choice among Coffees A-C
coffee_survey %>%
  count(prefer_abc) %>%
  mutate(pct = round(n / sum(n) * 100, 1))
```

    ## # A tibble: 3 × 3
    ##   prefer_abc     n   pct
    ##   <fct>      <int> <dbl>
    ## 1 Coffee A    1582  44.3
    ## 2 Coffee B     986  27.6
    ## 3 Coffee C    1007  28.2

``` r
# Distribution of self-reported expertise, colored by expertise group
coffee_survey %>%
  ggplot(aes(x = expertise, fill = expertise_group)) +
  geom_bar() +
  scale_x_continuous(breaks = 1:10) +
  labs(
    title = "Distribution of self-reported coffee expertise",
    x = "Expertise (1-10)", y = "Number of respondents", 
    fill = "Expertise group"
  ) +
  theme_minimal()
```

![](Report_files/figure-gfm/unnamed-chunk-9-1.png)<!-- -->

``` r
# Overall consistency rate
coffee_survey %>%
  summarise(n = n(), 
            consistency_rate = round(mean(is_consistent) * 100, 1))
```

    ## # A tibble: 1 × 2
    ##       n consistency_rate
    ##   <int>            <dbl>
    ## 1  3575             49.1

The analytic sample is dominated by respondents who prefer light roasts
(47.6%), while only 10.9% prefer dark roasts. Overall, only 49.1% of
respondents chose the coffee matching their stated roast preference in
the blind tasting.

## RQ1: Stated roast preference vs. blind-tasting choice

``` r
coffee_survey %>%
  ggplot(aes(x = roast_level, fill = prefer_abc)) +
  geom_bar(position = "fill") +
  scale_y_continuous(labels = scales::percent) +
  labs(
    title = "Blind-tasting choice by stated roast preference",
    subtitle = "Coffee A = light, Coffee B = medium, Coffee C = dark roast",
    x = "Stated roast preference", y = "Proportion of respondents",
    fill = "Blind-tasting choice"
  ) +
  theme_minimal()
```

![](Report_files/figure-gfm/unnamed-chunk-11-1.png)<!-- -->

``` r
# Consistency rate within each stated roast group
coffee_survey %>%
  group_by(roast_level) %>%
  summarise(
    n = n(),
    n_consistent = sum(is_consistent),
    consistency_rate = round(mean(is_consistent) * 100, 1)
  )
```

    ## # A tibble: 3 × 4
    ##   roast_level     n n_consistent consistency_rate
    ##   <fct>       <int>        <dbl>            <dbl>
    ## 1 Light        1700         1083             63.7
    ## 2 Medium       1486          518             34.9
    ## 3 Dark          389          154             39.6

Consistency varied substantially across stated roast groups. Light-roast
fans were the most consistent: 63.7% chose Coffee A. In contrast,
medium-roast fans chose Coffees A, B, and C in nearly equal proportions,
so their consistency rate (34.9%) was barely above the 33% that would be
expected if respondents had chosen among the three coffees at random.
Among dark-roast fans, more respondents chose the medium roast (Coffee
B, ~45%) than the dark roast (Coffee C, 39.6%). Note that Coffee A was
the most popular choice overall (44.3%), which partly explains the high
consistency in the light-roast group.

## RQ2: Consistency across expertise

``` r
# Consistency rate by expertise group
coffee_survey %>%
  group_by(expertise_group) %>%
  summarise(
    n = n(),
    consistency_rate = round(mean(is_consistent) * 100, 1)
  )
```

    ## # A tibble: 3 × 3
    ##   expertise_group     n consistency_rate
    ##   <fct>           <int>            <dbl>
    ## 1 Low               852             41.4
    ## 2 Medium           1320             46.8
    ## 3 High             1403             55.9

``` r
# Observed consistency rate at each expertise score
rate_by_expertise <- coffee_survey %>%
  group_by(expertise) %>%
  summarise(rate = mean(is_consistent), n = n())

ggplot(coffee_survey, aes(x = expertise, y = is_consistent)) +
  geom_smooth(
    method = "glm", method.args = list(family = "binomial"),
    formula = y ~ x
  ) +
  geom_point(data = rate_by_expertise, aes(y = rate, size = n)) +
  scale_x_continuous(breaks = 1:10) +
  scale_y_continuous(labels = scales::percent) +
  labs(
    title = "Preference consistency by self-reported expertise",
    subtitle = paste(
      "Points: observed rate at each score (size = n)",
      "Line: logistic fit with 95% confidence band",
      sep = "\n"
    ),
    x = "Expertise (1-10)", y = "Consistency rate", size = "n"
  ) +
  theme_minimal()
```

![](Report_files/figure-gfm/unnamed-chunk-14-1.png)<!-- -->

``` r
# Same plot, separately by stated roast preference
ggplot(coffee_survey, aes(x = expertise, y = is_consistent)) +
  geom_smooth(
    method = "glm", method.args = list(family = "binomial"),
    formula = y ~ x
  ) +
  facet_wrap(~ roast_level) +
  scale_x_continuous(breaks = seq(1, 10, 3)) +
  scale_y_continuous(labels = scales::percent) +
  labs(
    title = "Consistency by expertise, within each stated roast group",
    x = "Expertise (1-10)", y = "Consistency rate"
  ) +
  theme_minimal()
```

![](Report_files/figure-gfm/unnamed-chunk-15-1.png)<!-- -->

``` r
# Do higher-expertise respondents more often state a light-roast preference?
coffee_survey %>%
  count(expertise_group, roast_level) %>%
  group_by(expertise_group) %>%
  mutate(pct = round(n / sum(n) * 100, 1)) %>%
  ungroup() %>%
  select(-n) %>%
  pivot_wider(names_from = roast_level, values_from = pct)
```

    ## # A tibble: 3 × 4
    ##   expertise_group Light Medium  Dark
    ##   <fct>           <dbl>  <dbl> <dbl>
    ## 1 Low              29.5   52.8  17.7
    ## 2 Medium           44.8   44.4  10.8
    ## 3 High             61.2   32.1   6.8

``` r
# Do higher-expertise respondents more often choose Coffee A in the blind tasting?
coffee_survey %>%
  count(expertise_group, prefer_abc) %>%
  group_by(expertise_group) %>%
  mutate(pct = round(n / sum(n) * 100, 1)) %>%
  ungroup() %>%
  select(-n) %>%
  pivot_wider(names_from = prefer_abc, values_from = pct)
```

    ## # A tibble: 3 × 4
    ##   expertise_group `Coffee A` `Coffee B` `Coffee C`
    ##   <fct>                <dbl>      <dbl>      <dbl>
    ## 1 Low                   29.8       36.5       33.7
    ## 2 Medium                42         28.2       29.8
    ## 3 High                  55.1       21.6       23.3

Overall, consistency increased with self-reported expertise: 41.4% in
the low-expertise group, 46.8% in the medium group, and 55.9% in the
high group. The logistic fit suggests an increase from roughly 36% at an
expertise score of 1 to about 61% at a score of 10. Observed rates at
the extremes (scores 1, 9, and 10) are based on few respondents and
should be interpreted with caution.

However, this overall trend masks opposite patterns across stated roast
groups. Among light-roast fans, consistency rose steeply with expertise
(from roughly 35% to 80%), whereas among medium- and dark-roast fans it
declined as expertise increased.

Two patterns explain this. First, higher-expertise respondents were much
more likely to state a light-roast preference (29.5% in the low group
vs. 61.2% in the high group). Second, they were also much more likely to
choose Coffee A, the light roast, in the blind tasting (29.8%
vs. 55.1%), regardless of their stated preference. Low-expertise
respondents, by contrast, chose among the three coffees almost evenly,
close to what random choice would produce. As a result, high-expertise
light-roast fans were highly consistent, while high-expertise medium-
and dark-roast fans often chose the light roast instead.

Taken together, the positive association between expertise and
consistency appears to reflect experts’ shared preference for light
roasts rather than a general improvement in knowing one’s own taste.
Because the effect of expertise differs by stated roast preference, we
include an expertise × roast level interaction in the regression model.

## Sensory ratings of the stated-preference coffee

``` r
# For each respondent, take the bitterness and acidity ratings of 
# the coffee matching their stated roast preference
# (Light -> A, Medium -> B, Dark -> C)
stated_ratings <- coffee_survey %>%
  mutate(
    bitterness = case_when(
      roast_level == "Light"  ~ coffee_a_bitterness,
      roast_level == "Medium" ~ coffee_b_bitterness,
      roast_level == "Dark"   ~ coffee_c_bitterness
    ),
    acidity = case_when(
      roast_level == "Light"  ~ coffee_a_acidity,
      roast_level == "Medium" ~ coffee_b_acidity,
      roast_level == "Dark"   ~ coffee_c_acidity
    ),
    match = factor(is_consistent, levels = c(0, 1), 
                   labels = c("Mismatch", "Match"))
  ) %>%
  select(roast_level, match, bitterness, acidity) %>%
  pivot_longer(c(bitterness, acidity), names_to = "attribute", 
               values_to = "score") %>%
  drop_na(score)
```

``` r
stated_ratings %>%
  ggplot(aes(x = match, y = score, fill = match)) +
  geom_boxplot() +
  facet_grid(attribute ~ roast_level) +
  labs(
    title = "Ratings of the coffee matching each respondent's 
    stated roast preference",
    x = NULL, y = "Rating (1-5)"
  ) +
  theme_minimal() +
  theme(legend.position = "none")
```

![](Report_files/figure-gfm/unnamed-chunk-18-1.png)<!-- --> **How to
read this figure.** Each column corresponds to a stated roast
preference, and shows ratings of the coffee matching that preference:
the Light column shows ratings of Coffee A (light roast), the Medium
column shows Coffee B (medium roast), and the Dark column shows Coffee C
(dark roast). The top row shows acidity and the bottom row shows
bitterness, both rated on a 1–5 scale (higher = stronger). Within each
panel, “Match” respondents chose the coffee corresponding to their
stated preference in the blind tasting, and “Mismatch” respondents chose
a different coffee. Because both groups in a panel rated the same
coffee, any difference reflects how differently they perceived it.

``` r
# Mean ratings, since boxplots of a 1-5 scale can look identical
stated_ratings %>%
  group_by(roast_level, attribute, match) %>%
  summarise(mean_score = round(mean(score), 2), .groups = "drop") %>%
  pivot_wider(names_from = match, values_from = mean_score) %>%
  mutate(diff = Mismatch - Match)
```

    ## # A tibble: 6 × 5
    ##   roast_level attribute  Mismatch Match    diff
    ##   <fct>       <chr>         <dbl> <dbl>   <dbl>
    ## 1 Light       acidity        3.6   3.77 -0.17  
    ## 2 Light       bitterness     2.23  1.93  0.3   
    ## 3 Medium      acidity        2.31  2.14  0.17  
    ## 4 Medium      bitterness     2.95  2.79  0.160 
    ## 5 Dark        acidity        2.56  2.25  0.31  
    ## 6 Dark        bitterness     2.92  2.9   0.0200

Sensory ratings of the stated-preference coffee. To explore why some
respondents did not choose the coffee matching their stated preference,
we compared how matched and mismatched respondents rated that coffee
(Light → Coffee A, Medium → Coffee B, Dark → Coffee C). We compared
ratings within each stated roast group, because pooling across groups
would compare ratings of different coffees.

Mismatched respondents generally perceived their “preferred” roast less
favorably. Among light-roast fans, those who did not choose Coffee A
rated it as more bitter (mean 2.23 vs. 1.93) and less acidic (3.60
vs. 3.77) than those who did. In other words, they experienced it as
less bright and more bitter than a typical light roast. Among
medium-roast fans, mismatched respondents rated Coffee B as slightly
more bitter and more acidic. Among dark-roast fans, bitterness ratings
of Coffee C were nearly identical (2.92 vs. 2.90), but mismatched
respondents found it more acidic (2.56 vs. 2.25), which runs counter to
the low-acidity profile typically associated with dark roasts.

These differences are small on a 1–5 scale, and because ratings and
choices were made during the same tasting, we cannot tell whether
perceived bitterness or acidity led to the choice or vice versa. Still,
the pattern suggests that mismatches partly reflect a gap between what
respondents expect a given roast to taste like and how they actually
experience it.

## Black coffee habit and consistency

``` r
# Consistency rate by black-coffee habit
coffee_survey %>%
  filter(!is.na(is_black_coffee)) %>%
  group_by(is_black_coffee) %>%
  summarise(n = n(), 
            consistency_rate = round(mean(is_consistent) * 100, 1))
```

    ## # A tibble: 2 × 3
    ##   is_black_coffee     n consistency_rate
    ##             <dbl> <int>            <dbl>
    ## 1               0  1606             43.7
    ## 2               1  1962             53.4

``` r
# Share of black-coffee drinkers in each expertise group
coffee_survey %>%
  group_by(expertise_group) %>%
  summarise(black_coffee_rate = 
              round(mean(is_black_coffee, na.rm = TRUE) * 100, 1))
```

    ## # A tibble: 3 × 2
    ##   expertise_group black_coffee_rate
    ##   <fct>                       <dbl>
    ## 1 Low                          37.9
    ## 2 Medium                       54.7
    ## 3 High                         65.6

Respondents who usually drink their coffee black were more consistent
than those who add milk, sugar, or other ingredients (53.4% vs. 43.7%).
Black-coffee drinking also rose with expertise, from 37.9% in the
low-expertise group to 65.6% in the high group. Because the
blind-tasting coffees were served black, habitual black-coffee drinkers
may find it easier to recognize their preferred roast. Since this habit
is associated with both expertise and consistency, part of the
expertise–consistency association seen above may reflect drinking
habits. This supports including is_black_coffee as a covariate in the
regression model.

**Summary of EDA findings.** Only about half of respondents (49.1%)
chose the coffee matching their stated roast preference in the blind
tasting. Consistency was highest among light-roast fans (63.7%) and
lowest among medium-roast fans (34.9%), who chose among Coffees A, B,
and C almost evenly; dark-roast fans more often chose the medium roast
than the dark roast.

Consistency rose with self-reported expertise overall (41.4% to 55.9%
from the low to the high group), but this trend was driven by
light-roast fans; among medium- and dark-roast fans, consistency
declined with expertise. This pattern reflects experts’ strong
preference for the light roast, both in what they stated and in what
they chose blind. Mismatched respondents also tended to perceive their
“preferred” roast less favorably, for example rating Coffee A as more
bitter, although these differences were small. Finally, habitual
black-coffee drinkers were more consistent and more common among
high-expertise respondents.

These patterns motivate the formal analyses in the next section: we test
whether stated and blind preferences are associated, and fit a logistic
regression including an expertise × roast level interaction and
black-coffee habit to examine the role of expertise after accounting for
these factors.
