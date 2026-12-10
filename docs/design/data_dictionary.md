# Data Dictionary (Phase IV: physical design)

**Project:** F1 Race Results and Pit-Stop Strategy Tracker
**Student:** Shimwa Ray Vladan · 20251SEN157 · Group Tuesday
**PDB:** `tue_20251sen157_ray_f1pit_db` · **Schema:** `ray_admin`
**Tablespaces:** tables in `F1PIT_DATA`, all indexes in `F1PIT_IDX`

This extends the Phase II logical dictionary with:
- Oracle data types and sizes
- named constraints and delete rules
- indexes and views

It matches `database/ddl/01_create_tables.sql`, `02_constraints.sql` and the ERD in `erd.png` exactly.

---

## 1. Tables at a glance

| # | Table | Stores | Rows after load | Source |
|---|---|---|---|---|
| 1 | CIRCUIT | A race track | 77 | circuits.csv |
| 2 | DRIVER | A driver (anonymised: code and nationality only) | 861 | drivers.csv |
| 3 | CONSTRUCTOR | A team | 212 | constructors.csv |
| 4 | RESULT_STATUS | How a driver's race ended (Finished, Engine, +1 Lap …) | 139 | status.csv |
| 5 | RACE | One Grand Prix | 1,125 | races.csv |
| 6 | RESULT | One driver's result in one race (main event) | 26,759 | results.csv |
| 7 | PIT_STOP | One pit stop by one driver in one race (2011–2024) | 11,371 | pit_stops.csv |
| 8 | AUDIT_LOG | A correction made to a result | 0 until the trigger phase | trigger |

**Naming conventions:**
- `pk_<table>`, `fk_<child>_<parent>`, `uq_<table>_<column>`, `ck_<table>_<column>`, `idx_<table>_<column>`, `vw_<purpose>`
- `nn_<table>_<column>` for NOT NULL, `seq_<table>` for sequences
- the view constraints are also named: `ro_vw_race_results`, `ck_vw_classified_results`

No constraint has a system name (`SYS_C…`): every NOT NULL is named, and new ids come from a sequence DEFAULT instead of IDENTITY, which would create an unnamed NOT NULL.

**Why these keys:**
- **Surrogate keys from the source.** CIRCUIT, DRIVER, CONSTRUCTOR, RESULT_STATUS, RACE and RESULT use the numeric ids from the Kaggle files (`circuitId`, `raceId` …). They are short, never change, and are what links the files together, so keeping them means results and pit stops still point to the right race. New rows get the next number from a sequence (`DEFAULT seq_<table>.NEXTVAL`); `07_load_tables.sql` moves each sequence past the highest loaded id.
- **Natural values stay protected by UNIQUE:**
  - circuit name, team name, status text, driver code
  - (season, round)
- **PIT_STOP uses a natural composite key** `(race_id, driver_id, stop_no)`. A stop is identified by the race, the driver and its number, and the profile found 0 duplicates of this combination.

**Text sizes:** text columns use `VARCHAR2(n CHAR)` (character length, not bytes). Names such as "Autódromo José Carlos Pace" need more than one byte per letter in UTF-8. Each size is the longest value in the file plus room, e.g. the longest circuit name is 37 characters → 60.

---

## 2. Table definitions

### 2.1 CIRCUIT

**Purpose:** a race track where Grands Prix are held.
**Normalization:**
- In the raw files, the circuit name, location and country were repeated on every race. They depend on the circuit, not on the race, so they are stored once here.
- Every column depends only on `circuit_id`, so the table is in 3NF.

**Keys:** `circuit_id` (source id). `name` is UNIQUE: two circuits never share a name.

| Column | Data type | Null? | Constraint | Why / description |
|---|---|---|---|---|
| circuit_id | NUMBER(6) | No | `pk_circuit`; DEFAULT `seq_circuit.NEXTVAL` | Identifier of the circuit (77 in the data). |
| name | VARCHAR2(60 CHAR) | No | `nn_circuit_name`; `uq_circuit_name` | Official name, e.g. Bahrain International Circuit. Unique so a circuit cannot be entered twice. |
| location | VARCHAR2(40 CHAR) | No | `nn_circuit_location` | Town or area, e.g. Sakhir. |
| country | VARCHAR2(30 CHAR) | No | `nn_circuit_country` | Country. "United States" was merged into "USA" while cleaning (1 row). |

