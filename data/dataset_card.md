# Dataset Card: Formula 1 World Championship (1950-2024)

- **Source:** https://www.kaggle.com/datasets/rohanrao/formula-1-world-championship-1950-2020 (Kaggle, Vopani)
- **Licence:** CC0: Public Domain
- **Format:** 14 CSV files in the download, 120 columns in total
- **Size:** 701,433 rows across the 14 files (largest: lap_times 589,081; driver_standings 34,863; results 26,759)
- **Date collected:** 15 November 2026

## What one record represents
- results.csv: one driver's result in one race (26,759 rows)
- pit_stops.csv: one pit stop by one driver in one race (11,371 rows, seasons 2011 to 2024)
- races.csv: one Grand Prix (1,125 rows)
- drivers.csv: one driver (861 rows)
- constructors.csv: one team (212 rows)
- circuits.csv: one circuit (77 rows)
- status.csv: one finishing status, such as "Finished" or "Engine" (139 rows)

## Files in scope (7 of 14)
circuits, constructors, drivers (anonymised), races, status, results, pit_stops.

## Files left out, and why
- constructor_standings, driver_standings, constructor_results: they hold values that can be calculated from results, so storing them would duplicate data.
- lap_times: 589,081 rows, too large to upload through the browser, and no planned feature uses it.
- qualifying and sprint_results: outside the project scope (race results and pit stops only).
- seasons: holds only a year and a web link; the year is already in races.

## Anonymisation
data/raw/drivers.csv differs from the downloaded file. The columns forename, surname, driverRef, code, dob, url and number were removed because they identify real people. driverId and nationality were kept, and a driver_code (D001, D002, ...) was added. 861 rows before and after. All other files are exactly as downloaded. The original drivers.csv is kept locally and is not published.
Limitation: driverId is the same number used in the public Kaggle dataset, so a driver could in theory be re-identified by matching results with public records. The data is pseudonymised, not fully anonymous.

## Quality report (counts only; nothing has been fixed)
**Duplicate rows:** 0 in all 14 files.

**Missing values written as \N (rows missing, out of the file's total):**
- drivers (original file): number 802 of 861; code 757 of 861
- races: time 731; fp1_date 1,035; fp1_time 1,057; fp2_date 1,035; fp2_time 1,057; fp3_date 1,053; fp3_time 1,072; quali_date 1,035; quali_time 1,057; sprint_date 1,107; sprint_time 1,110 (of 1,125)
- results: number 6; position 10,953; time 19,079; milliseconds 19,079; fastestLap 18,507; rank 18,249; fastestLapTime 18,507; fastestLapSpeed 18,507 (of 26,759)
- No missing values in circuits, constructors, pit_stops, status

**Values stored as text that should be numbers, times or dates:**
- pit_stops.duration: 517 of 11,371 values are in minutes:seconds format; the rest are decimal seconds
- pit_stops.time: time of day stored as text (for example 17:05:23)
- results.time: mixes two meanings in one text column: 1,128 full race times and 6,552 gaps starting with "+"; 19,079 are missing
- races: date columns are stored as text

**Inconsistent values:**
- drivers.nationality (original file): 43 distinct values; "Argentine" (24 rows) and "Argentinian " (1 row, with a trailing space) are the same nationality
  - results: 91 rows repeat a (raceId, driverId) pair that already appeared, all in seasons 1950 to 1978 (for example 1953: 16, 1954: 17, 1955: 18). So that pair is not a unique key; resultId identifies a result. No repeats occur in 2011 to 2024.
- pit_stops: 0 duplicate (raceId, driverId, stop) combinations, so that combination is a valid key
- results: 82 classified rows share a finishing position with another driver in the same race, all in seasons 1950 to 1961 ("shared drives", where two drivers shared one car). positionOrder repeats in 123 rows (1950 to 1964) for the same reason. The duplicate-position trigger will therefore apply to new results only.

**Checks behind the planned validation rules:**
- pit_stops.milliseconds: 0 values of zero or less
- pit_stops.lap: 0 stops on a lap beyond the longest race distance (maximum laps in results) for that race
- races: 0 repeated (year, round) combinations
- status: 0 repeated status names

  - races: 0 repeated (year, round) pairs; status: 0 repeated status texts
- results: 91 rows repeat a (raceId, driverId) pair (seasons 1950 to 1978)
- results: 123 rows repeat a (raceId, positionOrder) pair and 82 repeat a (raceId, position) pair among classified drivers; all of them are in seasons 1950 to 1964, none from 1965 onward
