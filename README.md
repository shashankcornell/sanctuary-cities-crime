# Sanctuary City Policies and Crime Rates

Empirical analysis of the effect of county-level sanctuary city policies on felony and misdemeanor rates across the United States.

## Research Question

Do sanctuary city policies affect local crime rates? This project estimates the causal effect of sanctuary city adoption on felony and misdemeanor rates at the US county level using a difference-in-differences strategy.

## Data

| Source | Description |
|--------|-------------|
| [CJARS](https://cjars.isr.umich.edu/) | County-level felony and misdemeanor rates by offense type |
| Hausman (2020) | Policy dates for sanctuary city adoption by county |
| [ACS 5-Year Estimates](https://www.census.gov/programs-surveys/acs) | County demographics: race, income, education (2012–2022) |
| Census Decennial (2010) | County FIPS code crosswalk |

> Raw data files are not included in this repository due to size and licensing constraints.

## Repository Structure

```
sanctuary-cities-crime/
│
├── code/
│   ├── 001_clean_data.do   # Load, clean, and merge all raw data into one dataset
│   └── 002_analysis.do     # Regressions, event studies, and figures
│
├── data/                   # Place raw .dta and .csv files here (not tracked by git)
└── outputs/                # Tables (.tex) and figures (.png) saved here
```

## Methods

### Identification Strategy
Difference-in-differences exploiting staggered adoption of sanctuary city policies across US counties.

### Estimators
- **TWFE** — Two-way fixed effects with county and year fixed effects, clustered standard errors at county level
- **Event study** — Manually constructed lead/lag dummies (±5 years, binned endpoints) to test parallel trends and dynamic effects
- **Callaway & Sant'Anna (2021)** — Heterogeneity-robust DiD for staggered adoption (`csdid`)

### Outcomes
- Felony rate per 100,000 (all, violent, property, drug)
- Misdemeanor rate per 100,000 (all, violent, property, drug)

### Controls
Race composition, log median household income, educational attainment — from ACS 5-year estimates.

## Replication

1. Place all raw data files in the `data/` folder
2. Run `code/001_clean_data.do` once to build the clean dataset
3. Run `code/002_analysis.do` to reproduce all tables and figures

Required Stata packages are auto-installed by `002_analysis.do`:
`reghdfe`, `ftools`, `coefplot`, `csdid`, `drdid`, `bacondecomp`, `estout`

## Outputs

| File | Description |
|------|-------------|
| `outputs/table_felony.tex` | TWFE regression results for felony rates |
| `outputs/table_misdemeanor.tex` | TWFE regression results for misdemeanor rates |
| `outputs/event_study_fe_rate0.png` | Event study plot for felony rates |
| `outputs/event_study_mi_rate0.png` | Event study plot for misdemeanor rates |
| `outputs/csdid_fe_rate0.png` | Callaway-Sant'Anna plot for felony rates |
| `outputs/csdid_mi_rate0.png` | Callaway-Sant'Anna plot for misdemeanor rates |
