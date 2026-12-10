-- ============================================================================
-- INSY 8311 - Database Development with PL/SQL | Capstone Phase IV
-- Student    : Shimwa Ray Vladan
-- Student ID : 20251SEN157
-- Group      : Tuesday (tue)
-- Project    : F1 Race Results and Pit-Stop Strategy Tracker
-- PDB        : tue_20251sen157_ray_f1pit_db   (run as ray_admin)
-- Script     : database/ddl/01_create_tables.sql
-- Purpose    : Task 3 - create the sequences and the 8 tables in the data
--              tablespace F1PIT_DATA, parent tables before child tables.
--              Columns, NOT NULL and DEFAULT are defined here; primary keys,
--              unique, foreign keys and check constraints are in 02.
-- Notes      : * Every NOT NULL is a named constraint (nn_<table>_<column>),
--                so no system name (SYS_C...) is ever generated.
--              * The ids of the loaded rows come from the Kaggle files and
--                are kept, so results, pit stops and races still match.
--                New rows get their id from a sequence (DEFAULT seq_...),
--                which 07_load_tables.sql moves past the highest loaded id.
--                A sequence DEFAULT is used instead of IDENTITY because
--                IDENTITY creates an unnamed SYS_C NOT NULL constraint.
--              * Text columns use CHAR semantics (VARCHAR2(n CHAR)) because
--                names such as "Autódromo José Carlos Pace" or "Nürburgring"
--                need more than one byte per letter in UTF-8.
-- ============================================================================

SET ECHO OFF
SET FEEDBACK ON
SET LINESIZE 200
SET PAGESIZE 100
CLEAR SCREEN
SHOW CON_NAME
SHOW USER

