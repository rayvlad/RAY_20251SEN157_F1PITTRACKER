-- ============================================================================
-- INSY 8311 - Database Development with PL/SQL | Capstone Phase IV
-- Student    : Shimwa Ray Vladan
-- Student ID : 20251SEN157
-- Group      : Tuesday (tue)
-- Project    : F1 Race Results and Pit-Stop Strategy Tracker
-- PDB        : tue_20251sen157_ray_f1pit_db   (run as ray_admin)
-- Script     : database/dml/05_staging_load.sql
-- Purpose    : Task 7 - load the 7 raw CSV files into 7 staging tables
--              (STG_...) with SQL*Loader. Every staging column is text
--              (VARCHAR2), so no row can be rejected for a type problem.
--              The control files are in database/dml/ctl/, the SQL*Loader
--              logs go to database/dml/logs/.
-- Run from   : the repository root (SQL*Plus started there), because the
--              control files use relative paths such as data/raw/races.csv.
-- ============================================================================

SET ECHO OFF
SET FEEDBACK ON
SET LINESIZE 200
SET PAGESIZE 100
CLEAR SCREEN
SHOW CON_NAME

-- Clean start if run again
BEGIN
  FOR t IN (SELECT table_name FROM user_tables
            WHERE table_name IN ('STG_CIRCUITS','STG_CONSTRUCTORS','STG_DRIVERS','STG_STATUS',
                                 'STG_RACES','STG_RESULTS','STG_PIT_STOPS')) LOOP
    EXECUTE IMMEDIATE 'DROP TABLE ' || t.table_name || ' PURGE';
  END LOOP;
END;
/

-- Staging tables: same columns as the CSV files, all text. No constraints on
-- purpose: staging must accept every row exactly as it is in the file.
CREATE TABLE stg_circuits (
  circuit_id         VARCHAR2(40 CHAR),
  circuit_ref        VARCHAR2(60 CHAR),
  name               VARCHAR2(120 CHAR),
  location           VARCHAR2(120 CHAR),
  country            VARCHAR2(60 CHAR),
  lat                VARCHAR2(40 CHAR),
  lng                VARCHAR2(40 CHAR),
  alt                VARCHAR2(40 CHAR),
  url                VARCHAR2(300 CHAR)
) TABLESPACE f1pit_data;

CREATE TABLE stg_constructors (
  constructor_id     VARCHAR2(40 CHAR),
  constructor_ref    VARCHAR2(60 CHAR),
  name               VARCHAR2(120 CHAR),
  nationality        VARCHAR2(60 CHAR),
  url                VARCHAR2(300 CHAR)
) TABLESPACE f1pit_data;

CREATE TABLE stg_drivers (
  driver_id          VARCHAR2(40 CHAR),
  driver_code        VARCHAR2(40 CHAR),
  nationality        VARCHAR2(60 CHAR)
) TABLESPACE f1pit_data;

CREATE TABLE stg_status (
  status_id          VARCHAR2(40 CHAR),
  status             VARCHAR2(60 CHAR)
) TABLESPACE f1pit_data;

CREATE TABLE stg_races (
  race_id            VARCHAR2(40 CHAR),
  season_year        VARCHAR2(40 CHAR),
  round_no           VARCHAR2(40 CHAR),
  circuit_id         VARCHAR2(40 CHAR),
  name               VARCHAR2(120 CHAR),
  race_date          VARCHAR2(40 CHAR),
  time_text          VARCHAR2(40 CHAR),
  url                VARCHAR2(300 CHAR),
  fp1_date           VARCHAR2(40 CHAR),
  fp1_time           VARCHAR2(40 CHAR),
  fp2_date           VARCHAR2(40 CHAR),
  fp2_time           VARCHAR2(40 CHAR),
  fp3_date           VARCHAR2(40 CHAR),
  fp3_time           VARCHAR2(40 CHAR),
  quali_date         VARCHAR2(40 CHAR),
  quali_time         VARCHAR2(40 CHAR),
  sprint_date        VARCHAR2(40 CHAR),
  sprint_time        VARCHAR2(40 CHAR)
) TABLESPACE f1pit_data;

