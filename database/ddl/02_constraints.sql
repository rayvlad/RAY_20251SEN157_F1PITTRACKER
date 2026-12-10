-- ============================================================================
-- INSY 8311 - Database Development with PL/SQL | Capstone Phase IV
-- Student    : Shimwa Ray Vladan
-- Student ID : 20251SEN157
-- Group      : Tuesday (tue)
-- Project    : F1 Race Results and Pit-Stop Strategy Tracker
-- PDB        : tue_20251sen157_ray_f1pit_db   (run as ray_admin)
-- Script     : database/ddl/02_constraints.sql
-- Purpose    : Task 3 and Task 4 - primary keys, unique keys, foreign keys
--              (with their delete rules) and check constraints, every one
--              named by the course convention. The indexes behind PK and
--              UNIQUE go to the index tablespace F1PIT_IDX.
--              Run on the empty tables, before the load: Oracle then checks
--              every loaded row (constraints stay ENABLED VALIDATED, none
--              is disabled for the load).
-- Shared-drive exception:
--              (race_id, finish_position) is NOT declared UNIQUE. In 1950-1961
--              two drivers sometimes shared one car and were both given the
--              same place (82 rows), and position_order repeats in 123 rows
--              (1950-1964) for the same reason. These are true historical
--              facts, so they are loaded as they are. A trigger in a later
--              phase stops a new result from repeating a place.
--              (race_id, driver_id) is not unique either: 91 rows in
--              1950-1978 are a second car driven by the same driver.
-- ============================================================================

SET ECHO OFF
SET FEEDBACK ON
SET LINESIZE 200
SET PAGESIZE 100
CLEAR SCREEN
SHOW CON_NAME

-- ===========================================================================
-- PRIMARY KEY  (pk_<table>)
-- ===========================================================================
ALTER TABLE circuit       ADD CONSTRAINT pk_circuit       PRIMARY KEY (circuit_id)     USING INDEX TABLESPACE f1pit_idx;
ALTER TABLE driver        ADD CONSTRAINT pk_driver        PRIMARY KEY (driver_id)      USING INDEX TABLESPACE f1pit_idx;
ALTER TABLE constructor   ADD CONSTRAINT pk_constructor   PRIMARY KEY (constructor_id) USING INDEX TABLESPACE f1pit_idx;
ALTER TABLE result_status ADD CONSTRAINT pk_result_status PRIMARY KEY (status_id)      USING INDEX TABLESPACE f1pit_idx;
ALTER TABLE race          ADD CONSTRAINT pk_race          PRIMARY KEY (race_id)        USING INDEX TABLESPACE f1pit_idx;
ALTER TABLE result        ADD CONSTRAINT pk_result        PRIMARY KEY (result_id)      USING INDEX TABLESPACE f1pit_idx;
-- natural composite key: one row per stop number, per driver, per race
ALTER TABLE pit_stop      ADD CONSTRAINT pk_pit_stop      PRIMARY KEY (race_id, driver_id, stop_no) USING INDEX TABLESPACE f1pit_idx;
ALTER TABLE audit_log     ADD CONSTRAINT pk_audit_log     PRIMARY KEY (audit_id)       USING INDEX TABLESPACE f1pit_idx;

-- ===========================================================================
-- UNIQUE  (uq_<table>_<column>)
-- ===========================================================================
ALTER TABLE circuit       ADD CONSTRAINT uq_circuit_name
  UNIQUE (name)                   USING INDEX TABLESPACE f1pit_idx;
ALTER TABLE driver        ADD CONSTRAINT uq_driver_driver_code
  UNIQUE (driver_code)            USING INDEX TABLESPACE f1pit_idx;
ALTER TABLE constructor   ADD CONSTRAINT uq_constructor_name
  UNIQUE (name)                   USING INDEX TABLESPACE f1pit_idx;
ALTER TABLE result_status ADD CONSTRAINT uq_result_status_status
  UNIQUE (status)                 USING INDEX TABLESPACE f1pit_idx;
-- a season cannot have two rounds with the same number
ALTER TABLE race          ADD CONSTRAINT uq_race_season_round
  UNIQUE (season_year, round_no)  USING INDEX TABLESPACE f1pit_idx;

-- ===========================================================================
-- FOREIGN KEY  (fk_<child>_<parent>) with the delete rule of Task 4
-- ===========================================================================
-- NO ACTION: a circuit that has hosted races cannot be deleted
ALTER TABLE race     ADD CONSTRAINT fk_race_circuit
  FOREIGN KEY (circuit_id)     REFERENCES circuit (circuit_id);

-- ON DELETE CASCADE: a result cannot exist without its race; if a race is
-- removed (entered by mistake, or cancelled) its results go with it
ALTER TABLE result   ADD CONSTRAINT fk_result_race
  FOREIGN KEY (race_id)        REFERENCES race (race_id) ON DELETE CASCADE;

-- NO ACTION: a driver's or team's history must never be lost
ALTER TABLE result   ADD CONSTRAINT fk_result_driver
  FOREIGN KEY (driver_id)      REFERENCES driver (driver_id);
ALTER TABLE result   ADD CONSTRAINT fk_result_constructor
  FOREIGN KEY (constructor_id) REFERENCES constructor (constructor_id);

-- ON DELETE SET NULL: if a status label is retired (e.g. merged with
-- another), the result stays and only its status becomes unknown
ALTER TABLE result   ADD CONSTRAINT fk_result_result_status
  FOREIGN KEY (status_id)      REFERENCES result_status (status_id) ON DELETE SET NULL;

-- ON DELETE CASCADE: a pit stop cannot exist without its race
ALTER TABLE pit_stop ADD CONSTRAINT fk_pit_stop_race
  FOREIGN KEY (race_id)        REFERENCES race (race_id) ON DELETE CASCADE;

