-- ============================================================================
-- INSY 8311 - Database Development with PL/SQL | Capstone Phase IV
-- Student    : Shimwa Ray Vladan
-- Student ID : 20251SEN157
-- Group      : Tuesday (tue)
-- Project    : F1 Race Results and Pit-Stop Strategy Tracker
-- PDB        : tue_20251sen157_ray_f1pit_db   (run as ray_admin)
-- Script     : database/dml/06_clean.sql
-- Purpose    : Task 8 - clean the 7 staging tables and record how many
--              values or rows each step changed in STG_CLEANING_LOG:
--                1 remove Windows line-end characters (CHR(13))
--                2 turn the text \N (missing) into a real NULL
--                3 trim leading and trailing spaces
--                4 merge nationality "Argentinian" into "Argentine"
--                5 merge country "United States" into "USA"
--                6 fastest-lap rank 0 means "no rank" -> NULL
--                7 convert fastest-lap time "m:ss.sss" to seconds
--                8 remove duplicate rows (same key twice)
--                9 check every number and date converts (expect 0 failures)
--              The real type conversion (TO_NUMBER, TO_DATE) happens in
--              07_load_tables.sql; step 9 proves it will not fail.
-- ============================================================================

SET ECHO OFF
SET FEEDBACK ON
SET LINESIZE 200
SET PAGESIZE 100
SET SERVEROUTPUT ON
CLEAR SCREEN
SHOW CON_NAME

-- Decimal point is "." in the files (points 0.5, lap time 87.452)
ALTER SESSION SET NLS_NUMERIC_CHARACTERS = '.,';

BEGIN
  EXECUTE IMMEDIATE 'DROP TABLE stg_cleaning_log PURGE';
EXCEPTION WHEN OTHERS THEN NULL;
END;
/
CREATE TABLE stg_cleaning_log (
  step_no        NUMBER(2),
  staging_table  VARCHAR2(20),
  action         VARCHAR2(80),
  rows_changed   NUMBER(8),
  logged_at      DATE DEFAULT SYSDATE
) TABLESPACE f1pit_data;

-- ---------------------------------------------------------------------------
-- Steps 1-3 apply to every text column of every staging table, so they are
-- written once with dynamic SQL. rows_changed = number of values changed.
-- ---------------------------------------------------------------------------
DECLARE
  v_total NUMBER;
  PROCEDURE run_step (p_step NUMBER, p_action VARCHAR2, p_set VARCHAR2, p_where VARCHAR2) IS
  BEGIN
    FOR t IN (SELECT table_name FROM user_tables
              WHERE table_name IN ('STG_CIRCUITS','STG_CONSTRUCTORS','STG_DRIVERS','STG_STATUS',
                                   'STG_RACES','STG_RESULTS','STG_PIT_STOPS')
              ORDER BY table_name) LOOP
      v_total := 0;
      FOR c IN (SELECT column_name FROM user_tab_columns
                WHERE table_name = t.table_name ORDER BY column_id) LOOP
        EXECUTE IMMEDIATE 'UPDATE ' || t.table_name
                       || ' SET '   || c.column_name || ' = ' || REPLACE(p_set,   'COL', c.column_name)
                       || ' WHERE ' || REPLACE(p_where, 'COL', c.column_name);
        v_total := v_total + SQL%ROWCOUNT;
      END LOOP;
      INSERT INTO stg_cleaning_log (step_no, staging_table, action, rows_changed)
      VALUES (p_step, t.table_name, p_action, v_total);
    END LOOP;
  END run_step;
BEGIN
  run_step(1, 'Remove line-end character CHR(13)', 'REPLACE(COL, CHR(13))', 'INSTR(COL, CHR(13)) > 0');
  run_step(2, 'Text \N (missing) -> NULL',          'NULL',                  'COL = ''\N''');
  run_step(3, 'Trim leading/trailing spaces',      'TRIM(COL)',             'COL <> TRIM(COL)');
  COMMIT;
END;
/

-- ---------------------------------------------------------------------------
-- Steps 4-7: fixes in one column each (a PL/SQL block, so SQL%ROWCOUNT
-- can be written to the log)
-- ---------------------------------------------------------------------------
DECLARE
  PROCEDURE log_step (p_step NUMBER, p_table VARCHAR2, p_action VARCHAR2, p_rows NUMBER) IS
  BEGIN
    INSERT INTO stg_cleaning_log (step_no, staging_table, action, rows_changed)
    VALUES (p_step, p_table, p_action, p_rows);
  END log_step;
BEGIN
  -- Step 4: one nationality spelled two ways
  UPDATE stg_drivers SET nationality = 'Argentine' WHERE nationality = 'Argentinian';
  log_step(4, 'STG_DRIVERS', 'Nationality Argentinian -> Argentine', SQL%ROWCOUNT);

  -- Step 5: one country spelled two ways (11 circuits say USA, 1 United States)
  UPDATE stg_circuits SET country = 'USA' WHERE country = 'United States';
  log_step(5, 'STG_CIRCUITS', 'Country United States -> USA', SQL%ROWCOUNT);

  -- Step 6: rank 0 is used for "no fastest-lap rank"; a rank starts at 1
  UPDATE stg_results SET rank_no = NULL WHERE rank_no = '0';
  log_step(6, 'STG_RESULTS', 'Fastest-lap rank 0 -> NULL (no rank)', SQL%ROWCOUNT);

  -- Step 7: fastest-lap time "1:27.452" (minutes:seconds) -> "87.452" seconds
  UPDATE stg_results
  SET    fastest_lap_time = TO_CHAR(
           TO_NUMBER(SUBSTR(fastest_lap_time, 1, INSTR(fastest_lap_time, ':') - 1)) * 60
         + TO_NUMBER(SUBSTR(fastest_lap_time, INSTR(fastest_lap_time, ':') + 1)), 'FM9990.000')
  WHERE  INSTR(fastest_lap_time, ':') > 0;
  log_step(7, 'STG_RESULTS', 'Fastest-lap time m:ss.sss -> seconds', SQL%ROWCOUNT);

  COMMIT;
