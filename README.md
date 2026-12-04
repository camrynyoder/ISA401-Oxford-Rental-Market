# Are Miami Students Overpaying for Off-Campus Housing?

**ISA 401 Final Project** · Team 2 · Section B

| | |
|---|---|
| Tableau dashboard | [Oxford Rental Market Analysis](https://public.tableau.com/app/profile/camryn.yoder/viz/OxfordRentalMarketAnalysis/OxfordRentalStory) |
| Technical video (YouTube) | [Oxford Rental Market Technical Analysis](https://youtu.be/z1ysPoXxmJ4?si=ytBypvNdyepqT3CX) |
| R Shiny Application | [Oxford Rent Check](https://lindseycarothers.shinyapps.io/oxford-rent-check/)|

## Team

| Member | Role |
|---|---|
| Camryn Yoder (https://camrynyoder.github.io/portfolio/) | R data pipeline (scraping, HUD API, PDF and LLM extraction, validation), Tableau story, manual data entry |
| Lindsey Carothers (https://carothlj-source.github.io/portfolio/) | R Shiny Rent Check app, slides, technical video, manual data entry |
| Amelia Hopkins (https://ameliahopkins.github.io/portfolio/) | Report, slides, technical video, manual data entry |

## Research Question

How much do student rental houses in Oxford, Ohio, exceed HUD Fair Market Rent benchmarks, and what housing characteristics are associated with these differences?

1. How much higher are student rental prices than HUD benchmarks?
2. How much are students paying individually?
3. What explains the difference in rental prices?

Oxford has a large student population that creates steady demand for off-campus housing, but local property management companies often don't post rents publicly. This project collects listing prices from company websites, rental sites and emails to companies, and compares them with HUD Fair Market Rent and Miami University's on-campus and off-campus cost estimates.
## Data Sources

| Source | Method | What it provides |
|---|---|---|
| Zumper (Oxford listings) | Web scraping (httr2, embedded JSON) | Price, beds, baths, sqft, company, location |
| Rentler (Oxford listings) | Web scraping (rvest, JSON-LD) | Price, beds, baths, sqft, location, description |
| ApartmentList (Oxford listings) | Web scraping (JSON-LD) | Price, beds, baths |
| Red Brick Miami (100 listings, 2027-28) | Web scraping (rvest, regex) | Bedrooms, bathrooms, residents, posted price (if any) |
| Miami University Cost of Attendance | Web scraping (html_table) | On-campus housing cost ($11,076/yr) and off-campus estimate ($6,568/yr), 2027 cohort |
| HUD Fair Market Rent, ZIP 45056 | API (HUD FMR API) | Studio–4BR benchmark rents, including utilities |
| City of Oxford Rental Unit Report (Nov 2026) | PDF extraction (pdftools + regex) | All 4,940 permitted rental units and maximum legal occupancy |
| Listing descriptions | LLM extraction (ellmer) | Price basis (per person / whole unit), price period, extra fees, utilities, furnished, lease length, property type |
| Company websites, listing sites and emails to companies | Entered by hand | Final dataset: 70 listings with price, beds, baths, occupancy and location |

Sites that blocked scraping (403/429): apartments.com, apartmentfinder.com, homes.com, forrent.com, Redfin. Park Place, Elevate and Red Brick don't post data that can be scraped, so their listings were entered by hand (see Final Dataset).

## Pipeline (run in this order)

| Step | File | Output (in `data/`) |
|---|---|---|
| 1 | `ApartmentList Scrape.Rmd` | apartmentlist_oxford_raw.csv |
| 2 | `Zumper Scrape.Rmd` | zumper_oxford_raw.csv, zumper_oxford_clean.csv |
| 3 | `RedBrick Scrape.Rmd` | redbrick_raw.csv |
| 4 | `Rentler Scrape.Rmd` | rentler_oxford_raw.csv, rentler_oxford_clean.csv |
| 5 | `City of Oxford Rental Report.Rmd` | oxford_rental_units.csv, oxford_occupancy_mix.csv |
| 6 | `Miami Housing Scrape.Rmd` | miami_coa_raw.csv, miami_housing.csv |
| 7 | `Combine Data.Rmd` | combined_listings.csv |
| 8 | `HUD API.Rmd` | hud_fmr_45056.csv |
| 9 | `LLM Extract.Rmd` | llm_fields.csv |
| 10 | `Validate.Rmd` | listings_joined.csv, validation_table.csv |
| 11 | `Final Project Final.Rmd` | redbrick_summary.csv |
| 12 | `Final Combined Dataset.Rmd` (reads the hand-entered `manual_listings.csv`) | oxford_rentals_combined.csv (final dataset used in Tableau), validation_table_combined.csv |

## How to Reproduce

1. Clone this repository and open `project.Rproj` in RStudio.
2. Create a `.Renviron` file in your home folder (`~/.Renviron`) with your own keys (not included in this repo):
3. ```
   HUD_API_KEY=your_hud_token
   OPENAI_API_KEY=your_openai_key
   ```
   Get a free HUD token at https://www.huduser.gov/portal/dataset/fmr-api.html
4. Install packages:
   ```r
   install.packages(c("rmarkdown", "knitr", "httr2", "rvest", "jsonlite", "robotstxt",
                      "dplyr", "tidyr", "tibble", "purrr", "stringr", "readr",
                      "lubridate", "pdftools", "ellmer"))
   ```
5. Knit the Rmds in the order above. Scraped listings change over time, so re-running will give slightly different listings.

Every Rmd reads from and writes to `data/` (paths are relative to the project folder, so open `project.Rproj` first). The knitted `.html` next to each Rmd shows its output from our run. `data/oxford_rental_units_2026_11.pdf` is the copy of the City of Oxford report we used; `City of Oxford Rental Report.Rmd` downloads it again only if it is missing.

## Final Dataset (`data/oxford_rentals_combined.csv`)

This is the file the Tableau dashboard uses. It has one row per listing: **70 listings from 15 companies** (41 houses, 25 apartments, 4 studios).

Most large Oxford companies (Elevate, Park Place, Red Brick, Oxford Real Estate, College Street) don't publish data that can be scraped, so we entered their listings by hand from their websites and by emailing the companies. Listings from Zumper, Rentler, ApartmentList, Zillow and Rent College Pads were also re-entered by hand so every row follows the same rules. The team's working copy is a Google Sheet with a Houses tab and an Apartments tab; this CSV stacks the two tabs.

| Column | Meaning |
|---|---|
| `rent_per_occupant`, `price_period` | Price as posted, and whether it is per semester or per month |
| `price_per_occupant_per_month` | Per-semester price × 2 ÷ 9 months, or the monthly price as posted |
| `total_rent_per_month` | Per-person monthly rent × `max_occupancy` |
| `average_monthly_utilities` | $130 per occupant (team estimate), added because HUD Fair Market Rent includes utilities |
| `all_in_per_month` | Whole-unit rent + utilities |
| `hud_total_benchmark_fixed` | HUD Fair Market Rent for ZIP 45056 by bedrooms. HUD publishes studio–4BR only; for 5+ bedrooms we used 4BR × (1 + 0.15 × extra bedrooms) |
| `hud_ratio`, `over_hud_dollars` | All-in rent ÷ HUD benchmark, and all-in rent − HUD benchmark |
| `vs_oncampusdorm_per_year` | Per-person monthly rent × 9 − $11,076 (Miami on-campus housing) |
| `vs_miamioffcampusestimate_per_year` | Per-person monthly rent × 9 − $6,568 (Miami's off-campus estimate, 2027 cohort) |
| `lat`, `lng` | Coordinates (U.S. Census geocoder or listing site) |
| `miles_to_brick`, `walk_min_to_brick` | Straight-line (haversine) distance to Brick Street Bar (39.5108, −84.7411) and walking time at 3 mph |

Steps 1–11 are the scraping and cleaning pipeline. Most large Oxford companies don't post prices that can be scraped, so we entered the final listings by hand in `data/manual_listings.csv`; step 12 turns them into `data/oxford_rentals_combined.csv`, which the Tableau dashboard uses.

## Data Issues and How We Handled Them

| Issue | Where it showed up | How we handled it |
|---|---|---|
| Missing values | Some listings had no price, square footage, or coordinates | Listings with no price were left out; missing square footage is `NA`. Missing coordinates were looked up with the U.S. Census geocoder. |
| Inconsistent formats | Addresses written differently across sites ("St." vs "St", unit numbers) | Addresses entered in one format: "number street, Oxford, OH 45056". |
| Duplicate records (scraped pipeline) | The same building listed on more than one site | Matched on `addr_key`; kept one copy from the higher-priority site and logged each dropped copy in `validation_table.csv`. |
| Prices posted different ways | Some listings price per semester, others per month; some sites don't say whether a price is per person or for the whole unit | Converted every price to per person per month (semester × 2 ÷ 9). Posted prices treated as per person and multiplied by maximum occupancy. |
| Prices not public | Elevate, Park Place, Red Brick and others don't post data that can be scraped | Entered listings by hand from company websites and emailed companies for missing prices. |
| Mismatched keys (scraped pipeline) | Joining listings to City of Oxford records by address | 14 of 23 listings matched; the rest keep `max_occupancy = NA` and are flagged. 221 of 4,940 city records had a cut-off building address in the PDF (`split_ok = FALSE`); their unit address was rebuilt with a street-suffix regex. |

## Validation Rules

`Validate.Rmd` checked the scraped listings (steps 1–10) and writes `data/validation_table.csv`. For the final hand-entered dataset, `Final Combined Dataset.Rmd` builds every calculated column (per-person monthly price, utilities, HUD benchmark and ratio, Miami cost comparisons, distance to Uptown) from the typed-in values in `data/manual_listings.csv`, and writes the problems it finds (missing values, 5+ bedroom units, outliers, shared addresses) to `data/validation_table_combined.csv`.

1. Duplicate listings across sites (same address)
2. Listings with no details ("Contact for details")
3. Missing bedroom count
4. More than 4 bedrooms (no HUD benchmark)
5. Price more than 2× HUD with no stated price period
6. Website property type disagrees with LLM property type
7. Miami cost table: per-semester × 2 does not equal the annual amount

## Findings

Based on `data/oxford_rentals_combined.csv` (70 listings):

1. **How far above HUD:** 97% of listings cost more than HUD Fair Market Rent. The median listing is 2.38× HUD, or $2,761 a month more for the whole unit.
2. **What students pay:** the median is $1,105 per person per month ($9,945 for a 9-month year). 79% of listings are cheaper than Miami's $11,076 on-campus housing, but 94% cost more than Miami's $6,568 off-campus estimate (median $3,377 a year more).
3. **What explains the gap:** the more people a unit is built for, the bigger the markup. HUD ratio correlates with max occupancy (r = 0.77), bedrooms (r = 0.73) and bathrooms (r = 0.58). Houses run 2.63× HUD, apartments 1.75× and studios 1.68×. Listings with 5+ bedrooms run 3.27× vs. 1.43× for 0–2 bedrooms. Distance to Brick Street barely matters (r = −0.17).
4. **Companies:** among companies with several listings, Red Brick (3.22×, n = 5), Elevate (2.64×, n = 20) and Park Place (2.47×, n = 14) run highest; Oxford Real Estate is lowest (1.46×, n = 10).

## Limitations

- 70 listings is a sample, not every rental in Oxford. Companies that answered our emails or post prices are over-represented.
- Listings were entered by hand, so typos are possible; we re-checked the HUD benchmark and distance columns with code.
- Posted prices were treated as per person × max occupancy. If a listing actually posted a whole-unit price, its ratio is overstated.
- Utilities are a $130 per occupant estimate, not actual bills.
- HUD has no benchmark above 4 bedrooms; we used 4BR + 15% per extra bedroom.
- On-campus housing includes utilities and furniture, so the dorm comparison is not exactly like-for-like.
- Distance to Brick Street is straight-line, not the actual walking route.
