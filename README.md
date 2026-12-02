# RAY_20251SEN157_F1PITTRACKER
# F1 Race Results and Pit-Stop Strategy Tracker

**Student:** Shimwa Ray vladan 20251SEN157
**Course:** INSY 8311, Database Development with PL/SQL
**Instructor:** Eric Maniraguha

## Problem Statement

Formula 1 generates large volumes of race data every season, including results, lap times and pit stops for every Grand Prix since 1950. This data is usually published across separate files and web pages, without a single structured database that consistently validates it. As a result:

1. **Data errors go unnoticed.** Two drivers can be recorded in the same finishing position, or a pit stop can be logged with an impossible duration or on a lap beyond the race distance. Sasikumar et al. (2025) identified missing values in Formula 1 race data, including missing lap times and driver positions, highlighting the importance of validating and properly handling incomplete records before analysis.

2. **Team performance is hard to compare.** Pit-stop efficiency is a major factor in race outcomes, but there is no easy, consistent way to compare it across teams and seasons.

3. **Standings are slow and error-prone to produce.** Without a structured database, championship points and race standings may need to be recalculated using manual methods or separate spreadsheets, increasing the risk of inconsistencies.

Furthermore, the FIA 2027 Sporting Regulations, particularly Articles B6.3.6 and B2.5.5, establish requirements relating to tyre usage and race classification. These regulations will provide a reference for developing database validation rules to ensure that recorded race results and tyre strategies comply with the relevant sporting requirements.

## Objectives
**Main objective**
To design and implement a reliable Oracle database for Formula 1 race data, using PL/SQL to validate race records, handle missing or inconsistent data, enforce relevant FIA Sporting Regulations (B6.3.6 and B2.5.5), and generate race standings and pit-stop performance statistics.

**Specific objectives**

Normalize the data. Convert the raw Kaggle F1 files (drivers, constructors, circuits, races, results, pit stops, status) into 3NF tables with primary and foreign keys, and document them in an ERD and data dictionary.
Load and validate real data. Load the cleaned data into an Oracle pluggable database and check row counts and values against the source files.
Build PL/SQL logic. Implement procedures (record_result, record_pit_stop), functions (driver_season_points, avg_pit_duration), cursors for race standings, and a package (f1_pkg) with exception handling.
Enforce rules and audit changes. Use triggers to block duplicate finishing positions and invalid pit stops, and an audit trigger to log every correction to race results.
Add an interactive layer. Connect a user interface (APEX or Streamlit) to the Oracle database so users can view standings and pit-stop statistics, and record results through the PL/SQL procedures.

## Data Source
- Kaggle, Formula 1 World Championship (1950-2024) by Vopani.
-Link: https://www.kaggle.com/datasets/rohanrao/formula-1-world-championship-1950-2020
- Licence: CC0: Public Domain (as stated on the Kaggle dataset page)
- Limitation: pit-stop data only covers later seasons

## Innovation
Innovation: Interactive F1 Race Data Application (Oracle APEX)
An Oracle APEX web application connected directly to the F1 Oracle database. Users can select a season and race to view standings and pit-stop statistics, and compare average pit-stop times between constructors. A race steward can record a new race result or pit stop through a form that calls the PL/SQL procedures record_result and record_pit_stop. All business rules stay in the database: if the data breaks a rule, such as a duplicate finishing position or an invalid pit-stop duration, the trigger or procedure rejects it and the app shows the error message. The app only displays and submits data; it does not enforce rules itself.

## Planned Tables
DRIVER, CONSTRUCTOR, CIRCUIT, RACE, RESULT_STATUS, RESULT, PIT_STOP, AUDIT_LOG

## Planned PL/SQL Features
**Functions**
- driver_season_points(driver_id, year) totals a driver’s points for a season.
- constructor_season_points(constructor_id, year) totals a team’s points, giving the constructors’ championship.
- driver_championship_rank(driver_id, year) returns a driver’s standings position for a season. It builds on driver_season_points.
- avg_pit_duration(constructor_id, year) returns a team’s average pit-stop time, to compare pit-stop efficiency.
- fastest_pit_stop(race_id) returns the quickest pit stop of a race.
- pit_stop_count(driver_id, race_id) returns how many stops a driver made in a race.
- dnf_rate(constructor_id, year) gives the percentage of a team’s race entries that did not finish, using the status table.
- driver_exists(driver_id) and race_exists(race_id) return TRUE or FALSE, so procedures can raise clean exceptions.

