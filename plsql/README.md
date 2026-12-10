# Phase V — PL/SQL design

**Student** Shimwa Ray Vladan · **ID** 20251SEN157 · **Group** B (Tuesday)  
**Project** F1 Race Results and Pit-Stop Strategy Tracker

## 1. Business problems and database responsibilities

| Subprogram | Purpose and interface |
|---|---|
| `record_result` | Accept race, driver, constructor, status and classification details as IN parameters. Insert a validated result and return its generated ID as OUT. |
| `record_pit_stop` | Accept race, driver, stop number, lap and duration as IN parameters. Record the stop only when the driver has a result for the race and the stop is valid. |
| `correct_result_points` | Accept a result ID and replacement points as IN parameters. Update the result and write the old and new points to AUDIT_LOG in the same transaction. |
| `print_race_standings` | Accept a race ID as IN and a running row count as IN OUT. Print standings in position order, using result ID to break ties. Fetch an explicit cursor into a collection with BULK COLLECT and LIMIT. |
| `driver_season_points` | Sum race points for a driver and season. Return zero for an existing driver with no results in an existing season. |
| `avg_pit_duration` | Return a constructor's average stop duration in seconds for a season. Return NULL when qualifying stops are absent. Use EXISTS to avoid counting a stop twice through multiple matching results. |
| `is_valid_pit_stop` | Return 1 or 0 to indicate whether required inputs are present, the driver has a race result, the lap is between 1 and the maximum completed laps recorded for the race, and the duration is positive. |
| `get_result_status` | Look up a result by its unique result ID. Return NULL for an existing result whose status is unset. Raise a clear error for an unknown result ID. |

Database-side logic applies consistently when callers use the same entry points, whether they connect from SQL*Plus or an application. The F1_PKG specification will expose the four write/reporting operations and four functions through wrappers over their standalone scripts. A shared private package helper will validate the race ID before race-specific package calls. Phase IV keys and constraints remain the final checks for writes. The result-entry procedure will serialize its uniqueness checks by locking the parent race row before checking for duplicate driver entries or finish positions entered through the procedure. Historical records loaded in Phase IV remain part of the reporting data.

## 2. Data type and size changes

Anchor IDs, points, lap numbers, statuses and related parameters to their Phase IV columns with %TYPE. Use a cursor %ROWTYPE for the standings collection so the fetched fields follow the cursor projection. Calculation return types use NUMBER because sums and averages have different precision requirements from individual stored values.

## 3. Values that can change

Look up races, status entries and recorded lap limits from the tables. Use the Phase IV sequence defaults for generated identifiers. Give callers the season and IDs as parameters. Use named constants for milliseconds per second, the cursor batch size and application error numbers. Keep historical shared positions in the imported records so the entry procedure can apply its duplicate check only when creating new results.

## 4. Error handling

| Subprogram | Expected user-facing behavior |
|---|---|
| `record_result` | Explain an unknown reference, duplicate entry or finishing position, or invalid classification value. |
| `record_pit_stop` | Explain invalid participation, lap or duration. Translate DUP_VAL_ON_INDEX into a duplicate stop message. |
| `correct_result_points` | Explain an unknown result or invalid points. If the audit insert fails, roll back the correction and report the failure. |
| `print_race_standings` | Explain an unknown race or invalid starting count. A valid race with no results prints no rows and preserves the count. |
| `driver_season_points` | Explain an unknown driver or season. |
| `avg_pit_duration` | Explain an unknown constructor or season. |
| `is_valid_pit_stop` | Return 0 for invalid business inputs. Surface unexpected database failures. |
| `get_result_status` | Translate NO_DATA_FOUND into a message identifying the missing result. |

Use named user-defined exceptions or RAISE_APPLICATION_ERROR for business rules. Preserve unexpected Oracle errors so callers can diagnose them. Package wrappers propagate the messages produced by the standalone operations.

## 5. Transaction boundaries

The calling program issues COMMIT after the workflow succeeds. A points correction takes a SAVEPOINT before changing RESULT, then inserts its audit row. On failure, ROLLBACK TO the savepoint reverses the correction while preserving earlier caller work. The test suite will demonstrate a successful caller-controlled COMMIT on disposable data and clean it up, then demonstrate a failed audit write and compare the before and after points and audit counts.

## 6. Analytics decisions

| Window function | Business question and use |
|---|---|
| DENSE_RANK | Which constructors had the lowest median pit-stop times in a season? Identify teams whose pit work merits closer comparison. |
| LAG | How did a driver's latest recorded stop compare with their previous stop in the same race? Flag large changes for review. |
| SUM OVER | How did each driver's race points accumulate round by round? Identify when their season trajectory changed. |

## 7. Compilation evidence

Compile scripts in dependency order. Use SHOW ERRORS after object creation and check USER_OBJECTS for VALID status and USER_ERRORS for compilation errors on the Phase V objects. Capture the output alongside SHOW CON_NAME. Record expected versus actual results for every procedure and function, including normal, boundary, and invalid inputs.

## 8. Naming conventions

Use verb-led snake_case names for procedures, calculation or lookup names for functions, and the _pkg suffix for packages. Prefix parameters with p_, local variables with l_, constants with c_, explicit cursors with cur_ and exceptions with e_. These prefixes distinguish a parameter or local variable from a table column inside SQL.

## Run on the Phase IV database

Start SQL*Plus from the project directory in a fresh session. Connect as the schema owner using the password prompt. The install scripts require the existing Phase IV tables and sequences.

```sql
@plsql/install.sql
@tests/01_phase5_tests.sql
@tests/02_phase5_atomicity.sql
SHOW CON_NAME
@plsql/analytics/11_constructor_pit_rank.sql
@plsql/analytics/12_previous_stop.sql
@plsql/analytics/13_running_points.sql
```

- Installation should display 10 VALID objects. Keep the compilation output as evidence.
- The first test script prints expected and actual values and removes its fixture. The second test script temporarily creates an audit failure trigger scoped to the marked test session and drops it when complete. Run both before installing Phase VI triggers. If a session is interrupted during the atomicity test, check whether the test trigger still exists before rerunning.
- Test logs are written under `tests/`. Capture screenshots from your PDB and submit actual results after reviewing the logs.
- The Phase V audit row describes a points correction. Phase VI will separately audit whether a DML attempt was allowed or denied.