-- NO ACTION: a driver with pit stops cannot be deleted
ALTER TABLE pit_stop ADD CONSTRAINT fk_pit_stop_driver
  FOREIGN KEY (driver_id)      REFERENCES driver (driver_id);

-- ===========================================================================
-- CHECK  (ck_<table>_<column>)
-- ===========================================================================
-- DRIVER: code made by the anonymisation script, D + 3 or 4 digits
ALTER TABLE driver ADD CONSTRAINT ck_driver_driver_code
  CHECK (REGEXP_LIKE(driver_code, '^D[0-9]{3,4}$'));

-- RACE
-- the championship began in 1950
ALTER TABLE race ADD CONSTRAINT ck_race_season_year
  CHECK (season_year BETWEEN 1950 AND 2100);
-- the longest season so far has 24
ALTER TABLE race ADD CONSTRAINT ck_race_round_no
  CHECK (round_no BETWEEN 1 AND 30);
-- a race is held in its own season
ALTER TABLE race ADD CONSTRAINT ck_race_race_date
  CHECK (EXTRACT(YEAR FROM race_date) = season_year);
ALTER TABLE race ADD CONSTRAINT ck_race_race_time
  CHECK (race_time IS NULL
         OR REGEXP_LIKE(race_time, '^([01][0-9]|2[0-3]):[0-5][0-9]:[0-5][0-9]$'));

-- RESULT
-- 0 = started from the pit lane
ALTER TABLE result ADD CONSTRAINT ck_result_grid_position
  CHECK (grid_position >= 0);
ALTER TABLE result ADD CONSTRAINT ck_result_finish_position
  CHECK (finish_position IS NULL OR finish_position >= 1);
ALTER TABLE result ADD CONSTRAINT ck_result_position_order
  CHECK (position_order >= 1);
ALTER TABLE result ADD CONSTRAINT ck_result_points
  CHECK (points >= 0);
-- 0 = out on the first lap
ALTER TABLE result ADD CONSTRAINT ck_result_laps
  CHECK (laps >= 0);
ALTER TABLE result ADD CONSTRAINT ck_result_race_time_ms
  CHECK (race_time_ms IS NULL OR race_time_ms > 0);
ALTER TABLE result ADD CONSTRAINT ck_result_fastest_lap_no
  CHECK (fastest_lap_no IS NULL OR fastest_lap_no >= 1);
ALTER TABLE result ADD CONSTRAINT ck_result_fastest_lap_rank
  CHECK (fastest_lap_rank IS NULL OR fastest_lap_rank >= 1);
-- the fastest lap number and its time are recorded together or not at all
ALTER TABLE result ADD CONSTRAINT ck_result_fastest_lap_time
  CHECK ((fastest_lap_time IS NULL AND fastest_lap_no IS NULL)
      OR (fastest_lap_time > 0     AND fastest_lap_no IS NOT NULL));

-- PIT_STOP
ALTER TABLE pit_stop ADD CONSTRAINT ck_pit_stop_stop_no
  CHECK (stop_no >= 1);
ALTER TABLE pit_stop ADD CONSTRAINT ck_pit_stop_lap_no
  CHECK (lap_no >= 1);
ALTER TABLE pit_stop ADD CONSTRAINT ck_pit_stop_duration_ms
  CHECK (duration_ms > 0);

-- AUDIT_LOG
ALTER TABLE audit_log ADD CONSTRAINT ck_audit_log_action
  CHECK (action IN ('INSERT', 'UPDATE', 'DELETE'));
-- an UPDATE row names the changed column; INSERT and DELETE rows do not
ALTER TABLE audit_log ADD CONSTRAINT ck_audit_log_column_name
  CHECK ((action = 'UPDATE' AND column_name IS NOT NULL)
      OR (action IN ('INSERT', 'DELETE') AND column_name IS NULL));

-- ===========================================================================
-- Status of every constraint (Task 3): name, type, table, status, validated
-- P = primary key, U = unique, R = foreign key, C = check / NOT NULL
-- ===========================================================================
CLEAR SCREEN
COLUMN constraint_name FORMAT A28
COLUMN type            FORMAT A11
COLUMN table_name      FORMAT A14
COLUMN delete_rule     FORMAT A11
SELECT constraint_name,
       DECODE(constraint_type, 'P', 'PRIMARY KEY', 'U', 'UNIQUE', 'R', 'FOREIGN KEY',
              'C', CASE WHEN constraint_name LIKE 'NN\_%' ESCAPE '\' THEN 'NOT NULL' ELSE 'CHECK' END) AS type,
       table_name, status, validated, delete_rule
FROM   user_constraints
WHERE  table_name IN ('CIRCUIT','DRIVER','CONSTRUCTOR','RESULT_STATUS','RACE','RESULT','PIT_STOP','AUDIT_LOG')
ORDER  BY table_name, constraint_type, constraint_name;

COLUMN type FORMAT A14
PROMPT === Totals per type, and any constraint with a system name (expect none)
SELECT DECODE(constraint_type, 'P', 'PRIMARY KEY', 'U', 'UNIQUE', 'R', 'FOREIGN KEY', 'C', 'CHECK/NOT NULL') AS type,
       COUNT(*) AS total,
       SUM(CASE WHEN constraint_name LIKE 'SYS\_%' ESCAPE '\' THEN 1 ELSE 0 END) AS system_named
FROM   user_constraints
WHERE  table_name IN ('CIRCUIT','DRIVER','CONSTRUCTOR','RESULT_STATUS','RACE','RESULT','PIT_STOP','AUDIT_LOG')
GROUP  BY constraint_type
ORDER  BY 1;