**Procedures**
- record_result uses driver_exists and race_exists, then validates the constructor and status and inserts the result.
- record_pit_stop uses the same checks, validates lap number and duration, then inserts the stop.

**Cursor**

An explicit cursor loops through a race’s results in finishing order to build the standings.

**Triggers**

Duplicate position trigger: blocks two drivers sharing a finishing position in one race, ignoring unclassified (retired) drivers.
Pit-stop validation trigger: rejects zero or negative durations and laps beyond the race distance.
Audit trigger: logs every correction to RESULT in AUDIT_LOG, with old value, new value, user and timestamp.

**Package**

f1_pkg groups the functions, procedures and cursor logic.

**Exceptions**

Custom exceptions for unknown driver, unknown race, duplicate position and invalid pit-stop data.

## References


1. Fédération Internationale de l'Automobile. (2026). *2027 Formula 1 regulations: Section B (Sporting)* (Issue 01). FIA. https://www.fia.com/regulation/category/110

2. Jolpica. (n.d.). *jolpica-f1* [Computer software]. GitHub. https://github.com/jolpica/jolpica-f1

3. Oracle. (2021). *Database PL/SQL Language Reference (Oracle Database 21c).* Oracle Corporation. https://docs.oracle.com/en/database/oracle/oracle-database/21/lnpls/plsql-triggers.html

4. Rao, R. (2024). *Formula 1 World Championship (1950–2024)* [Dataset]. Kaggle. https://www.kaggle.com/datasets/rohanrao/formula-1-world-championship-1950-2020

5. Sasikumar, A., Leema, A. A., & Balakrishnan, P. (2025). Data-driven pit stop decision support for Formula 1 using deep learning models. *Frontiers in Artificial Intelligence, 8*, Article 1673148. https://doi.org/10.3389/frai.2025.1673148

6. Thomas, D., Jiang, J., Kori, A., Russo, A., Winkler, S., Sale, S., McMillan, J., Belardinelli, F., & Rago, A. (2026). Race strategy reinforcement learning: Optimising pitstop strategy with emergent tactics in Formula One. *Machine Learning, 115*, Article 146. https://doi.org/10.1007/s10994-026-07081-3
   
## Phase I – Business Process Modeling

### Selected Business Process

F1 Race Result Submission, Validation and Championship Standings Generation.

### Process Overview

This process describes how official Formula 1 race results are confirmed, entered, validated, stored and used to generate driver and constructor championship standings.

### Diagram and Documentation

- **Diagram tool:** diagrams.net (draw.io)
- **Business Process Diagram:** `docs/business_process/business_process_diagram.pdf`
- **Business Process Explanation:** `docs/business_process/business_process_explanation.pdf`
- - **Published Diagram:** [View F1 Business Process Diagram](https://viewer.diagrams.net/?tags=%7B%7D&lightbox=1&viewer-ui=classic&highlight=0000ff&edit=_blank&layers=1&nav=1&title=ii.drawio&dark=auto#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)

### Key Actors

- FIA / Race Officials
- Data Administrator
- Database System
- Analysts / Fans

## Phase II – Data Sourcing, Normalization and Logical Design

| Deliverable | File |
|---|---|
| Raw data (7 files from the Kaggle download) | [data/raw/](data/raw/) |
| Dataset card and quality report | [data/dataset_card.md](data/dataset_card.md) |
| Normalization UNF → 1NF → 2NF → 3NF | [docs/design/normalization.md](docs/design/normalization.md) |
| Field mapping (every raw field mapped or dropped) | [docs/design/field_mapping.md](docs/design/field_mapping.md) |
| Logical ERD (crow's foot) | [docs/design/erd.png](docs/design/erd.png) |
| Data dictionary | [docs/design/data_dictionary.md](docs/design/data_dictionary.md) |

**Tables (3NF):** CIRCUIT, CONSTRUCTOR, DRIVER, RESULT_STATUS, RACE, RESULT, PIT_STOP, and AUDIT_LOG (filled by the audit trigger).

**Key findings from the data:** pit-stop durations are stored in two text formats, so the clean `milliseconds` column is used instead. Shared drives in 1950–1961 give 82 results a repeated finishing position, so the duplicate-position trigger applies to new results only. Lap times were left out of scope (see the dataset card).
