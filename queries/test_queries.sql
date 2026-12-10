-- ============================================================================
-- INSY 8311 - Database Development with PL/SQL | Capstone Phase IV
-- Student    : Shimwa Ray Vladan
-- Student ID : 20251SEN157
-- Group      : Tuesday (tue)
-- Project    : F1 Race Results and Pit-Stop Strategy Tracker
-- PDB        : tue_20251sen157_ray_f1pit_db   (run as ray_admin)
-- Script     : queries/test_queries.sql
-- Purpose    : Task 10 - test the loaded data with joins, GROUP BY,
--              subqueries and the views.
-- ============================================================================

SET ECHO OFF
SET FEEDBACK ON
SET LINESIZE 200
SET PAGESIZE 100
CLEAR SCREEN
SHOW CON_NAME

COLUMN race_name        FORMAT A24
COLUMN circuit          FORMAT A28
COLUMN constructor_name FORMAT A16
COLUMN country          FORMAT A12
COLUMN driver_code      FORMAT A6

PROMPT === Q1 JOIN (5 tables): podium of every race of the 2024 season, first 9 rows
SELECT ra.round_no, ra.name AS race_name, re.finish_position AS pos,
       d.driver_code, co.name AS constructor_name, re.points
FROM   result re
JOIN   race ra        ON ra.race_id        = re.race_id
JOIN   driver d       ON d.driver_id       = re.driver_id
JOIN   constructor co ON co.constructor_id = re.constructor_id
JOIN   circuit ci     ON ci.circuit_id     = ra.circuit_id
WHERE  ra.season_year = 2024 AND re.finish_position <= 3
ORDER  BY ra.round_no, re.finish_position
FETCH FIRST 9 ROWS ONLY;

PROMPT === Q2 GROUP BY + HAVING: teams with more than 100 wins
SELECT co.name AS constructor_name, COUNT(*) AS wins
FROM   result re
JOIN   constructor co ON co.constructor_id = re.constructor_id
WHERE  re.finish_position = 1
GROUP  BY co.name
HAVING COUNT(*) > 100
ORDER  BY wins DESC;
PAUSE  Screenshot now (Win+PrtScn), then press Enter ...
CLEAR SCREEN

PROMPT === Q3 GROUP BY: pit-stop strategy per season (2011 onwards)
SELECT ra.season_year,
       COUNT(*)                               AS pit_stops,
       ROUND(COUNT(*) / COUNT(DISTINCT ra.race_id), 1) AS stops_per_race,
       ROUND(MEDIAN(ps.duration_ms) / 1000, 2) AS median_stop_sec
FROM   pit_stop ps
JOIN   race ra ON ra.race_id = ps.race_id
GROUP  BY ra.season_year
ORDER  BY ra.season_year;
PAUSE  Screenshot now (Win+PrtScn), then press Enter ...
CLEAR SCREEN

PROMPT === Q4 SUBQUERY: circuits that hosted more races than the average circuit
SELECT ci.name AS circuit, ci.country, COUNT(*) AS races
FROM   race ra
JOIN   circuit ci ON ci.circuit_id = ra.circuit_id
GROUP  BY ci.name, ci.country
HAVING COUNT(*) > (SELECT AVG(cnt) FROM (SELECT COUNT(*) AS cnt FROM race GROUP BY circuit_id))
ORDER  BY races DESC
FETCH FIRST 10 ROWS ONLY;

PROMPT === Q5 CORRELATED SUBQUERY: 2023 pit stops more than 20% faster than
PROMPT     the average stop of their own race (the 8 quickest)
SELECT d.driver_code, ra.name AS race_name, ps.stop_no, ROUND(ps.duration_ms / 1000, 3) AS stop_sec
FROM   pit_stop ps
JOIN   race ra   ON ra.race_id  = ps.race_id
JOIN   driver d  ON d.driver_id = ps.driver_id
WHERE  ra.season_year = 2023
AND    ps.duration_ms < (SELECT AVG(p2.duration_ms) * 0.8 FROM pit_stop p2 WHERE p2.race_id = ps.race_id)
ORDER  BY ps.duration_ms
FETCH FIRST 8 ROWS ONLY;
PAUSE  Screenshot now (Win+PrtScn), then press Enter ...
CLEAR SCREEN

PROMPT === Q6 VIEW + subquery: champion of each of the last 5 seasons (vw_driver_season_points)
SELECT v.season_year, v.driver_code, v.wins, v.podiums, v.points
FROM   vw_driver_season_points v
WHERE  v.season_year >= 2020
AND    v.points = (SELECT MAX(points) FROM vw_driver_season_points w
                   WHERE  w.season_year = v.season_year)
ORDER  BY v.season_year;

PROMPT === Q7 VIEW: how races ended in 2024 (vw_race_results, GROUP BY status)
COLUMN status FORMAT A20
SELECT status, COUNT(*) AS results
FROM   vw_race_results
WHERE  season_year = 2024
GROUP  BY status
ORDER  BY results DESC
FETCH FIRST 8 ROWS ONLY;
