-- ============================================================================
-- INSY 8311 - Database Development with PL/SQL | Capstone Phase IV
-- Student    : Shimwa Ray Vladan
-- Student ID : 20251SEN157
-- Group      : Tuesday (tue)
-- Project    : F1 Race Results and Pit-Stop Strategy Tracker
-- PDB        : tue_20251sen157_ray_f1pit_db   (run as ray_admin)
-- Script     : database/tests/09_cascade_tests.sql
-- Purpose    : Task 4 - demonstrate the three delete rules by deleting a
--              parent row and showing what happens to its child rows:
--                ON DELETE CASCADE   fk_result_race, fk_pit_stop_race
--                                    -> the race's results and pit stops are deleted
--                ON DELETE SET NULL  fk_result_result_status
--                                    -> the result stays, status_id becomes NULL
--                NO ACTION           fk_result_driver, fk_pit_stop_driver
--                                    -> the delete is rejected (ORA-02292)
--              and how a key update is handled without ON UPDATE CASCADE.
--              Every test ends with ROLLBACK, so the real data is not changed.
-- ============================================================================

SET ECHO ON
SET FEEDBACK ON
SET LINESIZE 200
SET PAGESIZE 100
CLEAR SCREEN
SHOW CON_NAME
SELECT TO_CHAR(SYSDATE, 'YYYY-MM-DD HH24:MI:SS') AS tested_at FROM dual;

-- ===========================================================================
-- 1. ON DELETE CASCADE: delete race 841 (2011 Australian GP) -> its results
--    and pit stops are deleted with it
-- ===========================================================================
PROMPT === Before: race 841, its results and its pit stops
SELECT (SELECT COUNT(*) FROM race     WHERE race_id = 841) AS race_rows,
       (SELECT COUNT(*) FROM result   WHERE race_id = 841) AS results,
       (SELECT COUNT(*) FROM pit_stop WHERE race_id = 841) AS pit_stops
FROM   dual;

DELETE FROM race WHERE race_id = 841;

PROMPT === After: the race is gone and so are its results and pit stops (expect 0, 0, 0)
SELECT (SELECT COUNT(*) FROM race     WHERE race_id = 841) AS race_rows,
       (SELECT COUNT(*) FROM result   WHERE race_id = 841) AS results,
       (SELECT COUNT(*) FROM pit_stop WHERE race_id = 841) AS pit_stops
FROM   dual;
ROLLBACK;

-- ===========================================================================
-- 2. ON DELETE SET NULL: delete a status used by one result -> the result
--    stays, its status_id becomes NULL
-- ===========================================================================
COLUMN sid NEW_VALUE status_id
SELECT status_id AS sid FROM (
  SELECT status_id FROM result WHERE status_id IS NOT NULL
  GROUP BY status_id ORDER BY COUNT(*), status_id)
WHERE ROWNUM = 1;

PROMPT === Before: results with status &status_id, and results with no status
SELECT (SELECT COUNT(*) FROM result WHERE status_id = &status_id) AS results_with_status,
       (SELECT COUNT(*) FROM result WHERE status_id IS NULL)     AS results_without_status
FROM   dual;

DELETE FROM result_status WHERE status_id = &status_id;

PROMPT === After: the status is gone, its result is kept with status_id = NULL
SELECT (SELECT COUNT(*) FROM result_status WHERE status_id = &status_id) AS status_left,
       (SELECT COUNT(*) FROM result WHERE status_id = &status_id)        AS results_with_status,
       (SELECT COUNT(*) FROM result WHERE status_id IS NULL)            AS results_without_status
FROM   dual;
ROLLBACK;
PAUSE  Screenshot now (Win+PrtScn), then press Enter ...
CLEAR SCREEN

-- ===========================================================================
-- 3. NO ACTION: delete driver 1, who has results and pit stops -> rejected
-- ===========================================================================
PROMPT === Before: driver 1, results and pit stops
SELECT (SELECT COUNT(*) FROM result   WHERE driver_id = 1) AS results,
       (SELECT COUNT(*) FROM pit_stop WHERE driver_id = 1) AS pit_stops
FROM   dual;

DELETE FROM driver WHERE driver_id = 1;

PROMPT === After: the delete was rejected (ORA-02292), driver 1 and the history are still there
SELECT (SELECT COUNT(*) FROM driver   WHERE driver_id = 1) AS driver_left,
       (SELECT COUNT(*) FROM result   WHERE driver_id = 1) AS results,
       (SELECT COUNT(*) FROM pit_stop WHERE driver_id = 1) AS pit_stops
FROM   dual;
ROLLBACK;

-- ===========================================================================
-- 4. Key updates without ON UPDATE CASCADE
--    Oracle has no ON UPDATE CASCADE, so a parent key that has children
--    cannot simply be changed: the update is rejected (ORA-02292).
--    Our keys are ids that never need to change (names and codes live in
--    other columns). If one ever must change: insert the parent with the new
--    id, move the children to it (UPDATE ... SET race_id = new), then
--    delete the old parent - all in one transaction.
-- ===========================================================================
PROMPT === Changing a race id that has results -> rejected (ORA-02292)
UPDATE race SET race_id = 9999 WHERE race_id = 1100;

PROMPT === The safe way, in one transaction: new parent, move the children, delete the old parent
COLUMN rnd NEW_VALUE old_round
SELECT round_no AS rnd FROM race WHERE race_id = 1100;
-- the copy first takes round 30 (free), because (season, round) must stay unique
INSERT INTO race (race_id, season_year, round_no, circuit_id, name, race_date, race_time)
SELECT 9999, season_year, 30, circuit_id, name, race_date, race_time
FROM   race WHERE race_id = 1100;
UPDATE result   SET race_id = 9999 WHERE race_id = 1100;
UPDATE pit_stop SET race_id = 9999 WHERE race_id = 1100;
DELETE FROM race WHERE race_id = 1100;
UPDATE race SET round_no = &old_round WHERE race_id = 9999;

SELECT (SELECT COUNT(*) FROM race     WHERE race_id = 1100) AS old_race,
       (SELECT COUNT(*) FROM result   WHERE race_id = 9999) AS results_on_9999,
       (SELECT COUNT(*) FROM pit_stop WHERE race_id = 9999) AS pit_stops_on_9999
FROM   dual;
ROLLBACK;
SET ECHO OFF
