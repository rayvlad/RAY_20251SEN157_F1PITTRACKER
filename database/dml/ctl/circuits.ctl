-- ============================================================================
-- INSY 8311 | Capstone Phase IV | Shimwa Ray Vladan | 20251SEN157 | tue
-- Project : F1 Race Results and Pit-Stop Strategy Tracker
-- File    : database/dml/ctl/circuits.ctl  (SQL*Loader control file)
-- Purpose : Task 7 - load data/raw/circuits.csv, unchanged, into the all-text
--           staging table STG_CIRCUITS. Every column is text, so no row
--           is rejected because of its type. \N stays as the text \N and
--           is turned into NULL in 06_clean.sql.
-- Run by  : 05_staging_load.sql (HOST sqlldr ...), from the repository root.
-- ============================================================================
OPTIONS (SKIP=1, ERRORS=1000)
LOAD DATA
CHARACTERSET UTF8
INFILE 'data/raw/circuits.csv'
BADFILE 'database/dml/logs/circuits.bad'
TRUNCATE
INTO TABLE stg_circuits
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
TRAILING NULLCOLS
(
  circuit_id         CHAR(40),
  circuit_ref        CHAR(60),
  name               CHAR(120),
  location           CHAR(120),
  country            CHAR(60),
  lat                CHAR(40),
  lng                CHAR(40),
  alt                CHAR(40),
  url                CHAR(300)
)