### 2.2 DRIVER

**Purpose:** a driver, anonymised (see `data/dataset_card.md`).
**Normalization:** the driver's attributes were repeated on every result in the raw data; stored once here. Every column depends only on `driver_id` (3NF).
**Keys:** `driver_id` (source id). `driver_code` is UNIQUE because it is how a driver is shown in every report.

| Column | Data type | Null? | Constraint | Why / description |
|---|---|---|---|---|
| driver_id | NUMBER(6) | No | `pk_driver`; DEFAULT `seq_driver.NEXTVAL` | Identifier of the driver (861). |
| driver_code | VARCHAR2(5) | No | `nn_driver_driver_code`; `uq_driver_driver_code`; `ck_driver_driver_code` (`^D[0-9]{3,4}$`) | Code made by the anonymisation script (D001 …). The CHECK stops a real name or a 3-letter racing code (e.g. HAM) from being stored, which would undo the anonymisation. |
| nationality | VARCHAR2(30 CHAR) | No | `nn_driver_nationality` | e.g. Dutch. "Argentinian " (trailing space) was merged into "Argentine" while cleaning. |

### 2.3 CONSTRUCTOR

**Purpose:** a team that enters cars.
**Normalization:** team name and nationality depend only on the team (3NF).
**Keys:** `constructor_id` (source id); `name` is UNIQUE.

| Column | Data type | Null? | Constraint | Why / description |
|---|---|---|---|---|
| constructor_id | NUMBER(6) | No | `pk_constructor`; DEFAULT `seq_constructor.NEXTVAL` | Identifier of the team (212). |
| name | VARCHAR2(50 CHAR) | No | `nn_constructor_name`; `uq_constructor_name` | Team name, e.g. Red Bull. Unique: the same team must not be entered twice. |
| nationality | VARCHAR2(30 CHAR) | No | `nn_constructor_nationality` | Country the team is registered under. |

### 2.4 RESULT_STATUS

**Purpose:** a lookup of how a driver's race ended.
**Normalization:**
- The status text would otherwise repeat on 26,759 results.
- Storing it once removes the transitive dependency `result → status_id → status`.

**Keys:** `status_id` (source id); `status` is UNIQUE.

| Column | Data type | Null? | Constraint | Why / description |
|---|---|---|---|---|
| status_id | NUMBER(4) | No | `pk_result_status`; DEFAULT `seq_result_status.NEXTVAL` | Identifier of the status (139). |
| status | VARCHAR2(30 CHAR) | No | `nn_result_status_status`; `uq_result_status_status` | e.g. Finished, Accident, +1 Lap. Unique so one meaning has one id. |

### 2.5 RACE

**Purpose:** one Grand Prix.
**Normalization:**
- The circuit details are in CIRCUIT, referenced by `circuit_id`. The 11 practice, qualifying and sprint date/time columns of `races.csv` were dropped (mostly empty, out of scope).
- Every remaining column depends only on `race_id` (3NF).

**Keys:** `race_id` (source id). `(season_year, round_no)` is UNIQUE: a season cannot have two rounds with the same number.

| Column | Data type | Null? | Constraint | Why / description |
|---|---|---|---|---|
| race_id | NUMBER(6) | No | `pk_race`; DEFAULT `seq_race.NEXTVAL` | Identifier of the race (1,125). |
| season_year | NUMBER(4) | No | `nn_race_season_year`; `ck_race_season_year` (1950–2100); part of `uq_race_season_round` | Championship season. The championship started in 1950, so an earlier year is a typing error. |
| round_no | NUMBER(2) | No | `nn_race_round_no`; `ck_race_round_no` (1–30); part of `uq_race_season_round` | Round in the season. The longest season so far has 24 rounds. |
| circuit_id | NUMBER(6) | No | `nn_race_circuit_id`; `fk_race_circuit` (NO ACTION) | Where the race was held. |
| name | VARCHAR2(60 CHAR) | No | `nn_race_name` | e.g. Bahrain Grand Prix. |
| race_date | DATE | No | `nn_race_race_date`; `ck_race_race_date` (year = season_year) | Date of the race, converted from text `YYYY-MM-DD`. The CHECK stops a race being dated in another season. |
| race_time | VARCHAR2(8) | Yes | `ck_race_race_time` (`HH24:MI:SS`) | Start time. Oracle has no time-only type, so it is text with a format check. Empty for 731 races (mostly before 2005). |

