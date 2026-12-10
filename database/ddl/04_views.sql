-- ============================================================================
-- INSY 8311 - Database Development with PL/SQL | Capstone Phase IV
-- Student    : Shimwa Ray Vladan
-- Student ID : 20251SEN157
-- Group      : Tuesday (tue)
-- Project    : F1 Race Results and Pit-Stop Strategy Tracker
-- PDB        : tue_20251sen157_ray_f1pit_db   (run as ray_admin)
-- Script     : database/ddl/04_views.sql
-- Purpose    : Task 6 - four views (vw_<purpose>) and a query of each:
--                1 vw_race_results          reporting view, 6 tables, WITH READ ONLY
--                2 vw_driver_season_points  summary view (GROUP BY season, driver)
--                3 vw_race_pit_summary      summary view (GROUP BY race)
--                4 vw_classified_results    protected view, WITH CHECK OPTION
-- Run after  : 07_load_tables.sql
-- ============================================================================

SET ECHO OFF
SET FEEDBACK ON
SET LINESIZE 200
SET PAGESIZE 100
CLEAR SCREEN
SHOW CON_NAME

-- ---------------------------------------------------------------------------
-- 1. REPORTING VIEW, WITH READ ONLY: one readable row per driver per race,
--    with the season, circuit, team and how the race ended. It feeds the
--    analysts and the Phase VII dashboard, which must only read. Without the
--    clause, Oracle would let an UPDATE through this join view change RESULT
--    (the key-preserved table); WITH READ ONLY makes every INSERT, UPDATE or
--    DELETE through the view fail with ORA-42399.
--    LEFT JOIN on RESULT_STATUS because status_id may be NULL (SET NULL rule).
-- ---------------------------------------------------------------------------
CREATE OR REPLACE VIEW vw_race_results AS
SELECT ra.race_id,
       ra.season_year,
       ra.round_no,
       ra.name                     AS race_name,
       ra.race_date,
       ci.name                     AS circuit_name,
       ci.country                  AS circuit_country,
       re.result_id,
       d.driver_code,
       d.nationality               AS driver_nationality,
       co.name                     AS constructor_name,
       re.grid_position,
       re.finish_position,
       re.position_order,
       re.points,
       re.laps,
       NVL(st.status, 'Unknown')   AS status
FROM   result re
JOIN   race ra         ON ra.race_id        = re.race_id
JOIN   circuit ci      ON ci.circuit_id     = ra.circuit_id
JOIN   driver d        ON d.driver_id       = re.driver_id
JOIN   constructor co  ON co.constructor_id = re.constructor_id
LEFT JOIN result_status st ON st.status_id  = re.status_id
WITH READ ONLY CONSTRAINT ro_vw_race_results;

-- ---------------------------------------------------------------------------
-- 2. SUMMARY VIEW: one row per driver per season - races started, wins,
--    podiums and points. The season table every fan and team looks at.
-- ---------------------------------------------------------------------------
CREATE OR REPLACE VIEW vw_driver_season_points AS
SELECT ra.season_year,
       d.driver_code,
       COUNT(*)                                                AS races,
       SUM(CASE WHEN re.finish_position = 1 THEN 1 ELSE 0 END) AS wins,
       SUM(CASE WHEN re.finish_position <= 3 THEN 1 ELSE 0 END) AS podiums,
       SUM(re.points)                                          AS points
FROM   result re
JOIN   race ra   ON ra.race_id  = re.race_id
JOIN   driver d  ON d.driver_id = re.driver_id
GROUP  BY ra.season_year, d.driver_code;

-- ---------------------------------------------------------------------------
-- 3. SUMMARY VIEW: pit-stop strategy per race (data exists from 2011) -
--    how many stops, how many drivers stopped, average stops per driver and
--    the average / fastest stop in seconds.
-- ---------------------------------------------------------------------------
CREATE OR REPLACE VIEW vw_race_pit_summary AS
SELECT ra.race_id,
       ra.season_year,
       ra.name                                        AS race_name,
       COUNT(*)                                       AS pit_stops,
       COUNT(DISTINCT ps.driver_id)                   AS drivers_stopping,
       ROUND(COUNT(*) / COUNT(DISTINCT ps.driver_id), 2) AS stops_per_driver,
       ROUND(AVG(ps.duration_ms) / 1000, 3)           AS avg_stop_sec,
       ROUND(MIN(ps.duration_ms) / 1000, 3)           AS fastest_stop_sec
FROM   pit_stop ps
JOIN   race ra ON ra.race_id = ps.race_id
GROUP  BY ra.race_id, ra.season_year, ra.name;

-- ---------------------------------------------------------------------------
-- 4. PROTECTED VIEW, WITH CHECK OPTION: only classified results (a finishing
--    place is set). It is the view used to enter or correct official
--    classifications. CHECK OPTION stops a change made through the view
--    from producing a row the view cannot see: setting finish_position to
--    NULL (= "not classified") through it fails with ORA-01402.
--    CHECK OPTION was chosen instead of READ ONLY because this view must
--    allow corrections, just not ones that move a row out of it.
-- ---------------------------------------------------------------------------
CREATE OR REPLACE VIEW vw_classified_results AS
SELECT result_id, race_id, driver_id, constructor_id, status_id,
       grid_position, finish_position, position_order, points, laps
FROM   result
WHERE  finish_position IS NOT NULL
WITH CHECK OPTION CONSTRAINT ck_vw_classified_results;

-- ===========================================================================
-- Query each view
-- ===========================================================================
COLUMN race_name        FORMAT A24
COLUMN circuit_name     FORMAT A26
COLUMN constructor_name FORMAT A14
COLUMN status           FORMAT A10
COLUMN driver_code      FORMAT A6

PROMPT === 1. vw_race_results: top 10 of the last race in the data
SELECT season_year, round_no, race_name, circuit_name, finish_position AS pos,
       driver_code, constructor_name, points, status
FROM   vw_race_results
WHERE  race_id = (SELECT race_id FROM race
                  WHERE race_date = (SELECT MAX(race_date) FROM race))
AND    position_order <= 10
ORDER  BY position_order;

PROMPT === 2. vw_driver_season_points: 2023 championship, top 5
SELECT season_year, driver_code, races, wins, podiums, points
FROM   vw_driver_season_points
WHERE  season_year = 2023
ORDER  BY points DESC
FETCH FIRST 5 ROWS ONLY;

PAUSE  Screenshot now (Win+PrtScn), then press Enter ...
CLEAR SCREEN

PROMPT === 3. vw_race_pit_summary: the 5 races with the most pit stops
SELECT race_id, season_year, race_name, pit_stops, drivers_stopping,
       stops_per_driver, avg_stop_sec, fastest_stop_sec
FROM   vw_race_pit_summary
ORDER  BY pit_stops DESC
FETCH FIRST 5 ROWS ONLY;

PROMPT === 4. vw_classified_results: classified rows vs all results
SELECT (SELECT COUNT(*) FROM vw_classified_results) AS classified_results,
       (SELECT COUNT(*) FROM result)                AS all_results
FROM   dual;

PROMPT === The 4 views
COLUMN view_name FORMAT A26
SELECT view_name, read_only FROM user_views ORDER BY view_name;
