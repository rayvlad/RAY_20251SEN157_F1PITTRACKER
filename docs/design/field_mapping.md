# Field Mapping: raw fields to 3NF tables

Every column of the 7 raw files in data/raw/ is either mapped to a target table and column, or dropped with a reason.
Target names are for the logical design; Oracle data types are added in Phase IV.
Row counts for missing values come from the quality report in data/dataset_card.md.

## circuits.csv (9 columns)

| Raw field | Target table.column | Conversion or reason |
|---|---|---|
| circuitId | CIRCUIT.circuit_id | text to number |
| circuitRef | dropped | a code that repeats the name |
| name | CIRCUIT.name | none |
| location | CIRCUIT.location | none |
| country | CIRCUIT.country | none |
| lat | dropped | no planned feature uses coordinates |
| lng | dropped | no planned feature uses coordinates |
| alt | dropped | no planned feature uses coordinates |
| url | dropped | web link, not needed |

## constructors.csv (5 columns)

| Raw field | Target table.column | Conversion or reason |
|---|---|---|
| constructorId | CONSTRUCTOR.constructor_id | text to number |
| constructorRef | dropped | a code that repeats the name |
| name | CONSTRUCTOR.name | none |
| nationality | CONSTRUCTOR.nationality | none |
| url | dropped | web link, not needed |

## drivers.csv (9 columns in the original download)

| Raw field | Target table.column | Conversion or reason |
|---|---|---|
| driverId | DRIVER.driver_id | text to number |
| driverRef | dropped | identifies real people (anonymisation approved by the instructor) |
| number | dropped | identifies real people (802 of 861 values also missing) |
| code | dropped | identifies real people (757 of 861 values also missing) |
| forename | dropped | identifies real people |
| surname | dropped | identifies real people |
| dob | dropped | identifies real people |
| nationality | DRIVER.nationality | remove the trailing space in "Argentinian " and unify it with "Argentine" in Phase IV |
| url | dropped | identifies real people |
| (new, not in the download) | DRIVER.driver_code | added by my anonymisation script (D001, D002, ...) |

## races.csv (18 columns)

| Raw field | Target table.column | Conversion or reason |
|---|---|---|
| raceId | RACE.race_id | text to number |
| year | RACE.season_year | text to number |
| round | RACE.round_no | text to number |
| circuitId | RACE.circuit_id (foreign key to CIRCUIT) | text to number |
| name | RACE.name | none |
| date | RACE.race_date | text to DATE |
| time | RACE.race_time | text to time of day; 731 of 1,125 missing |
| url | dropped | web link, not needed |
| fp1_date | dropped | 1,035 of 1,125 missing |
| fp1_time | dropped | 1,057 of 1,125 missing |
| fp2_date | dropped | 1,035 of 1,125 missing |
| fp2_time | dropped | 1,057 of 1,125 missing |
| fp3_date | dropped | 1,053 of 1,125 missing |
| fp3_time | dropped | 1,072 of 1,125 missing |
| quali_date | dropped | 1,035 of 1,125 missing |
| quali_time | dropped | 1,057 of 1,125 missing |
| sprint_date | dropped | 1,107 of 1,125 missing |
| sprint_time | dropped | 1,110 of 1,125 missing |

## results.csv (18 columns)

| Raw field | Target table.column | Conversion or reason |
|---|---|---|
| resultId | RESULT.result_id | text to number |
| raceId | RESULT.race_id (foreign key to RACE) | text to number |
| driverId | RESULT.driver_id (foreign key to DRIVER) | text to number |
| constructorId | RESULT.constructor_id (foreign key to CONSTRUCTOR) | text to number |
| number | dropped | a car number is publicly tied to one driver, the same reason drivers.number was removed |
| grid | RESULT.grid_position | text to number |
| position | RESULT.finish_position | text to number; 10,953 of 26,759 missing (unclassified drivers) ; 82 repeated race-and-position pairs among classified drivers, all in seasons 1950 to 1961 |
| positionText | dropped | repeats position and status information |
| positionOrder | RESULT.position_order | text to number; never missing, but not unique within a race (123 repeats, all in seasons 1950 to 1964), so it cannot be a unique key |
| points | RESULT.points | text to number |
| laps | RESULT.laps | text to number |
| time | dropped | mixes 1,128 full race times with 6,552 "+gap" values; 19,079 missing |
| milliseconds | RESULT.race_time_ms | text to number; 19,079 missing |
| fastestLap | RESULT.fastest_lap_no | text to number; 18,507 missing |
| rank | RESULT.fastest_lap_rank | text to number; 18,249 missing |
| fastestLapTime | RESULT.fastest_lap_time | text (minutes:seconds) to number; 18,507 missing |
| fastestLapSpeed | dropped | average speed of the fastest lap; no planned feature uses it; 18,507 missing |
| statusId | RESULT.status_id (foreign key to RESULT_STATUS) | text to number |

## status.csv (2 columns)

| Raw field | Target table.column | Conversion or reason |
|---|---|---|
| statusId | RESULT_STATUS.status_id | text to number |
| status | RESULT_STATUS.status | none |

## pit_stops.csv (7 columns)

| Raw field | Target table.column | Conversion or reason |
|---|---|---|
| raceId | PIT_STOP.race_id (foreign key to RACE) | text to number |
| driverId | PIT_STOP.driver_id (foreign key to DRIVER) | text to number |
| stop | PIT_STOP.stop_no | text to number |
| lap | PIT_STOP.lap_no | text to number |
| time | dropped | time of day of the stop; no planned feature uses it |
| duration | dropped | repeats milliseconds as text, and 517 of 11,371 values use a different (minutes:seconds) format |
| milliseconds | PIT_STOP.duration_ms | text to number; never missing |

## Not loaded from any file

| Target table | Why |
|---|---|
| AUDIT_LOG | filled by the audit trigger when a result is corrected |
