-- ============================================================================
-- INSY 8311 | Capstone Phase IV | Shimwa Ray Vladan | 20251SEN157 | tue
-- Project : F1 Race Results and Pit-Stop Strategy Tracker
-- File    : database/dml/ctl/races.ctl  (SQL*Loader control file)
-- Purpose : Task 7 - load data/raw/races.csv, unchanged, into the all-text
--           staging table STG_RACES. Every column is text, so no row
--           is rejected because of its type. \N stays as the text \N and
--           is turned into NULL in 06_clean.sql.
-- Run by  : 05_staging_load.sql (HOST sqlldr ...), from the repository root.
-- ============================================================================
OPTIONS (SKIP=1, ERRORS=1000)
LOAD DATA
CHARACTERSET UTF8
INFILE 'data/raw/races.csv'
BADFILE 'database/dml/logs/races.bad'
TRUNCATE
INTO TABLE stg_races
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
TRAILING NULLCOLS
(
  race_id            CHAR(40),
  season_year        CHAR(40),
  round_no           CHAR(40),
  circuit_id         CHAR(40),
  name               CHAR(120),
  race_date          CHAR(40),
  time_text          CHAR(40),
  url                CHAR(300),
  fp1_date           CHAR(40),
  fp1_time           CHAR(40),
  fp2_date           CHAR(40),
  fp2_time           CHAR(40),
  fp3_date           CHAR(40),
  fp3_time           CHAR(40),
  quali_date         CHAR(40),
  quali_time         CHAR(40),
  sprint_date        CHAR(40),
  sprint_time        CHAR(40)
)
