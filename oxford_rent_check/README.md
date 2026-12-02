# Oxford Rent Check — ISA 401 interactive companion app

## Quick start

Open `app.R` in RStudio. Install packages once:

```r
install.packages(c("shiny", "bslib", "bsicons", "dplyr", "ggplot2", "readr"))
```

Click **Run App** or run `shiny::runApp()` from this folder.

## Dataset

- `data/listings_study_all.csv`: **all 70 records**, including 41 houses, 25 apartments, and 4 studios, from the updated `401 Final data (1).pdf`. This is the active dataset used for every insight and peer comparison.
- This download contains one dataset file for simplicity; the earlier 65-record export is no longer used.
- **Missing links do not exclude data.** Four houses have no URL: 115 S College Ave, 101 E Church St, 230 E Vine St, and 18 W Collins St. They remain in all calculations.
- A source link is useful for auditing but does not determine whether an observation is valid. Separately confirm data provenance, rent basis, and permission to publish individual records; the earlier outreach email promised limited sharing.
- Some third-party monthly listing prices may describe whole-unit rather than per-person rents; verify before publishing statistics.

## Methods and interpretation

- Mean HUD ratio is the **unweighted mean across listings**, not the average ratio of every Miami student. Properties have different occupancies and the listing sample is not representative.
- Peer comparisons are median monthly gross cost per occupant, requiring >=5 listings of comparable type/bedroom size.
- Gross cost assumes listed or entered rent plus utilities (the team PDF assumes $130/person/month). Actual utilities may differ or be included already.
- Semester rental prices are converted using **4.5 months** as an assumption from the spreadsheet; full lease cost may differ.
- HUD values are the values from the supplied working sheet for ZIP 45056. For 5+ bedrooms it uses 4BR FMR +15% of 4BR FMR per extra bedroom.
- Miami University reference amounts are **on-campus housing $11,076/year** and **off-campus housing estimate $6,586/year**, supplied in the team document. Check the published year and cohort before distributing the app.
- The 'named house' comparison is descriptive, not causal. Even within a bedroom stratum, property management, location, amenities, and selection could explain differences.
- The app does **not** prove that a student starts paying more when they move off campus. It has no paired before/after student data.

## Publication checklist

1. Validate source URLs and rental price basis for each row; some PDF records may have truncated or mismatched source URLs.
2. Remove or aggregate any company-provided nonpublic records and confirm redistribution rights.
3. Inspect outliers, especially listing `321 S Main St` and third-party monthly rents.
4. Test locally in RStudio; R execution was not available in the authoring environment.
5. Publish only after reviewing whether all 70 records can legally and ethically be exposed. If some records cannot be redistributed, use approved aggregate statistics or obtain permission. For a restricted class demonstration, all 70 are available locally.
6. Explain sampling bias and benchmark meaning on the app page.

## Shinyapps.io deployment

```r
install.packages("rsconnect")
rsconnect::setAccountInfo(name="YOUR_ACCOUNT", token="YOUR_TOKEN", secret="YOUR_SECRET")
rsconnect::deployApp(appDir="/path/to/oxford_rent_check_v2", appFiles=c("app.R","data/listings_study_all.csv"))
```

Keep `rsconnect` account credentials out of GitHub.


## Updated coverage

The sample contains **70 listings** (41 houses, 25 apartments, 4 studios). Using listed assumptions, unweighted mean HUD ratios are **2.34x overall**, **2.68x for houses**, **1.88x for apartments**, and **1.69x for studios**. One newly added high-ratio property, 321 S Main St, requires price-basis verification and can materially affect overall and house averages. These are not population estimates.
