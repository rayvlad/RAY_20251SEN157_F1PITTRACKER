-- ============================================================================
-- INSY 8311 | Capstone Phase IV | Shimwa Ray Vladan | 20251SEN157 | tue
-- Project : F1 Race Results and Pit-Stop Strategy Tracker
-- File    : database/dml/ctl/pit_stops.ctl  (SQL*Loader control file)
-- Purpose : Task 7 - load data/raw/pit_stops.csv, unchanged, into the all-text
--           staging table STG_PIT_STOPS. Every column is text, so no row
--           is rejected because of its type. \N stays as the text \N and
--           is turned into NULL in 06_clean.sql.
-- Run by  : 05_staging_load.sql (HOST sqlldr ...), from the repository root.
-- ============================================================================
OPTIONS (SKIP=1, ERRORS=1000)
LOAD DATA
CHARACTERSET UTF8
INFILE 'data/raw/pit_stops.csv'
BADFILE 'database/dml/logs/pit_stops.bad'
TRUNCATE
INTO TABLE stg_pit_stops
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
TRAILING NULLCOLS
(
  race_id            CHAR(40),
  driver_id          CHAR(40),
  stop_no            CHAR(40),
  lap_no             CHAR(40),
  time_text          CHAR(40),
  duration           CHAR(40),
  milliseconds       CHAR(40)
)
