-- ============================================================================
-- INSY 8311 - Database Development with PL/SQL | Capstone Phase IV
-- Student    : Shimwa Ray Vladan
-- Student ID : 20251SEN157
-- Group      : Tuesday (tue)
-- Project    : F1 Race Results and Pit-Stop Strategy Tracker
-- PDB        : tue_20251sen157_ray_f1pit_db   (run as ray_admin)
-- Script     : database/tests/08_constraint_tests.sql
-- Purpose    : Task 3 - prove each constraint type works: every statement
--              below breaks one constraint and must be REJECTED with the
--              Oracle error shown in its title. The DEFAULT test is the only
--              one that must succeed. Everything is rolled back at the end.
-- ============================================================================

SET ECHO ON
SET FEEDBACK ON
SET LINESIZE 200
SET PAGESIZE 100
CLEAR SCREEN
SHOW CON_NAME
SELECT TO_CHAR(SYSDATE, 'YYYY-MM-DD HH24:MI:SS') AS tested_at FROM dual;

PROMPT === 1. PRIMARY KEY: circuit 1 already exists -> ORA-00001 (PK_CIRCUIT)
INSERT INTO circuit (circuit_id, name, location, country) VALUES (1, 'Test Circuit', 'Kigali', 'Rwanda');

PROMPT === 2. UNIQUE: two rounds 1 in season 2023 -> ORA-00001 (UQ_RACE_SEASON_ROUND)
INSERT INTO race (season_year, round_no, circuit_id, name, race_date)
VALUES (2023, 1, 1, 'Test Grand Prix', DATE '2023-12-31');

PROMPT === 3. NOT NULL: a team must have a name -> ORA-01400 (NAME)
INSERT INTO constructor (name, nationality) VALUES (NULL, 'Rwandan');

PROMPT === 4. FOREIGN KEY: driver 99999 does not exist -> ORA-02291 (FK_PIT_STOP_DRIVER)
INSERT INTO pit_stop (race_id, driver_id, stop_no, lap_no, duration_ms) VALUES (1100, 99999, 1, 10, 23000);
PAUSE  Screenshot now (Win+PrtScn), then press Enter ...
CLEAR SCREEN

PROMPT === 5a. CHECK: points cannot be negative -> ORA-02290 (CK_RESULT_POINTS)
UPDATE result SET points = -1 WHERE result_id = 1;

PROMPT === 5b. CHECK: a pit stop must take some time -> ORA-02290 (CK_PIT_STOP_DURATION_MS)
UPDATE pit_stop SET duration_ms = 0 WHERE race_id = 841 AND stop_no = 1 AND ROWNUM = 1;

PROMPT === 5c. CHECK: race date must be in its season -> ORA-02290 (CK_RACE_RACE_DATE)
UPDATE race SET race_date = DATE '2022-03-05' WHERE season_year = 2023 AND round_no = 1;

PROMPT === 5d. CHECK: start time must be HH24:MI:SS -> ORA-02290 (CK_RACE_RACE_TIME)
UPDATE race SET race_time = '25:00' WHERE season_year = 2023 AND round_no = 1;

PROMPT === 5e. CHECK: driver code must look like D123 -> ORA-02290 (CK_DRIVER_DRIVER_CODE)
UPDATE driver SET driver_code = 'HAM' WHERE driver_id = 1;

PROMPT === 5f. CHECK: fastest lap time without its lap number -> ORA-02290 (CK_RESULT_FASTEST_LAP_TIME)
UPDATE result SET fastest_lap_no = NULL WHERE result_id = 1;
PAUSE  Screenshot now (Win+PrtScn), then press Enter ...
CLEAR SCREEN

PROMPT === 6. DEFAULT: insert a team without constructor_id -> accepted, id from seq_constructor
INSERT INTO constructor (name, nationality) VALUES ('Test Racing', 'Rwandan');
COLUMN name FORMAT A14
SELECT constructor_id, name, nationality FROM constructor WHERE name = 'Test Racing';

PROMPT === 6b. DEFAULT: an audit row gets changed_by = USER and changed_at = now
INSERT INTO audit_log (result_id, action) VALUES (1, 'DELETE');
COLUMN changed_by FORMAT A12
COLUMN changed_at FORMAT A28
SELECT audit_id, result_id, action, changed_by, changed_at FROM audit_log;

PROMPT === 7. READ ONLY view: no update through vw_race_results -> ORA-42399
UPDATE vw_race_results SET points = 100 WHERE result_id = 1;

PROMPT === 8. CHECK OPTION view: a result cannot be "unclassified" through vw_classified_results -> ORA-01402
UPDATE vw_classified_results SET finish_position = NULL WHERE result_id = 1;

ROLLBACK;

PROMPT === After ROLLBACK: the test rows are gone and the data is unchanged
SELECT (SELECT COUNT(*) FROM constructor WHERE name = 'Test Racing') AS test_teams_left,
       (SELECT COUNT(*) FROM audit_log)                              AS audit_rows
FROM   dual;
SET ECHO OFF