-- ---------------------------------------------------------------------------
-- Clean start: drop the tables and sequences if this script is run again.
-- ---------------------------------------------------------------------------
BEGIN
  FOR t IN (SELECT table_name FROM user_tables
            WHERE table_name IN ('AUDIT_LOG','PIT_STOP','RESULT','RACE','RESULT_STATUS',
                                 'CONSTRUCTOR','DRIVER','CIRCUIT')) LOOP
    EXECUTE IMMEDIATE 'DROP TABLE ' || t.table_name || ' CASCADE CONSTRAINTS PURGE';
  END LOOP;
  FOR s IN (SELECT sequence_name FROM user_sequences WHERE sequence_name LIKE 'SEQ\_%' ESCAPE '\') LOOP
    EXECUTE IMMEDIATE 'DROP SEQUENCE ' || s.sequence_name;
  END LOOP;
END;
/

-- ---------------------------------------------------------------------------
-- Sequences for the surrogate keys of new rows (PIT_STOP has a natural key)
-- ---------------------------------------------------------------------------
CREATE SEQUENCE seq_circuit       START WITH 1 INCREMENT BY 1 NOCACHE;
CREATE SEQUENCE seq_driver        START WITH 1 INCREMENT BY 1 NOCACHE;
CREATE SEQUENCE seq_constructor   START WITH 1 INCREMENT BY 1 NOCACHE;
CREATE SEQUENCE seq_result_status START WITH 1 INCREMENT BY 1 NOCACHE;
CREATE SEQUENCE seq_race          START WITH 1 INCREMENT BY 1 NOCACHE;
CREATE SEQUENCE seq_result        START WITH 1 INCREMENT BY 1 CACHE 20;
CREATE SEQUENCE seq_audit_log     START WITH 1 INCREMENT BY 1 CACHE 20;

-- ---------------------------------------------------------------------------
-- 1. CIRCUIT  (parent of RACE)
-- ---------------------------------------------------------------------------
CREATE TABLE circuit (
  circuit_id   NUMBER(6)          DEFAULT seq_circuit.NEXTVAL,
  name         VARCHAR2(60 CHAR)  CONSTRAINT nn_circuit_name     NOT NULL,
  location     VARCHAR2(40 CHAR)  CONSTRAINT nn_circuit_location NOT NULL,
  country      VARCHAR2(30 CHAR)  CONSTRAINT nn_circuit_country  NOT NULL
) TABLESPACE f1pit_data;

-- ---------------------------------------------------------------------------
-- 2. DRIVER  (parent of RESULT and PIT_STOP) - anonymised
-- ---------------------------------------------------------------------------
CREATE TABLE driver (
  driver_id    NUMBER(6)          DEFAULT seq_driver.NEXTVAL,
  driver_code  VARCHAR2(5)        CONSTRAINT nn_driver_driver_code NOT NULL,
  nationality  VARCHAR2(30 CHAR)  CONSTRAINT nn_driver_nationality NOT NULL
) TABLESPACE f1pit_data;

-- ---------------------------------------------------------------------------
-- 3. CONSTRUCTOR  (team, parent of RESULT)
-- ---------------------------------------------------------------------------
CREATE TABLE constructor (
  constructor_id  NUMBER(6)          DEFAULT seq_constructor.NEXTVAL,
  name            VARCHAR2(50 CHAR)  CONSTRAINT nn_constructor_name        NOT NULL,
  nationality     VARCHAR2(30 CHAR)  CONSTRAINT nn_constructor_nationality NOT NULL
) TABLESPACE f1pit_data;

-- ---------------------------------------------------------------------------
-- 4. RESULT_STATUS  (lookup, parent of RESULT)
-- ---------------------------------------------------------------------------
CREATE TABLE result_status (
  status_id    NUMBER(4)          DEFAULT seq_result_status.NEXTVAL,
  status       VARCHAR2(30 CHAR)  CONSTRAINT nn_result_status_status NOT NULL
) TABLESPACE f1pit_data;

-- ---------------------------------------------------------------------------
-- 5. RACE  (child of CIRCUIT, parent of RESULT and PIT_STOP)
--    race_time is the start time as text HH24:MI:SS (Oracle has no TIME
--    type); it is empty for most races before 2005.
-- ---------------------------------------------------------------------------
CREATE TABLE race (
  race_id      NUMBER(6)          DEFAULT seq_race.NEXTVAL,
  season_year  NUMBER(4)          CONSTRAINT nn_race_season_year NOT NULL,
  round_no     NUMBER(2)          CONSTRAINT nn_race_round_no    NOT NULL,
  circuit_id   NUMBER(6)          CONSTRAINT nn_race_circuit_id  NOT NULL,
  name         VARCHAR2(60 CHAR)  CONSTRAINT nn_race_name        NOT NULL,
  race_date    DATE               CONSTRAINT nn_race_race_date   NOT NULL,
  race_time    VARCHAR2(8)
) TABLESPACE f1pit_data;

-- ---------------------------------------------------------------------------
-- 6. RESULT  (child of RACE, DRIVER, CONSTRUCTOR and RESULT_STATUS)
--    status_id is nullable on purpose: ON DELETE SET NULL keeps the result
--    when its status label is removed.
--    finish_position is empty when the driver was not classified.
-- ---------------------------------------------------------------------------
CREATE TABLE result (
  result_id         NUMBER(8)     DEFAULT seq_result.NEXTVAL,
  race_id           NUMBER(6)     CONSTRAINT nn_result_race_id        NOT NULL,
  driver_id         NUMBER(6)     CONSTRAINT nn_result_driver_id      NOT NULL,
  constructor_id    NUMBER(6)     CONSTRAINT nn_result_constructor_id NOT NULL,
  status_id         NUMBER(4),
  grid_position     NUMBER(2)     CONSTRAINT nn_result_grid_position  NOT NULL,
  finish_position   NUMBER(2),
  position_order    NUMBER(2)     CONSTRAINT nn_result_position_order NOT NULL,
  points            NUMBER(5,2)   DEFAULT 0 CONSTRAINT nn_result_points NOT NULL,
  laps              NUMBER(3)     DEFAULT 0 CONSTRAINT nn_result_laps   NOT NULL,
  race_time_ms      NUMBER(9),
  fastest_lap_no    NUMBER(3),
  fastest_lap_rank  NUMBER(2),
  fastest_lap_time  NUMBER(7,3)
) TABLESPACE f1pit_data;

-- ---------------------------------------------------------------------------
-- 7. PIT_STOP  (child of RACE and DRIVER) - natural composite key
-- ---------------------------------------------------------------------------
CREATE TABLE pit_stop (
  race_id      NUMBER(6)   CONSTRAINT nn_pit_stop_race_id     NOT NULL,
  driver_id    NUMBER(6)   CONSTRAINT nn_pit_stop_driver_id   NOT NULL,
  stop_no      NUMBER(2)   CONSTRAINT nn_pit_stop_stop_no     NOT NULL,
  lap_no       NUMBER(3)   CONSTRAINT nn_pit_stop_lap_no      NOT NULL,
  duration_ms  NUMBER(8)   CONSTRAINT nn_pit_stop_duration_ms NOT NULL
) TABLESPACE f1pit_data;

-- ---------------------------------------------------------------------------
-- 8. AUDIT_LOG  (history of corrections to RESULT, filled by a trigger in a
--    later phase). result_id has no foreign key so the history survives
--    when a result is deleted.
-- ---------------------------------------------------------------------------
CREATE TABLE audit_log (
  audit_id     NUMBER(10)          DEFAULT seq_audit_log.NEXTVAL,
  result_id    NUMBER(8)           CONSTRAINT nn_audit_log_result_id NOT NULL,
  action       VARCHAR2(6)         CONSTRAINT nn_audit_log_action    NOT NULL,
  column_name  VARCHAR2(30),
  old_value    VARCHAR2(100 CHAR),
  new_value    VARCHAR2(100 CHAR),
  changed_by   VARCHAR2(128)       DEFAULT USER         CONSTRAINT nn_audit_log_changed_by NOT NULL,
  changed_at   TIMESTAMP           DEFAULT SYSTIMESTAMP CONSTRAINT nn_audit_log_changed_at NOT NULL
) TABLESPACE f1pit_data;

-- Confirm: 8 tables, all in F1PIT_DATA
COLUMN table_name      FORMAT A16
COLUMN tablespace_name FORMAT A15
SELECT table_name, tablespace_name FROM user_tables
WHERE  table_name NOT LIKE 'STG%' ORDER BY table_name;

PROMPT
PROMPT === Columns of the 8 tables
COLUMN column_name FORMAT A17
COLUMN data_type   FORMAT A14
COLUMN nullable    FORMAT A8
COLUMN data_default FORMAT A26
SELECT table_name, column_name,
       data_type || CASE WHEN data_type IN ('VARCHAR2','CHAR') THEN '(' || char_length || ')'
                         WHEN data_type = 'NUMBER' AND data_precision IS NOT NULL
                              THEN '(' || data_precision || NVL2(NULLIF(data_scale, 0), ',' || data_scale, '') || ')'
                    END AS data_type,
       nullable
FROM   user_tab_columns
WHERE  table_name IN ('CIRCUIT','DRIVER','CONSTRUCTOR','RESULT_STATUS','RACE','RESULT','PIT_STOP','AUDIT_LOG')
ORDER  BY table_name, column_id;
