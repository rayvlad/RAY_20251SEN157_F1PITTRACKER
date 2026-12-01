# Normalization: UNF to 3NF

Source: the 7 raw files in data/raw/. I built the UNF record myself by joining the raw files on their ID columns
(race, circuit, driver, constructor, result and status). Rows below are the first five finishers of the first 2023
race (Bahrain Grand Prix). Driver codes are the anonymised ones.

## UNF: one result per race, with the pit stops as a list

| race | circuit | location | country | driver | driver nationality | constructor | constructor nationality | grid | position | points | laps | status | pit stops (stop/lap/duration) |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 2023 R1 Bahrain GP | Bahrain International Circuit | Sakhir | Bahrain | D830 | Dutch | Red Bull | Austrian | 1 | 1 | 25 | 57 | Finished | 1/14/24.289, 2/36/24.910 |
| 2023 R1 Bahrain GP | Bahrain International Circuit | Sakhir | Bahrain | D815 | Mexican | Red Bull | Austrian | 2 | 2 | 18 | 57 | Finished | 1/17/24.264, 2/34/25.091 |
| 2023 R1 Bahrain GP | Bahrain International Circuit | Sakhir | Bahrain | D004 | Spanish | Aston Martin | British | 5 | 3 | 15 | 57 | Finished | 1/14/25.800, 2/34/24.869 |

Problem: the last column holds a list of pit stops inside one cell. This is a repeating group.

## 1NF: one row per pit stop

| race | circuit | country | driver | constructor | position | stop | lap | duration |
|---|---|---|---|---|---|---|---|---|
| 2023 R1 Bahrain GP | Bahrain International Circuit | Bahrain | D830 | Red Bull | 1 | 1 | 14 | 24.289 |
| 2023 R1 Bahrain GP | Bahrain International Circuit | Bahrain | D830 | Red Bull | 1 | 2 | 36 | 24.910 |
| 2023 R1 Bahrain GP | Bahrain International Circuit | Bahrain | D815 | Red Bull | 2 | 1 | 17 | 24.264 |
| 2023 R1 Bahrain GP | Bahrain International Circuit | Bahrain | D815 | Red Bull | 2 | 2 | 34 | 25.091 |
| 2023 R1 Bahrain GP | Bahrain International Circuit | Bahrain | D004 | Aston Martin | 3 | 1 | 14 | 25.800 |

Change: I removed the repeating group by giving each pit stop its own row, so every cell holds one value.
Key: (race, driver, stop).

## 2NF: remove partial dependencies

The key is (race, driver, stop). Only lap and duration depend on all three parts.

PIT_STOP (key: race, driver, stop)

| race | driver | stop | lap | duration |
|---|---|---|---|---|
| 2023 R1 Bahrain GP | D830 | 1 | 14 | 24.289 |
| 2023 R1 Bahrain GP | D830 | 2 | 36 | 24.910 |
| 2023 R1 Bahrain GP | D815 | 1 | 17 | 24.264 |

RESULT (key: race, driver)

| race | driver | constructor | constructor nationality | grid | position | points | laps | status |
|---|---|---|---|---|---|---|---|---|
| 2023 R1 Bahrain GP | D830 | Red Bull | Austrian | 1 | 1 | 25 | 57 | Finished |
| 2023 R1 Bahrain GP | D815 | Red Bull | Austrian | 2 | 2 | 18 | 57 | Finished |
| 2023 R1 Bahrain GP | D004 | Aston Martin | British | 5 | 3 | 15 | 57 | Finished |

RACE (key: race)

| race | circuit | location | country |
|---|---|---|---|
| 2023 R1 Bahrain GP | Bahrain International Circuit | Sakhir | Bahrain |

DRIVER (key: driver)

| driver | nationality |
|---|---|
| D830 | Dutch |
| D815 | Mexican |
| D004 | Spanish |
| D832 | Spanish |
| D001 | British |

Changes:
- The circuit details depend only on the race, which is part of the key, so they moved to RACE (partial dependency).
- Position, grid, points and constructor depend on (race, driver) but not on the stop, so they moved to RESULT (partial dependency).
- Driver nationality depends only on the driver, so it moved to DRIVER (partial dependency).

## 3NF: remove transitive dependencies

CIRCUIT (key: circuit)

| circuit | location | country |
|---|---|---|
| Bahrain International Circuit | Sakhir | Bahrain |

CONSTRUCTOR (key: constructor)

| constructor | nationality |
|---|---|
| Red Bull | Austrian |
| Aston Martin | British |
| Ferrari | Italian |
| Mercedes | German |

STATUS (key: status)

| status |
|---|
| Finished |

Changes:
- Location and country depend on the circuit, not on the race, so they moved from RACE to CIRCUIT (transitive dependency).
- Constructor nationality depends on the constructor, not on the result, so it moved from RESULT to CONSTRUCTOR (transitive dependency).
- The status text depends on the status ID, not on the result, so it moved to STATUS (transitive dependency).

## Final tables
RACE, CIRCUIT, DRIVER, CONSTRUCTOR, STATUS, RESULT, PIT_STOP (7 tables).
