-- ============================================================================
-- INSY 8311 | Capstone Phase IV | Shimwa Ray Vladan | 20251SEN157 | tue
-- Project : F1 Race Results and Pit-Stop Strategy Tracker
-- File    : database/dml/ctl/drivers.ctl  (SQL*Loader control file)
-- Purpose : Task 7 - load data/raw/drivers.csv, unchanged, into the all-text
--           staging table STG_DRIVERS. Every column is text, so no row
--           is rejected because of its type. \N stays as the text \N and
--           is turned into NULL in 06_clean.sql.
-- Run by  : 05_staging_load.sql (HOST sqlldr ...), from the repository root.
-- ============================================================================
OPTIONS (SKIP=1, ERRORS=1000)
LOAD DATA
CHARACTERSET UTF8
INFILE 'data/raw/drivers.csv'
BADFILE 'database/dml/logs/drivers.bad'
TRUNCATE
INTO TABLE stg_drivers
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
TRAILING NULLCOLS
(
  driver_id          CHAR(40),
  driver_code        CHAR(40),
  nationality        CHAR(60)
)
