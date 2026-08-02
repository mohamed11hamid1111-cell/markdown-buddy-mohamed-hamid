# GridWatch

**Finding the electricity a household never stops using.**

GridWatch reads hourly smart-meter data and separates each home's *baseline
load* — the draw that never switches off — from the electricity people actually
choose to consume. On the bundled synthetic dataset, baseline load accounts for
**24.3% of total consumption**, and in the worst household it accounts for
**64%**.

Built in R for BDA400 at CD College. Synthetic data only.

---

## Contents

1. [Why baseline load](#why-baseline-load)
2. [Installation](#installation)
3. [Quick start](#quick-start)
4. [Example output](#example-output)
5. [The data](#the-data)
6. [How the baseline is estimated](#how-the-baseline-is-estimated)
7. [Repository layout](#repository-layout)
8. [Assumptions and limits](#assumptions-and-limits)
9. [License](#license)
10. [AI assistance disclosure](#ai-assistance-disclosure)

---

## Why baseline load

Energy advice usually targets behaviour: turn the thermostat down, run the
dishwasher off-peak. That advice only reaches the portion of a bill someone can
decide about.

Baseline load is the other portion. It is the always-on draw — standby
electronics, an ageing second fridge, a poorly configured immersion heater — and
it is invisible on a monthly bill because it never spikes. It just sits there,
24 hours a day, costing money at every tariff rate.

GridWatch finds it by asking a narrow question: **what is this household still
drawing at three in the morning, when nobody is doing anything?** That number,
projected across the billing period, is the baseline. Everything above it is
discretionary.

Households whose baseline share is far above the fleet median are the ones where
a single appliance replacement pays back fastest — which makes this a targeting
tool, not just a reporting one.

---

## Installation

```r
# git clone https://github.com/mohamed11hamid1111-cell/markdown-buddy-mohamed-hamid.git

install.packages(c("dplyr", "ggplot2", "lubridate", "readr"))
```

Requires R >= 4.1. CRAN packages only.

---

## Quick start

```r
source("R/analyse_baseline_load.R")

report <- run_baseline_analysis("data/meter_readings_synthetic.csv")

report$fleet_summary          # one row: totals across all households
head(report$by_household, 5)  # ranked worst-first by baseline share
```

Individual steps, if you want the intermediate tables:

```r
readings <- load_meter_readings("data/meter_readings_synthetic.csv")

# Estimate each household's always-on draw, in kW
baselines <- estimate_baseline(readings, overnight_hours = 1:4)

# Split consumption into baseline and discretionary
split <- split_consumption(readings, baselines)

# Rank households, excluding any with too little data to be reliable
ranked <- rank_by_baseline_share(split, min_readings = 500)
```

### Arguments that change the answer

| Argument          | Default | Why it matters                                                        |
|-------------------|---------|-----------------------------------------------------------------------|
| `overnight_hours` | `1:4`   | The window assumed to be inactive. Shift workers break this assumption |
| `min_readings`    | `500`   | Households with less data are excluded from rankings, not from totals  |
| `statistic`       | `"median"` | `"median"` resists a one-off overnight appliance run; `"min"` does not |

---

## Example output

```r
report <- run_baseline_analysis("data/meter_readings_synthetic.csv")
```

```
=== GridWatch: baseline load report ===
Rows in file        : 43,200
Readings analysed   : 42,952   (248 excluded, no kwh value)
Households          : 60
Baseline window     : 01:00-04:59, median

Total consumption   : 39,381.5 kWh
Baseline component  :  9,557.9 kWh  (24.3%)

Top five households by baseline share:
 household_id total_kwh baseline_kw baseline_kwh baseline_share
         H019     961.2       0.861        614.9           64.0
         H041     871.3       0.709        508.1           58.3
         H045     833.4       0.639        457.8           54.9
         H012     837.4       0.624        445.8           53.2
         H008    1023.6       0.759        541.1           52.9

Median household baseline share : 17.2%
Households above 25%            : 9 of 60
```

**Reading this.** The fleet median is 17.2%, so H019 at 64% is not a slightly
worse version of a normal home — it is a different situation. It draws 0.861 kW
continuously, roughly what a small fridge-freezer uses at full duty, every hour
of every day. Nine of sixty households sit above 25%, and those nine are where
an efficiency programme should start.

---

## The data

**Synthetic only.** No real household, meter or customer records are used.

`data/meter_readings_synthetic.csv`, one row per household-hour:

| Column         | Type      | Description                                        |
|----------------|-----------|----------------------------------------------------|
| `reading_id`   | integer   | Unique per reading                                 |
| `household_id` | character | e.g. `"H019"`                                      |
| `timestamp`    | datetime  | Start of the hour, `%Y-%m-%d %H:%M:%S`             |
| `kwh`          | numeric   | Energy used in that hour; blank if not transmitted |
| `tariff_band`  | character | `"Peak"` or `"OffPeak"`                            |

60 households × 30 days × 24 hours = 43,200 rows, of which 248 have no `kwh`
value.

---

## How the baseline is estimated

For each household:

1. Take every reading whose hour falls in `overnight_hours` (01:00–04:59 by
   default).
2. Take the **median** of those readings. That is the estimated always-on draw,
   in kW.
3. Multiply by the household's total number of readings to project the baseline
   across the whole period.
4. `discretionary = total - baseline`.

### Why the median and not the minimum

The minimum overnight reading is the more intuitive choice, and it is wrong. A
single hour in which the meter under-reports, or one genuinely quiet night,
drags the minimum down and understates the baseline for the entire month. The
median needs half the overnight readings to be low before it moves, so a
dishwasher run at 2am on one night barely affects it.

`statistic = "min"` is available for comparison, and the gap is not small. On
this dataset the median estimates a fleet baseline of 9,557.9 kWh (24.3% of
consumption); the minimum estimates 5,800.2 kWh (14.7%). Choosing the minimum
would understate always-on load by nearly ten percentage points across the
fleet, and would do it in the direction that makes the problem look smaller
than it is.

---

## Repository layout

```
markdown-buddy-mohamed-hamid/
├── README.md                        # this file
├── Reflection.md                    # assignment reflection questions
├── LICENSE                          # MIT
├── .gitignore
├── R/
│   └── analyse_baseline_load.R      # all analysis functions
├── docs/
│   └── analyse_baseline_load.Rmd    # documentation for the script above
└── data/
    └── meter_readings_synthetic.csv # synthetic input data
```

---

## Assumptions and limits

- **The overnight window assumes a conventional schedule.** A night-shift
  household is active at 3am, so GridWatch will read their genuine activity as
  baseline and overstate it. There is no way to detect this from meter data
  alone, which is why the window is an argument rather than a constant.
- **Baseline is not the same as waste.** A medical device or a well-used
  freezer is always-on and entirely justified. GridWatch identifies where to
  look; it cannot tell you what it found.
- **Missing readings are excluded, never treated as zero.** A meter that failed
  to transmit did not record zero consumption. Every summary reports the number
  excluded — here 248 of 43,200, or 0.6%.
- **The data is synthetic**, so the patterns are the ones I generated. Nothing
  here is evidence about real households.

---

## License

MIT — see `LICENSE`.

---

## AI assistance disclosure

**AI Assistance Declaration:** I used Claude (Anthropic) for drafting and
formatting this documentation. Prompts used: "Explain what sections a good
GitHub README for an R data analysis project should include."; "Revise the
sections list so it's concise and uses Markdown headers and bullet
formatting."; "Check the Markdown syntax for correctness and readability.";
"Here's a summary of my R project: [GridWatch summary]. Generate a professional
README.md file using Markdown."; "Add sections for Installation, Example Code,
and License. Keep tone concise and professional."; "Review the Markdown for
syntax errors and suggest 2 improvements for clarity." I verified outputs using
the GitHub Markdown preview and by comparing the structure against the
`lubridate` and `janitor` repository READMEs. All final calculations are done by
myself. I am responsible for the accuracy and originality of this work.

### AI tools used

Claude (Anthropic), web interface. No other AI tool.

### Main prompts given

Listed in full above, in the order used: understand README conventions →
generate a draft from my project summary → fill in the missing sections →
validate the syntax.

### Changes I made after reviewing the output

1. **Deleted four generated sections.** The draft offered Contributing, Code of
   Conduct, Roadmap and Acknowledgements. All four are conventions of maintained
   open-source packages and none applies to a one-author coursework repository.
   Leaving them in would have made the README longer without making it more
   useful.

2. **Rewrote the opening.** The generated version opened with badges and a table
   of contents before saying what the project does. I compared this against the
   `lubridate` README, which states its purpose in the first line, and moved my
   one-sentence description and headline numbers to the top.

3. **Wrote "How the baseline is estimated" and "Assumptions and limits"
   myself.** The AI produced neither. These sections carry the two decisions
   that determine every number in the README — using the median rather than the
   minimum, and excluding rather than zero-filling missing readings — and
   without them the results are not reproducible.

4. **Replaced invented example output.** The draft contained a plausible-looking
   console block with numbers that were not from my script and a column layout
   my script does not produce. I replaced it with the actual output.

5. **Removed an unsupported claim.** The draft stated that baseline load
   "typically accounts for 20–30% of household consumption". I could not source
   that figure, and quoting an unverified range next to my own 24.3% would have
   implied my synthetic result corroborates real-world research. It does not.
   The claim is gone.

6. **Fixed table rendering.** Two tables were missing the `|---|` separator row
   and rendered as paragraphs in the GitHub preview. This is the specific error
   that made me stop trusting the raw source and start checking the preview
   every time.