### 2.6 RESULT

**Purpose:** one driver's final classification in one race. This is the main fact table.
**Normalization:**
- Race, driver, team and status details are in their own tables, referenced by id.
- `positionText` and `time` were dropped: they repeat other columns or mix two meanings.
- Every column depends only on `result_id` (3NF).

**Keys:** `result_id` (source id).
- `(race_id, driver_id)` is **not** unique: in 1950–1978 a driver sometimes drove two cars in one race (91 rows).
- `(race_id, finish_position)` is **not** unique: see the **shared-drive exception** below.

| Column | Data type | Null? | Constraint | Why / description |
|---|---|---|---|---|
| result_id | NUMBER(8) | No | `pk_result`; DEFAULT `seq_result.NEXTVAL` | Identifier of the result (26,759). |
| race_id | NUMBER(6) | No | `nn_result_race_id`; `fk_result_race` (**ON DELETE CASCADE**) | Race of the result. |
| driver_id | NUMBER(6) | No | `nn_result_driver_id`; `fk_result_driver` (NO ACTION) | Driver. |
| constructor_id | NUMBER(6) | No | `nn_result_constructor_id`; `fk_result_constructor` (NO ACTION) | Team the driver raced for in this race. |
| status_id | NUMBER(4) | **Yes** | `fk_result_result_status` (**ON DELETE SET NULL**) | How the race ended. Nullable so the result survives if its status label is removed (it shows "Unknown" in `vw_race_results`). All loaded rows have a status. |
| grid_position | NUMBER(2) | No | `nn_result_grid_position`; `ck_result_grid_position` (≥ 0) | Starting place; 0 = started from the pit lane. |
| finish_position | NUMBER(2) | Yes | `ck_result_finish_position` (≥ 1) | Official place. Empty when not classified (10,953 rows). |
| position_order | NUMBER(2) | No | `nn_result_position_order`; `ck_result_position_order` (≥ 1) | Order of every entry, classified or not. |
| points | NUMBER(5,2) | No | `nn_result_points`; DEFAULT 0; `ck_result_points` (≥ 0) | Championship points. Two decimals because some races gave half or shared points (0.5, 1.33, 3.14). Points can never be negative. |
| laps | NUMBER(3) | No | `nn_result_laps`; DEFAULT 0; `ck_result_laps` (≥ 0) | Laps completed (up to 200 at the old Indianapolis 500). |
| race_time_ms | NUMBER(9) | Yes | `ck_result_race_time_ms` (> 0) | Total race time in milliseconds, only for drivers on the lead lap. |
| fastest_lap_no | NUMBER(3) | Yes | `ck_result_fastest_lap_no` (≥ 1) | Lap on which the driver set their fastest lap (recorded from 2004). |
| fastest_lap_rank | NUMBER(2) | Yes | `ck_result_fastest_lap_rank` (≥ 1) | Rank of that lap in the race. The file uses 0 for "no rank" in 258 rows; cleaned to NULL. |
| fastest_lap_time | NUMBER(7,3) | Yes | `ck_result_fastest_lap_time` (> 0, and set together with `fastest_lap_no`) | Fastest lap in seconds, converted from "1:27.452" to 87.452 while cleaning. The CHECK keeps the lap number and its time together. |

**Shared-drive exception:**
- In 1950–1961, two drivers sometimes shared one car and were both classified in the same place: 152 rows, 82 of them repeating a place. `position_order` repeats in 123 rows (1950–1964) for the same reason.
- These are true historical facts, so they are loaded as they are, and `(race_id, finish_position)` cannot be a UNIQUE constraint.
- From 1962 there are no repeated places (checked in `10_validation.sql`).
- The duplicate-position trigger of a later phase will stop a **new** result from repeating a classified place.

### 2.7 PIT_STOP

