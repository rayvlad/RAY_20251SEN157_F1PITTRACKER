# Normalization: UNF to 3NF

Source: the 7 raw files in data/raw/. I built the UNF record myself by joining the raw files on their ID columns
(raceId, circuitId, driverId, constructorId, statusId). The rows below are the first three finishers of the first
2023 race (raceId 1098, Bahrain Grand Prix). Driver codes are the anonymised ones. All three drivers made 2 pit
stops, so each result expands to 2 rows at 1NF.

## UNF: one result per race, with the pit stops as a list

| raceId | resultId | race | circuitId | circuit | location | country | driverId | driver | driver nationality | constructorId | constructor | constructor nationality | statusId | status | grid | position | points | laps | pit stops (stop/lap/duration) |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1098 | 25846 | 2023 R1 Bahrain GP | 3 | Bahrain International Circuit | Sakhir | Bahrain | 830 | D830 | Dutch | 9 | Red Bull | Austrian | 1 | Finished | 1 | 1 | 25 | 57 | 1/14/24.289, 2/36/24.910 |
| 1098 | 25847 | 2023 R1 Bahrain GP | 3 | Bahrain International Circuit | Sakhir | Bahrain | 815 | D815 | Mexican | 9 | Red Bull | Austrian | 1 | Finished | 2 | 2 | 18 | 57 | 1/17/24.264, 2/34/25.091 |
| 1098 | 25848 | 2023 R1 Bahrain GP | 3 | Bahrain International Circuit | Sakhir | Bahrain | 4 | D004 | Spanish | 117 | Aston Martin | British | 1 | Finished | 5 | 3 | 15 | 57 | 1/14/25.800, 2/34/24.869 |

Problem: the last column holds a list of pit stops inside one cell. This is a repeating group.

## 1NF: one row per pit stop

Every column of the UNF record is kept. The table shows the key columns and the new pit-stop columns; the other
columns (race, circuit, location, country, driver, nationalities, constructor, status, grid, position, points,
laps) repeat unchanged on every row.

| raceId | driverId | resultId | constructorId | circuitId | statusId | position | stop | lap | duration |
|---|---|---|---|---|---|---|---|---|---|
| 1098 | 830 | 25846 | 9 | 3 | 1 | 1 | 1 | 14 | 24.289 |
| 1098 | 830 | 25846 | 9 | 3 | 1 | 1 | 2 | 36 | 24.910 |
| 1098 | 815 | 25847 | 9 | 3 | 1 | 2 | 1 | 17 | 24.264 |
| 1098 | 815 | 25847 | 9 | 3 | 1 | 2 | 2 | 34 | 25.091 |
| 1098 | 4 | 25848 | 117 | 3 | 1 | 3 | 1 | 14 | 25.800 |

(First 5 of the 6 rows these three results produce.)

Change: I removed the repeating group by giving each pit stop its own row, so every cell holds one value.
Key: (raceId, driverId, stop).

Note: a result with no pit stop (every race before 2011) would have no row at this stage, and its result would be
lost. This is one reason RESULT is separated from PIT_STOP at 2NF. In the raw data, 91 rows in results repeat a (raceId, driverId) pair, all in seasons 1950 to 1978, so resultId, not that pair, identifies a result.

## 2NF: remove partial dependencies

The key at 1NF is (raceId, driverId, stop). Only lap and duration depend on all three parts, so only they stay with it.

PIT_STOP (key: raceId, driverId, stop)

| raceId | driverId | stop | lap | duration |
|---|---|---|---|---|
| 1098 | 830 | 1 | 14 | 24.289 |
| 1098 | 830 | 2 | 36 | 24.910 |
| 1098 | 815 | 1 | 17 | 24.264 |
| 1098 | 815 | 2 | 34 | 25.091 |
| 1098 | 4 | 1 | 14 | 25.800 |

RESULT (key: resultId)