CREATE TABLE stg_results (
  result_id          VARCHAR2(40 CHAR),
  race_id            VARCHAR2(40 CHAR),
  driver_id          VARCHAR2(40 CHAR),
  constructor_id     VARCHAR2(40 CHAR),
  car_number         VARCHAR2(40 CHAR),
  grid               VARCHAR2(40 CHAR),
  position           VARCHAR2(40 CHAR),
  position_text      VARCHAR2(40 CHAR),
  position_order     VARCHAR2(40 CHAR),
  points             VARCHAR2(40 CHAR),
  laps               VARCHAR2(40 CHAR),
  time_text          VARCHAR2(40 CHAR),
  milliseconds       VARCHAR2(40 CHAR),
  fastest_lap        VARCHAR2(40 CHAR),
  rank_no            VARCHAR2(40 CHAR),
  fastest_lap_time   VARCHAR2(40 CHAR),
  fastest_lap_speed  VARCHAR2(40 CHAR),
  status_id          VARCHAR2(40 CHAR)
) TABLESPACE f1pit_data;

CREATE TABLE stg_pit_stops (
  race_id            VARCHAR2(40 CHAR),
  driver_id          VARCHAR2(40 CHAR),
  stop_no            VARCHAR2(40 CHAR),
  lap_no             VARCHAR2(40 CHAR),
  time_text          VARCHAR2(40 CHAR),
  duration           VARCHAR2(40 CHAR),
  milliseconds       VARCHAR2(40 CHAR)
) TABLESPACE f1pit_data;

-- Run SQL*Loader from inside SQL*Plus (HOST = run a Windows command).
-- Messages scroll past; the counts at the end are what matter.
HOST if not exist database\dml\logs mkdir database\dml\logs
HOST sqlldr userid=ray_admin/ray@localhost:1521/tue_20251sen157_ray_f1pit_db control=database\dml\ctl\circuits.ctl     log=database\dml\logs\circuits.log     silent=(header,feedback)
HOST sqlldr userid=ray_admin/ray@localhost:1521/tue_20251sen157_ray_f1pit_db control=database\dml\ctl\constructors.ctl log=database\dml\logs\constructors.log silent=(header,feedback)
HOST sqlldr userid=ray_admin/ray@localhost:1521/tue_20251sen157_ray_f1pit_db control=database\dml\ctl\drivers.ctl      log=database\dml\logs\drivers.log      silent=(header,feedback)
HOST sqlldr userid=ray_admin/ray@localhost:1521/tue_20251sen157_ray_f1pit_db control=database\dml\ctl\status.ctl       log=database\dml\logs\status.log       silent=(header,feedback)
HOST sqlldr userid=ray_admin/ray@localhost:1521/tue_20251sen157_ray_f1pit_db control=database\dml\ctl\races.ctl        log=database\dml\logs\races.log        silent=(header,feedback)
HOST sqlldr userid=ray_admin/ray@localhost:1521/tue_20251sen157_ray_f1pit_db control=database\dml\ctl\results.ctl      log=database\dml\logs\results.log      silent=(header,feedback)
HOST sqlldr userid=ray_admin/ray@localhost:1521/tue_20251sen157_ray_f1pit_db control=database\dml\ctl\pit_stops.ctl    log=database\dml\logs\pit_stops.log    silent=(header,feedback)

CLEAR SCREEN
SHOW CON_NAME
PROMPT === Rows loaded into staging vs data lines in each file (see data/dataset_card.md)
COLUMN staging_table FORMAT A18
SELECT 'STG_CIRCUITS'     AS staging_table, COUNT(*) AS rows_loaded,    77 AS rows_in_file FROM stg_circuits     UNION ALL
SELECT 'STG_CONSTRUCTORS',                  COUNT(*),                  212               FROM stg_constructors UNION ALL
SELECT 'STG_DRIVERS',                       COUNT(*),                  861               FROM stg_drivers      UNION ALL
SELECT 'STG_STATUS',                        COUNT(*),                  139               FROM stg_status       UNION ALL
SELECT 'STG_RACES',                         COUNT(*),                 1125               FROM stg_races        UNION ALL
SELECT 'STG_RESULTS',                       COUNT(*),                26759               FROM stg_results      UNION ALL
SELECT 'STG_PIT_STOPS',                     COUNT(*),                11371               FROM stg_pit_stops;

PROMPT === A few staging rows exactly as they are in the file (\N = missing)
COLUMN result_id   FORMAT A9
COLUMN race_id     FORMAT A7
COLUMN driver_id   FORMAT A9
COLUMN position    FORMAT A8
COLUMN points      FORMAT A6
COLUMN milliseconds FORMAT A12
COLUMN fastest_lap_time FORMAT A16
COLUMN rank_no     FORMAT A7
SELECT result_id, race_id, driver_id, position, points, milliseconds, fastest_lap_time, rank_no
FROM   stg_results
WHERE  result_id IN ('1', '2', '24000', '25000', '26000');