**Purpose:** one pit stop. This is the core of the strategy tracker.
**Normalization:**
- `time` (time of day) and `duration` (text, two formats) were dropped. `duration` repeats `milliseconds`.
- Every column depends on the whole key `(race_id, driver_id, stop_no)` (2NF and 3NF).

**Keys:** natural composite primary key `(race_id, driver_id, stop_no)`.

| Column | Data type | Null? | Constraint | Why / description |
|---|---|---|---|---|
| race_id | NUMBER(6) | No | part of `pk_pit_stop`; `fk_pit_stop_race` (**ON DELETE CASCADE**) | Race of the stop. |
| driver_id | NUMBER(6) | No | part of `pk_pit_stop`; `fk_pit_stop_driver` (NO ACTION) | Driver who stopped. |
| stop_no | NUMBER(2) | No | part of `pk_pit_stop`; `ck_pit_stop_stop_no` (≥ 1) | 1st, 2nd … stop of that driver in that race. |
| lap_no | NUMBER(3) | No | `nn_pit_stop_lap_no`; `ck_pit_stop_lap_no` (≥ 1) | Lap of the stop. The upper limit (number of laps in the race) needs another table, so it is checked by the pit-stop validation trigger later. |
| duration_ms | NUMBER(8) | No | `nn_pit_stop_duration_ms`; `ck_pit_stop_duration_ms` (> 0) | Time in the pit lane, in milliseconds. The longest values (up to 51 min) are red-flag stoppages and are real. |

### 2.8 AUDIT_LOG

**Purpose:** history of every correction to RESULT, written by the audit trigger (a later phase).
**Normalization:** each row is one change; every column depends only on `audit_id` (3NF).
**Keys:** `audit_id` from `seq_audit_log`. `result_id` has **no** foreign key on purpose, so the history survives when a result is deleted.

| Column | Data type | Null? | Constraint | Why / description |
|---|---|---|---|---|
| audit_id | NUMBER(10) | No | `pk_audit_log`; DEFAULT `seq_audit_log.NEXTVAL` | Identifier of the log entry. |
| result_id | NUMBER(8) | No | `nn_audit_log_result_id` | Result that was changed (not enforced as FK). |
| action | VARCHAR2(6) | No | `nn_audit_log_action`; `ck_audit_log_action` (INSERT, UPDATE, DELETE) | Kind of change. |
| column_name | VARCHAR2(30) | Yes | `ck_audit_log_column_name` (required for UPDATE, empty for INSERT/DELETE) | Which column changed, e.g. finish_position. |
| old_value | VARCHAR2(100 CHAR) | Yes | — | Value before the change. |
| new_value | VARCHAR2(100 CHAR) | Yes | — | Value after the change. |
| changed_by | VARCHAR2(128) | No | `nn_audit_log_changed_by`; DEFAULT `USER` | Database user who made the change (128 = longest Oracle user name). |
| changed_at | TIMESTAMP | No | `nn_audit_log_changed_at`; DEFAULT `SYSTIMESTAMP` | When the change was made. |

---

## 3. Referential actions in Oracle

| Rule | Oracle support | What happens when the parent changes | When and why to apply it |
|---|---|---|---|
| ON DELETE CASCADE | Supported | Deleting the parent also deletes all its child rows. | When a child has no meaning without its parent, e.g. pit stops of a race that is removed. |
| ON DELETE SET NULL | Supported (FK column must be nullable) | Deleting the parent keeps the child rows and sets their foreign key to NULL. | When the child must be kept but the link is optional, e.g. a result whose status label is retired. |
| NO ACTION / RESTRICT | NO ACTION is Oracle's default (no clause). RESTRICT is not an Oracle keyword. | The parent cannot be deleted while it has children (ORA-02292). | When the history must never be lost, e.g. a driver or team with results. |
| ON UPDATE CASCADE | Not supported in Oracle | — (changing a parent key that has children is rejected) | Avoided by using ids that never change; see section 4. |

### Foreign-key decision table

