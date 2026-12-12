# F1 Race Results and Pit-Stop Strategy Tracker

**Student** Shimwa Ray Vladan · **ID** 20251SEN157 · **Group** B (Tuesday)
**Course** INSY 8311 · Database Development with PL/SQL
**Oracle PDB** `TUE_20251SEN157_RAY_F1PIT_DB`

## Problem and objectives

Race results and pit-stop data describe different parts of a Grand Prix. Tracking them across separate CSV files makes it harder to compare results, verify a stop against a race entry, and review later corrections.

This project brings both datasets into Oracle. It aims to preserve historical results while validating new entries, support queries for standings and pit-stop performance, and demonstrate controlled points corrections with a separate record of database access decisions.

## Data and database design

The [Formula 1 World Championship dataset](https://www.kaggle.com/datasets/rohanrao/formula-1-world-championship-1950-2020) covers 1950–2024 and is listed as CC0 in the [dataset card](data/dataset_card.md). The original download contains 701,433 rows across 14 CSV files. This project uses seven CSVs with 40,544 rows, including 26,759 race results and 11,371 pit stops. Stops cover 2011–2024. Driver display codes are pseudonyms. Public source IDs can still be matched against the original data.

The Phase I model was built in diagrams.net. It follows race result submission, validation, and standings reporting. [Open the published business process diagram](https://viewer.diagrams.net/?tags=%7B%7D&lightbox=1&viewer-ui=classic&highlight=0000ff&edit=_blank&layers=1&nav=1&title=ii.drawio&dark=auto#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)

![Phase IV entity relationship diagram](docs/design/erd.png)

- [Data dictionary and referential rules](docs/design/data_dictionary.md)
- [Normalization rationale](docs/design/normalization.md)
- [CSV-to-table field mapping](docs/design/field_mapping.md)

## Build and run

Use Oracle Database 21c XE with SQL*Plus and SQL*Loader. Start from the repository root unless noted. Use password prompts and keep credentials out of the repository.

| Phase | Run order |
|---|---|
| III · Oracle setup | Follow [database/setup/README.md](database/setup/README.md) for scripts `01_create_pdb.sql` through `05_verify.sql` and the required accounts. |
| IV · Load and validate data | Run `database/ddl/01_create_tables.sql`, `02_constraints.sql`, the three `database/dml/` scripts in order, then `database/ddl/03_indexes.sql` and `04_views.sql`. Run the three `database/tests/` scripts in numeric order and `queries/test_queries.sql`. Full instructions are in the [Phase IV README](database/README.md). |
| V · PL/SQL | Start SQL*Plus from `plsql/` and run `@install.sql`. From the project root, run `tests/01_phase5_tests.sql`, `tests/02_phase5_atomicity.sql`, and the three analytics scripts in numerical order. See the [design and run instructions](plsql/README.md). |
| VI · Security, audit and tracing | From the project root, run `@plsql/triggers/install_phase6.sql` once as the owner. Follow the [Phase VI runbook](docs/phase6_runbook.md) for the employee account, calendar and audit tests, and the two trace runs. Load the applicable published holiday dates. Do not rerun the installer on an already configured database. |
| VII · Live interface | Follow the [innovation setup](innovation/README.md). Grant employee read access to the pit summary view and launch Streamlit locally with Python 3.11. |

## PL/SQL, controls and audit

Four procedures and four functions cover result entry, pit-stop entry, points corrections, standings output, validation, lookup, and calculations. `F1_PKG` exposes the interface. The standings procedure uses an explicit cursor and bulk fetch. Analytics scripts demonstrate ranking, the previous stop comparison, and running points.

Phase VI triggers enforce the weekday and stored-holiday policy for employee writes. An autonomous transaction records allowed and denied policy decisions. The `F1_EMPLOYEE` account reads reporting views and calls `F1_PKG` with bound input. Base-table updates fail for that account. See the [Phase VI report](docs/phase6_report.pdf) and [TKPROF evidence](trace/).

## Live innovation

The proposal named Oracle APEX. The demo uses Streamlit so it can run locally against the existing Oracle XE listener without adding an APEX service. The browser shows the selected race’s standings and pit-stop metrics from Oracle. It submits test corrections through `F1_PKG`. The demo rolls back the points change, and the policy attempt remains in the audit log. [See the app and evidence](innovation/).

## Data pipeline

1. Download the source CSVs and select the seven files in scope.
2. Profile missing values, formats and historical shared drives. Map fields to the normalized tables and pseudonymize driver display names.
3. Create the Oracle PDB and tablespaces. Load the raw CSV columns into staging with SQL*Loader.
4. Clean and convert staged values, load the final tables, and verify counts, constraints and orphan checks.
5. Apply PL/SQL rules, compute analytics and audit employee write attempts.
6. Query Oracle reporting views through Streamlit and demonstrate the controlled points-correction workflow.

## Challenges and future work

Historical shared drives can produce equal finishing positions, so a result ID identifies each row and the historical data is preserved. Empty values and mixed time formats required cleaning before conversion. Date-dependent rules were tested with an owner-only date override, and autonomous audit commits kept policy decisions visible after rollbacks.

Future work includes recurring holiday verification and performance comparisons under equivalent cache conditions before tuning the season aggregation.

## References

1. Fédération Internationale de l'Automobile. (2026). *2027 Formula 1 regulations: Section B (Sporting)* (Issue 01). FIA. https://www.fia.com/regulation/category/110

2. Jolpica. (n.d.). *jolpica-f1* [Computer software]. GitHub. https://github.com/jolpica/jolpica-f1

3. Oracle. (2021). *Database PL/SQL Language Reference (Oracle Database 21c).* Oracle Corporation. https://docs.oracle.com/en/database/oracle/oracle-database/21/lnpls/plsql-triggers.html

4. Rao, R. (2024). *Formula 1 World Championship (1950–2024)* [Dataset]. Kaggle. https://www.kaggle.com/datasets/rohanrao/formula-1-world-championship-1950-2020

5. Sasikumar, A., Leema, A. A., & Balakrishnan, P. (2025). Data-driven pit stop decision support for Formula 1 using deep learning models. *Frontiers in Artificial Intelligence, 8*, Article 1673148. https://doi.org/10.3389/frai.2025.1673148

6. Thomas, D., Jiang, J., Kori, A., Russo, A., Winkler, S., Sale, S., McMillan, J., Belardinelli, F., & Rago, A. (2026). Race strategy reinforcement learning: Optimising pitstop strategy with emergent tactics in Formula One. *Machine Learning, 115*, Article 146. https://doi.org/10.1007/s10994-026-07081-3
