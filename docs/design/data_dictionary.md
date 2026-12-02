# Data Dictionary (logical design)

Matches `docs/design/erd.png`. Oracle data types and sizes are added in Phase IV.

**Key:** PK = primary key · FK = foreign key · Req = value required (NOT NULL) · Unique = no two rows may share the value

---

## CIRCUIT
One row per race track.

| Column | Key | Meaning | Req | Unique |
|---|---|---|---|---|
| circuit_id | PK | Identifier of the circuit (from `circuits.csv`) | Yes | Yes |
| name | | Official circuit name, e.g. Bahrain International Circuit | Yes | No |
| location | | Town or area where the circuit is, e.g. Sakhir | Yes | No |
| country | | Country of the circuit | Yes | No |

## DRIVER
One row per driver (anonymised).

| Column | Key | Meaning | Req | Unique |
|---|---|---|---|---|
| driver_id | PK | Identifier of the driver (from `drivers.csv`) | Yes | Yes |
| driver_code | | Anonymised code made by the anonymisation script, e.g. D830 | Yes | Yes |
| nationality | | Driver's nationality, e.g. Dutch | Yes | No |

## CONSTRUCTOR
One row per team.

| Column | Key | Meaning | Req | Unique |
|---|---|---|---|---|
| constructor_id | PK | Identifier of the team (from `constructors.csv`) | Yes | Yes |
| name | | Team name, e.g. Red Bull | Yes | No |
| nationality | | Nationality the team is registered under | Yes | No |

## RESULT_STATUS
Lookup of how a driver's race ended.

| Column | Key | Meaning | Req | Unique |
|---|---|---|---|---|
| status_id | PK | Identifier of the status (from `status.csv`) | Yes | Yes |
| status | | Description, e.g. Finished, Accident, Disqualified, +1 Lap | Yes | Yes |

## RACE
One row per Grand Prix.

| Column | Key | Meaning | Req | Unique |
|---|---|---|---|---|
| race_id | PK | Identifier of the race (from `races.csv`) | Yes | Yes |
| season_year | | Championship season, e.g. 2023 | Yes | With round_no |
| round_no | | Round number within the season, e.g. 1 | Yes | With season_year |
| circuit_id | FK → CIRCUIT | Circuit where the race was held | Yes | No |
| name | | Race name, e.g. Bahrain Grand Prix | Yes | No |
| race_date | | Date of the race | Yes | No |
| race_time | | Start time of the race (missing for most older races) | No | No |

Unique together: (season_year, round_no). A season cannot have two rounds with the same number.

## RESULT
One row per driver per race: the final classification.

| Column | Key | Meaning | Req | Unique |
|---|---|---|---|---|
| result_id | PK | Identifier of the result (from `results.csv`) | Yes | Yes |
| race_id | FK → RACE | Race this result belongs to | Yes | No |
| driver_id | FK → DRIVER | Driver who took part | Yes | No |
| constructor_id | FK → CONSTRUCTOR | Team the driver raced for in this race | Yes | No |
| status_id | FK → RESULT_STATUS | How the driver's race ended | Yes | No |
| grid_position | | Starting position on the grid (0 = started from the pit lane) | Yes | No |
| finish_position | | Official finishing place. Empty when the driver was not classified (e.g. retired). | No | Among classified drivers in a race (enforced by trigger) |
| position_order | | Order used to rank every entry, classified or not. Never empty. | Yes | No (shared drives in 1950–1964 repeat it) |
| points | | Championship points scored in this race | Yes | No |
| laps | | Number of laps completed | Yes | No |
| race_time_ms | | Total race time in milliseconds (only for drivers who finished on the lead lap) | No | No |
| fastest_lap_no | | Lap on which the driver set their fastest lap | No | No |
| fastest_lap_rank | | Rank of the driver's fastest lap among all drivers in the race | No | No |
| fastest_lap_time | | Driver's fastest lap time, in seconds | No | No |

Rules for PL/SQL:
- Two classified drivers cannot share a `finish_position` in the same race. The duplicate-position trigger enforces this for new results and ignores rows where `finish_position` is empty.
- Historical exception: 82 classified results in 1950–1961 share a position because two drivers shared one car ("shared drives"). These rows are loaded as they are; the trigger is applied to results entered through `record_result`, not to the historical load.
- `points` cannot be negative.
- Every change to a row is written to AUDIT_LOG.

## PIT_STOP
One row per pit stop.

| Column | Key | Meaning | Req | Unique |
|---|---|---|---|---|
| race_id | PK, FK → RACE | Race in which the stop happened | Yes | With driver_id, stop_no |
| driver_id | PK, FK → DRIVER | Driver who stopped | Yes | With race_id, stop_no |
| stop_no | PK | Stop number for that driver in that race (1, 2, 3 …) | Yes | With race_id, driver_id |
| lap_no | | Lap on which the stop happened | Yes | No |
| duration_ms | | Time spent in the pit lane, in milliseconds | Yes | No |

Rules for PL/SQL (pit-stop validation trigger):
- `duration_ms` must be greater than 0.
- `lap_no` must be between 1 and the number of laps in the race.

Pit-stop data only exists from 2011 onwards.

## AUDIT_LOG
History of every correction to RESULT, written by the audit trigger.

| Column | Key | Meaning | Req | Unique |
|---|---|---|---|---|
| audit_id | PK | Identifier of the log entry | Yes | Yes |
| result_id | | Result that was changed. Recorded but **not** enforced as a FK, so the history survives if the result is deleted. | Yes | No |
| action | | `INSERT`, `UPDATE` or `DELETE` | Yes | No |
| column_name | | Column that changed, e.g. finish_position (empty for INSERT/DELETE) | No | No |
| old_value | | Value before the change (empty on INSERT) | No | No |
| new_value | | Value after the change (empty on DELETE) | No | No |
| changed_by | | Database user who made the change | Yes | No |
| changed_at | | Date and time of the change | Yes | No |

---

## Relationships

| Parent | Child | Cardinality | Optionality | Meaning |
|---|---|---|---|---|
| CIRCUIT | RACE | 1 : many | Each race has exactly one circuit; a circuit hosts zero or more races | Circuit hosts races |
| RACE | RESULT | 1 : many | Each result has exactly one race; a race has zero or more results | Race has results |
| DRIVER | RESULT | 1 : many | Each result has exactly one driver; a driver has zero or more results | Driver achieves results |
| CONSTRUCTOR | RESULT | 1 : many | Each result has exactly one constructor; a constructor has zero or more results | Team enters drivers |
| RESULT_STATUS | RESULT | 1 : many | Each result has exactly one status; a status applies to zero or more results | Status classifies results |
| RACE | PIT_STOP | 1 : many | Each pit stop has exactly one race; a race has zero or more stops | Race has pit stops |
| DRIVER | PIT_STOP | 1 : many | Each pit stop has exactly one driver; a driver makes zero or more stops | Driver makes pit stops |
| RESULT | AUDIT_LOG | 1 : many (not enforced) | Each log entry refers to one result; a result has zero or more log entries | Corrections are logged |