END;
/

-- ---------------------------------------------------------------------------
-- Step 8: duplicates - keep the first copy of each key, delete the others
-- ---------------------------------------------------------------------------
DECLARE
  PROCEDURE dedupe (p_table VARCHAR2, p_key VARCHAR2) IS
    v_rows NUMBER;
  BEGIN
    EXECUTE IMMEDIATE 'DELETE FROM ' || p_table || ' WHERE ROWID NOT IN '
                   || '(SELECT MIN(ROWID) FROM ' || p_table || ' GROUP BY ' || p_key || ')';
    v_rows := SQL%ROWCOUNT;
    INSERT INTO stg_cleaning_log (step_no, staging_table, action, rows_changed)
    VALUES (8, p_table, 'Duplicate rows removed (key ' || p_key || ')', v_rows);
  END dedupe;
BEGIN
  dedupe('STG_CIRCUITS',     'circuit_id');
  dedupe('STG_CONSTRUCTORS', 'constructor_id');
  dedupe('STG_DRIVERS',      'driver_id');
  dedupe('STG_STATUS',       'status_id');
  dedupe('STG_RACES',        'race_id');
  dedupe('STG_RESULTS',      'result_id');
  dedupe('STG_PIT_STOPS',    'race_id, driver_id, stop_no');
  COMMIT;
END;
/

-- ---------------------------------------------------------------------------
-- Step 9: every value that will become a NUMBER or a DATE must convert.
-- VALIDATE_CONVERSION returns 0 when a value would fail. Expect 0 rows.
-- ---------------------------------------------------------------------------
INSERT INTO stg_cleaning_log (step_no, staging_table, action, rows_changed)
SELECT 9, 'STG_RACES', 'Rows with a number or date that will not convert', COUNT(*)
FROM   stg_races
WHERE  VALIDATE_CONVERSION(race_id AS NUMBER) = 0 OR VALIDATE_CONVERSION(season_year AS NUMBER) = 0
OR     VALIDATE_CONVERSION(round_no AS NUMBER) = 0 OR VALIDATE_CONVERSION(circuit_id AS NUMBER) = 0
OR     VALIDATE_CONVERSION(race_date AS DATE, 'YYYY-MM-DD') = 0;

INSERT INTO stg_cleaning_log (step_no, staging_table, action, rows_changed)
SELECT 9, 'STG_RESULTS', 'Rows with a number that will not convert', COUNT(*)
FROM   stg_results
WHERE  VALIDATE_CONVERSION(result_id AS NUMBER) = 0      OR VALIDATE_CONVERSION(race_id AS NUMBER) = 0
OR     VALIDATE_CONVERSION(driver_id AS NUMBER) = 0      OR VALIDATE_CONVERSION(constructor_id AS NUMBER) = 0
OR     VALIDATE_CONVERSION(status_id AS NUMBER) = 0      OR VALIDATE_CONVERSION(grid AS NUMBER) = 0
OR     VALIDATE_CONVERSION(position AS NUMBER) = 0       OR VALIDATE_CONVERSION(position_order AS NUMBER) = 0
OR     VALIDATE_CONVERSION(points AS NUMBER) = 0         OR VALIDATE_CONVERSION(laps AS NUMBER) = 0
OR     VALIDATE_CONVERSION(milliseconds AS NUMBER) = 0   OR VALIDATE_CONVERSION(fastest_lap AS NUMBER) = 0
OR     VALIDATE_CONVERSION(rank_no AS NUMBER) = 0        OR VALIDATE_CONVERSION(fastest_lap_time AS NUMBER) = 0;

INSERT INTO stg_cleaning_log (step_no, staging_table, action, rows_changed)
SELECT 9, 'STG_PIT_STOPS', 'Rows with a number that will not convert', COUNT(*)
FROM   stg_pit_stops
WHERE  VALIDATE_CONVERSION(race_id AS NUMBER) = 0 OR VALIDATE_CONVERSION(driver_id AS NUMBER) = 0
OR     VALIDATE_CONVERSION(stop_no AS NUMBER) = 0 OR VALIDATE_CONVERSION(lap_no AS NUMBER) = 0
OR     VALIDATE_CONVERSION(milliseconds AS NUMBER) = 0;
COMMIT;

-- ---------------------------------------------------------------------------
-- The cleaning log
-- ---------------------------------------------------------------------------
CLEAR SCREEN
SHOW CON_NAME
PROMPT === Cleaning log: what each step changed
CLEAR COLUMNS
COLUMN step_no       FORMAT 99   HEADING 'STEP'
COLUMN staging_table FORMAT A16
COLUMN action        FORMAT A52
COLUMN rows_changed  FORMAT 999,990
SELECT step_no, staging_table, action, rows_changed
FROM   stg_cleaning_log
WHERE  rows_changed > 0 OR step_no >= 8
ORDER  BY step_no, staging_table;

PROMPT === Steps 1-3 with nothing to change in a table are left out above (0 rows)