| Foreign key name | Child table | Parent table | Rule chosen | Why this rule |
|---|---|---|---|---|
| fk_race_circuit | RACE | CIRCUIT | NO ACTION | A circuit that hosted races is part of history and must not disappear. |
| fk_result_race | RESULT | RACE | ON DELETE CASCADE | A result cannot exist without its race; removing a race entered by mistake removes its results. |
| fk_result_driver | RESULT | DRIVER | NO ACTION | A driver's results are their career and must never be lost. |
| fk_result_constructor | RESULT | CONSTRUCTOR | NO ACTION | A team's results must never be lost. |
| fk_result_result_status | RESULT | RESULT_STATUS | ON DELETE SET NULL | If a status label is retired or merged, the result stays; only its status becomes unknown until it is reclassified. |
| fk_pit_stop_race | PIT_STOP | RACE | ON DELETE CASCADE | A pit stop cannot exist without its race. |
| fk_pit_stop_driver | PIT_STOP | DRIVER | NO ACTION | A driver with pit stops cannot be deleted. |

All three rules are demonstrated in `database/tests/09_cascade_tests.sql`.

### 4. Key updates without ON UPDATE CASCADE

Oracle has no ON UPDATE CASCADE, so changing a parent key that has children is rejected (ORA-02292). The design avoids the problem: every key is a number that carries no meaning and never needs to change; names, codes and dates live in other columns and can be corrected freely. If a key ever had to change, it would be done in one transaction:
1. Insert the parent with the new id.
2. Move the children to it (`UPDATE … SET race_id = new`).
3. Delete the old parent.

`09_cascade_tests.sql` shows both the rejected update and this safe method.

---

## 5. Indexes (all in F1PIT_IDX)

The PK and UNIQUE constraints create their own unique indexes (also in F1PIT_IDX). Extra indexes:

| Index | Table (columns) | Type | Why |
|---|---|---|---|
| idx_race_circuit_id | RACE (circuit_id) | B-tree | FK: races at a circuit; deleting a circuit does not scan and lock RACE. |
| idx_result_race_position | RESULT (race_id, position_order) | **Composite** | FK race_id (leading column, also covers the CASCADE delete) plus the order: a race's classification is read already sorted. |
| idx_result_driver_id | RESULT (driver_id) | B-tree | FK: a driver's career. |
| idx_result_constructor_id | RESULT (constructor_id) | B-tree | FK: a team's results. |
| idx_result_status_id | RESULT (status_id) | B-tree | FK: needed for ON DELETE SET NULL, otherwise deleting a status scans and locks RESULT. |
| idx_pit_stop_driver_id | PIT_STOP (driver_id) | B-tree | FK: a driver's pit stops. (PIT_STOP.race_id leads `pk_pit_stop`, so it is covered.) |
| idx_constructor_upper_name | CONSTRUCTOR (UPPER(name)) | **Function-based** | Team search that ignores upper/lower case. |
| idx_audit_log_result_id | AUDIT_LOG (result_id) | B-tree | History of one result. |

**Execution plan:** `SELECT … FROM result WHERE race_id = 1100 ORDER BY position_order`.
- **Before** the index: TABLE ACCESS FULL plus SORT.
- **After** the index: INDEX RANGE SCAN on `idx_result_race_position`, with no sort.
- See `screenshots/p4_03_plan.png`.

---

## 6. Views

| View | Kind | Purpose |
|---|---|---|
| vw_race_results | Reporting (6 tables), **WITH READ ONLY** | One readable row per driver per race. Read-only because reports and the dashboard must never change data through it (ORA-42399). |
| vw_driver_season_points | Summary (GROUP BY season, driver) | Races, wins, podiums and points per driver per season. |
| vw_race_pit_summary | Summary (GROUP BY race) | Pit stops, drivers stopping, stops per driver, average and fastest stop per race. |
| vw_classified_results | Protected, **WITH CHECK OPTION** | Only classified results. Used to correct official classifications; a change that would "unclassify" a row (finish_position = NULL) is rejected (ORA-01402). CHECK OPTION, not READ ONLY, because this view must allow corrections. |

---

## 7. Staging tables (not part of the model)

`STG_CIRCUITS`, `STG_CONSTRUCTORS`, `STG_DRIVERS`, `STG_STATUS`, `STG_RACES`, `STG_RESULTS` and `STG_PIT_STOPS` hold the 7 CSV files exactly as they are, every column as text, so SQL*Loader rejects no row. `STG_CLEANING_LOG` records how many values or rows each cleaning step changed (`06_clean.sql`).
