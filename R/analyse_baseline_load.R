####################################################################
## analyse_baseline_load.R
## GridWatch - separating always-on load from discretionary use
## Student: Mohamed Hamid
## BDA400 / Data Science Tools and Techniques - Assignment 1
##
## AI Assistance Declaration: I used Claude (Anthropic) to help
## structure the documentation for this script and to suggest a
## consistent commenting style. Prompts used: "Here's my R script
## description. Suggest Markdown formatting and code block
## examples."; "Add syntax highlighting and improve section
## organization (e.g. # Purpose, ## Inputs, ## Outputs)."; "Is the
## Markdown consistent with RMarkdown best practices?" I verified
## outputs by knitting the companion .Rmd in RStudio and by checking
## one household's baseline against a hand calculation on its
## overnight readings. All final calculations are done by myself. I
## am responsible for the accuracy and originality of this work.
##
## Data: synthetic only. See data/meter_readings_synthetic.csv.
####################################################################

library(dplyr)
library(lubridate)
library(readr)

####################################################################
## 1. LOADING
####################################################################

## Read the smart-meter file and add the columns the analysis needs.
##
## Rows with a missing kwh are kept here and excluded later, so the
## number excluded can be reported rather than silently disappearing.
load_meter_readings <- function(data_path = "data/meter_readings_synthetic.csv") {

  if (!file.exists(data_path)) {
    stop("load_meter_readings(): '", data_path, "' not found. ",
         "Check getwd().")
  }

  readings <- readr::read_csv(
    data_path,
    col_types = readr::cols(
      reading_id   = readr::col_integer(),
      household_id = readr::col_character(),
      timestamp    = readr::col_datetime(format = "%Y-%m-%d %H:%M:%S"),
      kwh          = readr::col_double(),
      tariff_band  = readr::col_character()
    ),
    na = c("", "NA")
  )

  readings |>
    mutate(
      ## Column types are declared rather than guessed. household_id
      ## looks like "H019" here, but an all-digit id would be read as
      ## a number and lose its leading zero without this.
      reading_hour = lubridate::hour(timestamp),
      reading_date = as.Date(timestamp)
    )
}

####################################################################
## 2. BASELINE ESTIMATION
####################################################################

## Estimate each household's always-on draw, in kW.
##
## The idea: at 3am nobody is choosing to use electricity, so
## whatever the meter still reports is the load that never switches
## off. Take the middle of those overnight readings and that is the
## baseline.
##
## Args:
##   readings        - tibble from load_meter_readings()
##   overnight_hours - hours assumed inactive (default 01:00-04:59)
##   statistic       - "median" (default) or "min"
##
## Returns:
##   tibble of household_id, baseline_kw, n_overnight.
estimate_baseline <- function(readings,
                              overnight_hours = 1:4,
                              statistic       = c("median", "min")) {

  statistic <- match.arg(statistic)

  stopifnot(
    "estimate_baseline(): readings must be a data frame" = is.data.frame(readings),
    "estimate_baseline(): overnight_hours must be 0-23"  =
      all(overnight_hours >= 0 & overnight_hours <= 23)
  )

  summary_fun <- if (statistic == "median") stats::median else min

  readings |>
    filter(!is.na(kwh), reading_hour %in% overnight_hours) |>
    group_by(household_id) |>
    summarise(
      ## WHY MEDIAN AND NOT MIN.
      ## The minimum is the intuitive choice and it is the wrong one.
      ## A single under-reporting hour, or one unusually quiet night,
      ## drags the minimum down and understates the baseline for the
      ## entire period. The median needs half the overnight readings
      ## to be low before it moves. On the bundled dataset the two
      ## differ by nearly ten percentage points of fleet consumption.
      baseline_kw  = summary_fun(kwh),
      n_overnight  = n(),
      .groups      = "drop"
    )
}

####################################################################
## 3. SPLITTING CONSUMPTION
####################################################################

