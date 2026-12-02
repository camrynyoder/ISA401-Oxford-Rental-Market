# Are Miami Students Overpaying for Off-Campus Housing?

**ISA 401 Final Project** · Team 2 · Section B

| | |
|---|---|
| Tableau dashboard | [link] |
| Technical video (YouTube) | [link] |

## Team

| Member | Role |
|---|---|
| Camryn Yoder (https://camrynyoder.github.io/portfolio/) | Data pipeline: web scraping, HUD API, City of Oxford PDF extraction, LLM extraction, combining, validation, final dataset |
| Lindsey Carothers (https://carothlj-source.github.io/portfolio/) | Data pipeline: web scraping, HUD API, City of Oxford PDF extraction, LLM extraction, combining, validation, final dataset |
| Amelia Hopkins (https://ameliahopkins.github.io/portfolio/) | Data pipeline: web scraping, HUD API, City of Oxford PDF extraction, LLM extraction, combining, validation, final dataset |

## Research Question

How much do student rental houses in Oxford, Ohio, exceed HUD Fair Market Rent benchmarks, and what housing characteristics are associated with these differences?

1. How much higher are student rental prices than HUD benchmarks?
2. How much are students paying individually?
3. What explains the difference in rental prices?

Oxford has a large student population that creates steady demand for off-campus housing, but local property management companies often don't post rents publicly. This project collects the prices that *are* public and compares them with HUD Fair Market Rent and Miami University's on-campus housing cost.

## Data Sources

| Source | Method | What it provides |
|---|---|---|
| Zumper (Oxford listings) | Web scraping (httr2, embedded JSON) | Price, beds, baths, sqft, company, location |
| Rentler (Oxford listings) | Web scraping (rvest, JSON-LD) | Price, beds, baths, sqft, location, description |
| ApartmentList (Oxford listings) | Web scraping (JSON-LD) | Price, beds, baths |
| Red Brick Miami (100 listings, 2027-28) | Web scraping (rvest, regex) | Bedrooms, bathrooms, residents, posted price (if any) |
| Miami University Cost of Attendance | Web scraping (html_table) | On-campus housing cost ($11,076/yr) and off-campus estimate ($6,586/yr) |
| HUD Fair Market Rent, ZIP 45056 | API (HUD FMR API) | Studio–4BR benchmark rents, including utilities |
| City of Oxford Rental Unit Report (Nov 2026) | PDF extraction (pdftools + regex) | All 4,940 permitted rental units and maximum legal occupancy |
| Listing descriptions | LLM extraction (ellmer) | Price basis (per person / whole unit), price period, extra fees, utilities, furnished, lease length, property type |

Sites that blocked scraping (403/429): apartments.com, apartmentfinder.com, homes.com, forrent.com, Redfin. Park Place's site is JavaScript-rendered, and Elevate does not post rents.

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
| 11 | `Final Project Final.Rmd` | final_tableau.csv, redbrick_summary.csv |

## How to Reproduce

1. Clone this repository and open `project.Rproj` in RStudio.
2. Create a `.Renviron` file in the project folder with your own keys (not included in this repo):
   ```
   HUD_API_KEY=your_hud_token
   OPENAI_API_KEY=your_openai_key
   ```
   Get a free HUD token at https://www.huduser.gov/portal/dataset/fmr-api.html
3. Install packages:
   ```r
   install.packages(c("rmarkdown", "knitr", "httr2", "rvest", "jsonlite", "robotstxt",
                      "dplyr", "tidyr", "tibble", "purrr", "stringr", "readr",
                      "lubridate", "pdftools", "ellmer"))
   ```
4. Knit the Rmds in the order above. Scraped listings change over time, so re-running will give slightly different listings.

Every Rmd reads from and writes to `data/` (paths are relative to the project folder, so open `project.Rproj` first). The knitted `.html` next to each Rmd shows its output from our run. `data/oxford_rental_units_2026_11.pdf` is the copy of the City of Oxford report we used; `City of Oxford Rental Report.Rmd` downloads it again only if it is missing.

## Final Dataset (`data/final_tableau.csv`)

One row per rental listing (23 listings after removing duplicates; 20 with usable price and bedrooms). Key columns:

| Column | Meaning |
|---|---|
| `rent_unit_month_all_in` | Monthly rent for the whole unit, including required fees |
| `fmr_final` | HUD Fair Market Rent for that bedroom count (5+ BR: 4BR FMR + 15% per extra bedroom, HUD's rule) |
| `hud_ratio` | Rent ÷ HUD benchmark (1.0 = equal to HUD) |
| `rent_per_bed`, `hud_per_bed` | Monthly rent and benchmark per bedroom |
| `vs_dorm_per_year` | Yearly cost per student minus Miami on-campus housing |
| `vs_miami_offcampus_per_year` | Yearly cost per student minus Miami's off-campus estimate |
| `miles_to_brick`, `walk_min_to_brick` | Straight-line distance and walking time to Brick Street (Uptown) |
| `max_occupancy` | Legal maximum occupancy from City of Oxford records (14 of 23 matched) |
| `flag_*` | Data quality flags (no price, no bedrooms, suspect price, matched city record) |

Conversions: semester prices × 2 ÷ 12 months; per-person prices × bedrooms; required monthly fees added because HUD Fair Market Rent includes utilities.

## Data Issues and How We Handled Them

| Issue | Where it showed up | How we handled it |
|---|---|---|
| Missing values | Listings with no price ("Contact for details") or no bedroom count | Flagged (`flag_no_price`, `flag_no_bedrooms`) and left out of rent comparisons: 23 listings → 20 usable. LLM fields a listing didn't mention are coded `"not_stated"` instead of guessed. |
| Inconsistent formats | Prices posted per person, per semester, or per unit per month; addresses written differently across sites ("St." vs "St", unit numbers, capitalization) | Every price converted to monthly whole-unit rent (semester × 2 ÷ 12; per person × bedrooms) plus required monthly fees. Addresses standardized into `addr_key` before any join. |
| Duplicate records | The same building listed on more than one site | Matched on `addr_key`; kept one copy from the higher-priority site and logged each dropped copy in `validation_table.csv`. |
| Mismatched keys | Joining listings to City of Oxford records by address | 14 of 23 listings matched; the rest keep `max_occupancy = NA` and are flagged. 221 of 4,940 city records had a cut-off building address in the PDF (`split_ok = FALSE`); their unit address was rebuilt with a street-suffix regex. |

## Validation Rules

`Validate.Rmd` checks every listing and writes `data/validation_table.csv`:

1. Duplicate listings across sites (same address)
2. Listings with no details ("Contact for details")
3. Missing bedroom count
4. More than 4 bedrooms (no HUD benchmark)
5. Price more than 2× HUD with no stated price period
6. Website property type disagrees with LLM property type
7. Miami cost table: per-semester × 2 does not equal the annual amount

## Findings

1. **Overall:** the median listing is 5% (about $77/month) above HUD Fair Market Rent; 55% of listings are above HUD.
2. **Per student:** apartments cost $750 per bedroom vs. HUD's $690 (5% above). Houses cost $733 per bedroom vs. HUD's $512 (43% above). HUD assumes per-bedroom rent falls in larger units, but Oxford landlords charge about the same per bedroom. Every option is still $2,000–3,300 per year cheaper per student than on-campus housing.
3. **What explains it:** listings closer to Brick Street are somewhat pricier relative to HUD (r = −0.29), and units with more bedrooms are closer to HUD (r = −0.33). Bedrooms, bathrooms and square footage are highly correlated (0.82–0.88), so their effects can't be separated with this sample.
4. **Transparency:** Oxford has 4,940 permitted rental units, but only 20 had comparable public prices. Red Brick posted a price on 2 of 100 listings. 43% of Red Brick's houses have 5+ bedrooms, compared with 5% of rental units citywide.

## Limitations

- Small sample: 20 listings with usable prices (only 3 houses).
- Large local companies (Park Place, Elevate, Red Brick) do not post most prices, so the sample over-represents companies that list on rental websites.
- HUD has no benchmark above 4 bedrooms; we used HUD's own +15% per bedroom rule.
- LLM-extracted fields (price basis, period, fees) were hand-checked on a sample of 5 listings; [results].
- City of Oxford records were matched by address; 14 of 23 listings matched. 221 of 4,940 city records had an incomplete building address in the PDF.
- On-campus housing includes utilities and furniture, so the dorm comparison is not exactly like-for-like.
- Distance to Brick Street is straight-line, not actual walking route.
