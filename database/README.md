<!--
INSY 8311 - Database Development with PL/SQL | Capstone Phase IV
Student    : Shimwa Ray Vladan
Student ID : 20251SEN157
Group      : Tuesday (tue)
Project    : F1 Race Results and Pit-Stop Strategy Tracker
-->

# Phase IV: Tables, Data Loading and Validation

**PDB:** `tue_20251sen157_ray_f1pit_db` · **User:** `ray_admin` · **Tablespaces:** `F1PIT_DATA` (tables), `F1PIT_IDX` (indexes)

The design (ERD, data dictionary, delete rules, indexes, views) is in `docs/design/erd.png` and `docs/design/data_dictionary.md`.

## Run order

Start SQL*Plus **from the repository root**, because the control files use relative paths such as `data/raw/races.csv`:

```
sqlplus ray_admin/ray@localhost:1521/tue_20251sen157_ray_f1pit_db
```

| # | Script | Task | What it does |
|---|---|---|---|
| 1 | `ddl/01_create_tables.sql` | 3 | 7 sequences and 8 tables in F1PIT_DATA |
| 2 | `ddl/02_constraints.sql` | 3, 4 | PK, UQ, FK (with delete rules) and CHECK constraints, all named |
| 3 | `dml/05_staging_load.sql` | 7 | 7 all-text staging tables, loaded with SQL*Loader (`dml/ctl/*.ctl`) |
| 4 | `dml/06_clean.sql` | 8 | 9 cleaning steps, counts recorded in `STG_CLEANING_LOG` |
| 5 | `dml/07_load_tables.sql` | 9 | parents first, then children; text converted to NUMBER/DATE |
| 6 | `ddl/03_indexes.sql` | 5 | indexes in F1PIT_IDX, execution plan before and after |
| 7 | `ddl/04_views.sql` | 6 | 4 views and a query of each |
| 8 | `tests/08_constraint_tests.sql` | 3 | one rejected statement per constraint type |
| 9 | `tests/09_cascade_tests.sql` | 4 | CASCADE, SET NULL and NO ACTION shown; key updates |
| 10 | `tests/10_validation.sql` | 10 | row counts, orphans, constraint status, shared drives |
| 11 | `../queries/test_queries.sql` | 10 | joins, GROUP BY, subqueries, views |

The constraints are created **before** the load and stay ENABLED VALIDATED throughout, so Oracle checks every loaded row. None is disabled for the load. Indexes and views come after the load, because the execution plan needs real data.

## Results

| Table | Rows |
|---|---|
| CIRCUIT | 77 |
| CONSTRUCTOR | 212 |
| DRIVER | 861 |
| RESULT_STATUS | 139 |
| RACE | 1,125 |
| RESULT | 26,759 |
| PIT_STOP | 11,371 |
| AUDIT_LOG | 0 (filled by the audit trigger later) |

Staging and final row counts match (difference 0), and there are no orphan rows. Screenshots of every step are in `screenshots/p4_*.png`.

## Cleaning steps (`06_clean.sql`)

1. Remove Windows line-end characters (CHR(13)). `drivers.csv` was saved on Windows by the anonymisation script.
2. Turn the text `\N` into a real NULL.
3. Trim spaces ("Argentinian " had a trailing space).
4. Merge nationality "Argentinian" into "Argentine".
5. Merge country "United States" into "USA".
6. Fastest-lap rank 0 means "no rank": set to NULL (258 rows).
7. Convert fastest-lap time "1:27.452" to 87.452 seconds (8,252 rows).
8. Remove duplicate rows by key (0 found, as in the Phase II quality report).
9. Check that every number and date will convert (0 failures).

## Shared-drive exception

In 1950–1961, two drivers sometimes shared one car and got the same place. This affects 152 results, 82 of which repeat a place. These rows are real history and are loaded unchanged, so `(race_id, finish_position)` is not a UNIQUE constraint. `10_validation.sql` shows that no place repeats from 1962 onwards. The duplicate-position trigger in a later phase will stop a new result from repeating a place.