## Divide each household's total into baseline and discretionary.
##
## The baseline draw is projected across every hour the household
## was actually observed - not across the calendar period - so a
## household with missing readings is not credited with baseline
## consumption during hours its meter never reported.
split_consumption <- function(readings, baselines) {

  totals <- readings |>
    filter(!is.na(kwh)) |>
    group_by(household_id) |>
    summarise(total_kwh    = sum(kwh),
              n_readings   = n(),
              .groups      = "drop")

  totals |>
    inner_join(baselines, by = "household_id") |>
    mutate(
      baseline_kwh      = baseline_kw * n_readings,
      discretionary_kwh = total_kwh - baseline_kwh,
      baseline_share    = baseline_kwh / total_kwh * 100
    )
}

####################################################################
## 4. RANKING
####################################################################

## Rank households worst-first by the share of consumption that is
## always-on.
##
## min_readings excludes households with too little data to trust.
## They stay in the fleet totals; they are only kept out of the
## ranking, where a small sample could otherwise top the list on
## noise alone.
rank_by_baseline_share <- function(split, min_readings = 500) {
  split |>
    filter(n_readings >= min_readings) |>
    arrange(desc(baseline_share)) |>
    mutate(
      total_kwh      = round(total_kwh, 1),
      baseline_kw    = round(baseline_kw, 3),
      baseline_kwh   = round(baseline_kwh, 1),
      baseline_share = round(baseline_share, 1)
    ) |>
    select(household_id, total_kwh, baseline_kw, baseline_kwh, baseline_share)
}

####################################################################
## 5. ORCHESTRATION
####################################################################

## Run the full report and print a summary.
run_baseline_analysis <- function(data_path       = "data/meter_readings_synthetic.csv",
                                  overnight_hours = 1:4,
                                  statistic       = "median",
                                  min_readings    = 500) {

  readings  <- load_meter_readings(data_path)

  n_rows    <- nrow(readings)
  n_dropped <- sum(is.na(readings$kwh))
  n_used    <- n_rows - n_dropped

  baselines <- estimate_baseline(readings, overnight_hours, statistic)
  split     <- split_consumption(readings, baselines)
  ranked    <- rank_by_baseline_share(split, min_readings)

  total_kwh     <- sum(split$total_kwh)
  total_baseline <- sum(split$baseline_kwh)

  cat("=== GridWatch: baseline load report ===\n")
  cat("Rows in file        :", format(n_rows, big.mark = ","), "\n")
  cat("Readings analysed   :", format(n_used, big.mark = ","),
      "  (", n_dropped, "excluded, no kwh value )\n")
  cat("Households          :", nrow(split), "\n")
  cat("Baseline window     : ",
      sprintf("%02d:00-%02d:59", min(overnight_hours), max(overnight_hours)),
      ", ", statistic, "\n", sep = "")
  cat("\n")
  cat("Total consumption   :", format(round(total_kwh, 1), big.mark = ","), "kWh\n")
  cat("Baseline component  :", format(round(total_baseline, 1), big.mark = ","),
      "kWh  (", sprintf("%.1f%%", total_baseline / total_kwh * 100), ")\n\n")

  cat("Top five households by baseline share:\n")
  print(as.data.frame(head(ranked, 5)), row.names = FALSE)

  cat("\nMedian household baseline share :",
      sprintf("%.1f%%", median(split$baseline_share)), "\n")
  cat("Households above 25%            :",
      sum(split$baseline_share > 25), "of", nrow(split), "\n")

  invisible(list(
    readings      = readings,
    baselines     = baselines,
    by_household  = ranked,
    fleet_summary = data.frame(
      households        = nrow(split),
      readings_analysed = n_used,
      readings_excluded = n_dropped,
      total_kwh         = round(total_kwh, 1),
      baseline_kwh      = round(total_baseline, 1),
      baseline_share    = round(total_baseline / total_kwh * 100, 1)
    )
  ))
}
