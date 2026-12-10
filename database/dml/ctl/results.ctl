-- ============================================================================
-- INSY 8311 | Capstone Phase IV | Shimwa Ray Vladan | 20251SEN157 | tue
-- Project : F1 Race Results and Pit-Stop Strategy Tracker
-- File    : database/dml/ctl/results.ctl  (SQL*Loader control file)
-- Purpose : Task 7 - load data/raw/results.csv, unchanged, into the all-text
--           staging table STG_RESULTS. Every column is text, so no row
--           is rejected because of its type. \N stays as the text \N and
--           is turned into NULL in 06_clean.sql.
-- Run by  : 05_staging_load.sql (HOST sqlldr ...), from the repository root.
-- ============================================================================
OPTIONS (SKIP=1, ERRORS=1000)
LOAD DATA
CHARACTERSET UTF8
INFILE 'data/raw/results.csv'
BADFILE 'database/dml/logs/results.bad'
TRUNCATE
INTO TABLE stg_results
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
TRAILING NULLCOLS
(
  result_id          CHAR(40),
  race_id            CHAR(40),
  driver_id          CHAR(40),
  constructor_id     CHAR(40),
  car_number         CHAR(40),
  grid               CHAR(40),
  position           CHAR(40),
  position_text      CHAR(40),
  position_order     CHAR(40),
  points             CHAR(40),
  laps               CHAR(40),
  time_text          CHAR(40),
  milliseconds       CHAR(40),
  fastest_lap        CHAR(40),
  rank_no            CHAR(40),
  fastest_lap_time   CHAR(40),
  fastest_lap_speed  CHAR(40),
  status_id          CHAR(40)
)
