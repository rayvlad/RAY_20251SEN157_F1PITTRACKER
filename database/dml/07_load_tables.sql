-- ============================================================================
-- INSY 8311 - Database Development with PL/SQL | Capstone Phase IV
-- Student    : Shimwa Ray Vladan
-- Student ID : 20251SEN157
-- Group      : Tuesday (tue)
-- Project    : F1 Race Results and Pit-Stop Strategy Tracker
-- PDB        : tue_20251sen157_ray_f1pit_db   (run as ray_admin)
-- Script     : database/dml/07_load_tables.sql
-- Purpose    : Task 9 - move the cleaned staging data into the 8 tables,
--              parent tables first, then child tables, so every foreign key
--              finds its parent:
--                RESULT_STATUS, CIRCUIT, CONSTRUCTOR, DRIVER  (no parents)
--                RACE        (needs CIRCUIT)
--                RESULT      (needs RACE, DRIVER, CONSTRUCTOR, RESULT_STATUS)
--                PIT_STOP    (needs RACE, DRIVER)
--              Text becomes NUMBER / DATE here (TO_NUMBER, TO_DATE). Raw
--              columns that were dropped in the Phase II field mapping
--              (urls, refs, car number, practice dates ...) are not copied.
--              The constraints are ENABLED during the load, so every row is
--              checked as it goes in. AUDIT_LOG stays empty: it is filled by
--              the audit trigger in a later phase.
-- ============================================================================

SET ECHO OFF
SET FEEDBACK ON
SET LINESIZE 200
SET PAGESIZE 100
CLEAR SCREEN
SHOW CON_NAME

ALTER SESSION SET NLS_NUMERIC_CHARACTERS = '.,';

-- Clean start if run again (children first)
DELETE FROM pit_stop;
DELETE FROM result;
DELETE FROM race;
DELETE FROM driver;
DELETE FROM constructor;
DELETE FROM circuit;
DELETE FROM result_status;
COMMIT;

-- 1. RESULT_STATUS
INSERT INTO result_status (status_id, status)
SELECT TO_NUMBER(status_id), status
FROM   stg_status;

-- 2. CIRCUIT
INSERT INTO circuit (circuit_id, name, location, country)
SELECT TO_NUMBER(circuit_id), name, location, country
FROM   stg_circuits;

-- 3. CONSTRUCTOR
INSERT INTO constructor (constructor_id, name, nationality)
SELECT TO_NUMBER(constructor_id), name, nationality
FROM   stg_constructors;

-- 4. DRIVER (already anonymised: no names, only a code)
INSERT INTO driver (driver_id, driver_code, nationality)
SELECT TO_NUMBER(driver_id), driver_code, nationality
FROM   stg_drivers;

-- 5. RACE
INSERT INTO race (race_id, season_year, round_no, circuit_id, name, race_date, race_time)
SELECT TO_NUMBER(race_id), TO_NUMBER(season_year), TO_NUMBER(round_no), TO_NUMBER(circuit_id),
       name, TO_DATE(race_date, 'YYYY-MM-DD'), time_text
FROM   stg_races;

-- 6. RESULT
INSERT INTO result (result_id, race_id, driver_id, constructor_id, status_id,
                    grid_position, finish_position, position_order, points, laps,
                    race_time_ms, fastest_lap_no, fastest_lap_rank, fastest_lap_time)
SELECT TO_NUMBER(result_id), TO_NUMBER(race_id), TO_NUMBER(driver_id), TO_NUMBER(constructor_id),
       TO_NUMBER(status_id), TO_NUMBER(grid), TO_NUMBER(position), TO_NUMBER(position_order),
       TO_NUMBER(points), TO_NUMBER(laps), TO_NUMBER(milliseconds), TO_NUMBER(fastest_lap),
       TO_NUMBER(rank_no), TO_NUMBER(fastest_lap_time)
FROM   stg_results;

-- 7. PIT_STOP
INSERT INTO pit_stop (race_id, driver_id, stop_no, lap_no, duration_ms)
SELECT TO_NUMBER(race_id), TO_NUMBER(driver_id), TO_NUMBER(stop_no), TO_NUMBER(lap_no),
       TO_NUMBER(milliseconds)
FROM   stg_pit_stops;

COMMIT;

-- ---------------------------------------------------------------------------
-- Move every sequence past the highest loaded id, so new rows (later
-- phases) get the next free number from the DEFAULT.
-- ---------------------------------------------------------------------------
DECLARE
  PROCEDURE restart_seq (p_seq VARCHAR2, p_table VARCHAR2, p_col VARCHAR2) IS
    v_next NUMBER;
  BEGIN
    EXECUTE IMMEDIATE 'SELECT NVL(MAX(' || p_col || '), 0) + 1 FROM ' || p_table INTO v_next;
    EXECUTE IMMEDIATE 'ALTER SEQUENCE ' || p_seq || ' RESTART START WITH ' || v_next;
  END restart_seq;
BEGIN
  restart_seq('seq_circuit',       'circuit',       'circuit_id');
  restart_seq('seq_driver',        'driver',        'driver_id');
  restart_seq('seq_constructor',   'constructor',   'constructor_id');
  restart_seq('seq_result_status', 'result_status', 'status_id');
  restart_seq('seq_race',          'race',          'race_id');
  restart_seq('seq_result',        'result',        'result_id');
  restart_seq('seq_audit_log',     'audit_log',     'audit_id');
END;
/

-- ---------------------------------------------------------------------------
-- Rows in each table
-- ---------------------------------------------------------------------------
CLEAR SCREEN
SHOW CON_NAME
PROMPT === Rows in the 8 tables
COLUMN table_name FORMAT A14
SELECT 'CIRCUIT'       AS table_name, COUNT(*) AS row_count FROM circuit       UNION ALL
SELECT 'CONSTRUCTOR',                 COUNT(*)              FROM constructor   UNION ALL
SELECT 'DRIVER',                      COUNT(*)              FROM driver        UNION ALL
SELECT 'RESULT_STATUS',               COUNT(*)              FROM result_status UNION ALL
SELECT 'RACE',                        COUNT(*)              FROM race          UNION ALL
SELECT 'RESULT',                      COUNT(*)              FROM result        UNION ALL
SELECT 'PIT_STOP',                    COUNT(*)              FROM pit_stop      UNION ALL
SELECT 'AUDIT_LOG',                   COUNT(*)              FROM audit_log;

PROMPT === Next id each sequence will give
COLUMN sequence_name FORMAT A18
SELECT sequence_name, last_number AS next_value FROM user_sequences ORDER BY sequence_name;
