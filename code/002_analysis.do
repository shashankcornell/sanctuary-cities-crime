******************************************************************************
* Title:   Sanctuary Cities and Crime Rates - Analysis
* Author:  Shashank Mishra
* Date:    April 2026
* Purpose: Run regressions, event studies, and figures
******************************************************************************

clear all
set more off

* Working directory globals
global projdir  "/Users/shashankmishra/GitHub/sanctuary-cities-crime/"
global data     "${projdir}data/"
global outputs  "${projdir}outputs/"
global code     "${projdir}code/"

* Load clean dataset
use "${data}county_data_clean.dta", clear

* Define outcomes of interest
global outcomes fe_rate0 mi_rate0

******************************************************************************
* Install required packages
******************************************************************************


cap which reghdfe
if _rc ssc install reghdfe, replace

cap which ftools
if _rc ssc install ftools, replace

cap which coefplot
if _rc ssc install coefplot, replace

cap which csdid
if _rc ssc install csdid, replace

cap which drdid
if _rc ssc install drdid, replace

cap which bacondecomp
if _rc ssc install bacondecomp, replace

cap which estout
if _rc ssc install estout, replace

cap which require
if _rc ssc install require, replace

* Compile ftools (required by reghdfe)
ftools, compile

******************************************************************************
* Step 1: Set panel structure
******************************************************************************


destring fips, replace
xtset fips cohort_year

******************************************************************************
* Step 2: TWFE Regressions
* Three specs: weights only | FEs + weights | FEs + weights + controls
******************************************************************************

estimates clear

foreach outcome in fe_rate0 fe_rate1 fe_rate2 fe_rate3 mi_rate0 mi_rate1 mi_rate2 mi_rate3 {

    * Spec 1: Weights only
    eststo _reg`outcome'w: reghdfe `outcome' treatvar [aw=N_fe_rate], cluster(fips)
        sum `outcome' if treatvar == 0
        estadd scalar controlmean `r(mean)'
        estadd local FEs     "No",  replace
        estadd local Controls "No", replace

    * Spec 2: County + year FEs + weights
    eststo _reg`outcome'fe: reghdfe `outcome' treatvar [aw=N_fe_rate], absorb(fips cohort_year) cluster(fips)
        sum `outcome' if treatvar == 0
        estadd scalar controlmean `r(mean)'
        estadd local FEs     "Yes", replace
        estadd local Controls "No", replace

    * Spec 3: County + year FEs + weights + demographic controls
    eststo _reg`outcome'both: reghdfe `outcome' treatvar share_black share_hispanic share_bachelors share_highschool lnincome [aw=N_fe_rate], absorb(fips cohort_year) cluster(fips)
        sum `outcome' if treatvar == 0
        estadd scalar controlmean `r(mean)'
        estadd local FEs     "Yes", replace
        estadd local Controls "Yes", replace
}

* Export felony regression table
esttab _regfe_rate0w _regfe_rate0fe _regfe_rate0both ///
    using "${outputs}table_felony.tex", replace fragment lab noconstant ///
    keep(treatvar) varlabels(treatvar "Sanctuary County") ///
    starlevel(* 0.10 ** 0.05 *** 0.01) b(3) se(2) nomtitles nolines ///
    stats(controlmean FEs Controls N, fmt(%9.4g %9.4g %9.4g %12.0g) ///
        labels("Control Mean" "Fixed Effects" "Controls" "N")) ///
    posthead("\hline \\ \textbf{Felony Rate, All} \\\\")

* Export misdemeanor regression table
esttab _regmi_rate0w _regmi_rate0fe _regmi_rate0both ///
    using "${outputs}table_misdemeanor.tex", replace fragment lab noconstant ///
    keep(treatvar) varlabels(treatvar "Sanctuary County") ///
    starlevel(* 0.10 ** 0.05 *** 0.01) b(3) se(2) nomtitles nolines ///
    stats(controlmean FEs Controls N, fmt(%9.4g %9.4g %9.4g %12.0g) ///
        labels("Control Mean" "Fixed Effects" "Controls" "N")) ///
    posthead("\hline \\ \textbf{Misdemeanor Rate, All} \\\\")

******************************************************************************
* Step 3: Event Study
* Manually create lead/lag dummies around sanctuary policy adoption
******************************************************************************

gen rel = cohort_year - policyyear

local first 5
local last  5

forval f = `first'(-1)1 {
    sort fips cohort_year
    gen F`f' = rel == -`f'
    label var F`f' "-`f'"
    if `f' == `first' {
        label var F`f' "-`f'+"
        replace F`f' = rel <= -`f'
    }
}

forval l = 0/`last' {
    gen L`l' = rel == `l'
    label var L`l' "`l'"
    if `l' == `last' {
        label var L`l' "`l'+"
        replace L`l' = rel >= `l' & !missing(rel)
    }
}

* Drop F1 as omitted category for identification
sort fips cohort_year
replace F1 = 0

* Run and plot event study for each outcome
foreach var in $outcomes {

    reghdfe `var' F* L* share_black share_hispanic share_bachelors share_highschool lnincome ///
        [aw=N_fe_rate], absorb(fips cohort_year) cluster(fips)

    estimates store ES_`var'

    local xline = `first' + .5
    coefplot (ES_`var', omitted keep(F* L*) msize(small) recast(connected) ///
        lcolor(gs1) color(gs1) lwidth(thin) ///
        ciopts(recast(rcap) lcolor(gs10) lwidth(thin))), ///
        vertical xline(`xline') yline(0) ///
        graphregion(color(white)) yla(, nogrid) ///
        ytitle("Effect on `: var label `var''") ///
        xtitle("Years Relative to Sanctuary Adoption") ///
        legend(off) nooffsets

    graph export "${outputs}event_study_`var'.png", replace
}

******************************************************************************
* Step 4: Callaway-Sant'Anna DiD
* Heterogeneity-robust estimator for staggered treatment adoption
******************************************************************************

foreach var in $outcomes {

    csdid `var' [w=N_fe_rate], ivar(fips) time(cohort_year) gvar(policyyear) never
    estat event, window(-5 5)
    csdid_plot, title("`: var label `var''")
    graph export "${outputs}csdid_`var'.png", replace

}

di "Analysis complete. All outputs saved to outputs folder."