| resultId | raceId | driverId | constructorId | constructor | constructor nationality | statusId | status | grid | position | points | laps |
|---|---|---|---|---|---|---|---|---|---|---|---|
| 25846 | 1098 | 830 | 9 | Red Bull | Austrian | 1 | Finished | 1 | 1 | 25 | 57 |
| 25847 | 1098 | 815 | 9 | Red Bull | Austrian | 1 | Finished | 2 | 2 | 18 | 57 |
| 25848 | 1098 | 4 | 117 | Aston Martin | British | 1 | Finished | 5 | 3 | 15 | 57 |

RACE (key: raceId)

| raceId | race | circuitId | circuit | location | country |
|---|---|---|---|---|---|
| 1098 | 2023 R1 Bahrain GP | 3 | Bahrain International Circuit | Sakhir | Bahrain |

(Only one race appears because these results all come from the same race.)

DRIVER (key: driverId)

| driverId | driver | nationality |
|---|---|---|
| 830 | D830 | Dutch |
| 815 | D815 | Mexican |
| 4 | D004 | Spanish |

Changes:
- Circuit, location and country depend only on the race, which is part of the key, so they moved to RACE (partial dependency).
- Constructor, status, grid, position, points and laps belong to one result (resultId), not to a pit stop, so they moved to RESULT (partial dependency).
- Driver nationality depends only on the driver, so it moved to DRIVER (partial dependency).

## 3NF: remove transitive dependencies

CIRCUIT (key: circuitId)

| circuitId | circuit | location | country |
|---|---|---|---|
| 3 | Bahrain International Circuit | Sakhir | Bahrain |

CONSTRUCTOR (key: constructorId)

| constructorId | constructor | nationality |
|---|---|---|
| 9 | Red Bull | Austrian |
| 117 | Aston Martin | British |

RESULT_STATUS (key: statusId)

| statusId | status |
|---|---|
| 1 | Finished |
| 2 | Disqualified |
| 3 | Accident |
| 4 | Collision |

RACE after 3NF (key: raceId; circuitId is a foreign key to CIRCUIT)

| raceId | race | circuitId |
|---|---|---|
| 1098 | 2023 R1 Bahrain GP | 3 |

RESULT after 3NF (key: resultId; foreign keys to RACE, DRIVER, CONSTRUCTOR and RESULT_STATUS)

| resultId | raceId | driverId | constructorId | statusId | grid | position | points | laps |
|---|---|---|---|---|---|---|---|---|
| 25846 | 1098 | 830 | 9 | 1 | 1 | 1 | 25 | 57 |
| 25847 | 1098 | 815 | 9 | 1 | 2 | 2 | 18 | 57 |
| 25848 | 1098 | 4 | 117 | 1 | 5 | 3 | 15 | 57 |

Changes:
- Circuit, location and country depend on the circuit, not on the race, so they moved from RACE to CIRCUIT (transitive dependency).
- Constructor name and nationality depend on constructorId, not on the result, so they moved from RESULT to CONSTRUCTOR (transitive dependency).
- The status text depends on statusId, not on the result, so it moved from RESULT to RESULT_STATUS (transitive dependency).

## Nationality

DRIVER and CONSTRUCTOR each keep nationality as a plain column. I did not add a NATIONALITY table because it would
add a table for 43 values without changing any rule. The spelling problem in the raw data ("Argentine" and
"Argentinian ") is recorded in the dataset card and will be cleaned in Phase IV.

## Final tables
From the raw data (7 tables): CIRCUIT, CONSTRUCTOR, DRIVER, RESULT_STATUS, RACE, RESULT, PIT_STOP.

Filled by the database (1 table): AUDIT_LOG. The audit trigger writes one row for every correction to RESULT. It does not come from the raw files, and it is in 3NF because every column depends only on audit_id.

Total: 8 tables. The logical ERD is in `erd.png` and every column is described in `data_dictionary.md`.
