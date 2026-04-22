********************************************************************************
* Title:   Sanctuary Cities and Crime Rates - Data Cleaning
* Author:  Shashank Mishra
* Date:    April 2026
* Purpose: Clean and merge all raw data into one analysis-ready dataset
********************************************************************************

clear all
set more off

* Working directory globals
global projdir  "/Users/shashankmishra/GitHub/sanctuary-cities-crime/"
global data     "${projdir}data/"
global outputs  "${projdir}outputs/"
global code     "${projdir}code/"

********************************************************************************
* Step 1: Load raw CJARS data and keep relevant rows
********************************************************************************

use "${data}county_data.dta", clear

* Keep only aggregate rows (not broken down by sex, race, or age)
keep if sex == 0
keep if race == 0
keep if age_group == 0

* Keep only first-time contacts, not recidivism
keep if repeat_contact == 0

* Keep only variables we need
* fips          - county identifier
* cohort_year   - year
* fe_rate       - felony rate (main outcome)
* mi_rate       - misdemeanor rate (second outcome)
* N_fe_rate     - sample size behind felony rate (used as weights)
* N_mi_rate     - sample size behind misdemeanor rate (used as weights)
* off_type      - offense type: 0=all, 1=violent, 2=property, 3=drug
keep fips cohort_year fe_rate mi_rate N_fe_rate N_mi_rate off_type

********************************************************************************
* Step 2: Reshape from long to wide
* off_type goes from rows to columns: fe_rate0, fe_rate1, fe_rate2, fe_rate3
********************************************************************************

reshape wide fe_rate mi_rate, i(fips cohort_year) j(off_type)

label var fe_rate0 "Felony Rate, All"
label var fe_rate1 "Felony Rate, Violent"
label var fe_rate2 "Felony Rate, Property"
label var fe_rate3 "Felony Rate, Drug"
label var mi_rate0 "Misdemeanor Rate, All"
label var mi_rate1 "Misdemeanor Rate, Violent"
label var mi_rate2 "Misdemeanor Rate, Property"
label var mi_rate3 "Misdemeanor Rate, Drug"

********************************************************************************
* Step 3: Merge with census crosswalk to get county and state names
********************************************************************************

rename fips state_countyfips

merge m:1 state_countyfips using "${data}censusdata.dta"

* Keep only matched rows - drop counties we cannot identify
drop if _merge != 3
drop _merge

********************************************************************************
* Step 4: Merge with Hausman sanctuary city policy data
********************************************************************************

rename statename state

merge m:1 state county using "${data}Hausman_policies_edited.dta"

* Keep _merge to identify control vs treatment counties
rename _merge _merge_hausman

* Drop junk variables that came with the Hausman data
drop L M N O P Q R S T U V W X Y Z AA notes policymonth_revoked Whosincharge Questionsnotes CITATIONSPleasecite*

* Create treatment variable
* policyyear = year the county adopted sanctuary policy
gen policyyear = year(dofc(policymonth_hausmanwhetherthe))

* treatvar = 1 if county has sanctuary policy in that year, 0 otherwise
gen treatvar = cohort_year >= policyyear
replace treatvar = 0 if _merge_hausman == 1
label var treatvar "Sanctuary City Policy"
label var policyyear "Year Sanctuary Policy Adopted"

********************************************************************************
* Step 5: Merge with ACS demographic controls
********************************************************************************

* Drop numeric fips that came from Hausman, keep string state_countyfips
drop fips
rename state_countyfips fips
rename cohort_year year

merge 1:1 fips year using "${data}acs_data.dta", keepusing(total_pop white black hispanic income poverty bachelors highschools)

* Drop ACS-only rows, keep master and matched rows
drop if _merge == 2
drop _merge

rename year cohort_year

********************************************************************************
* Step 6: Create control variables (shares instead of raw counts)
********************************************************************************

gen share_black      = black / total_pop
gen share_hispanic   = hispanic / total_pop
gen share_bachelors  = bachelors / total_pop
gen share_highschool = highschools / total_pop
gen lnincome         = ln(income)

label var share_black      "Population share Black"
label var share_hispanic   "Population share Hispanic"
label var share_bachelors  "Population share with bachelor's degree"
label var share_highschool "Population share with high school diploma"
label var lnincome         "Log median household income"

* For years before 2012, use 2012 ACS values as baseline (no earlier ACS data)
foreach var of varlist share_black share_hispanic share_bachelors share_highschool lnincome {
    bysort fips: egen `var'_2012 = max(cond(cohort_year == 2012, `var', .))
    replace `var' = `var'_2012 if cohort_year < 2012 & !missing(`var'_2012)
    drop `var'_2012
}

********************************************************************************
* Step 7: Drop missing values and keep final variables
********************************************************************************

drop if fe_rate0 == .

keep fips cohort_year state county statefips countyfips ///
     fe_rate0 fe_rate1 fe_rate2 fe_rate3 ///
     mi_rate0 mi_rate1 mi_rate2 mi_rate3 ///
     N_fe_rate N_mi_rate ///
     treatvar policyyear _merge_hausman ///
     share_black share_hispanic share_bachelors share_highschool lnincome ///
     total_pop income poverty

********************************************************************************
* Step 8: Save final clean dataset
********************************************************************************

save "${data}county_data_clean.dta", replace

di "Cleaning complete. File saved."
