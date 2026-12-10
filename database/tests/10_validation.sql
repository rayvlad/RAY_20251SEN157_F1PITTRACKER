-- ============================================================================
-- INSY 8311 - Database Development with PL/SQL | Capstone Phase IV
-- Student    : Shimwa Ray Vladan
-- Student ID : 20251SEN157
-- Group      : Tuesday (tue)
-- Project    : F1 Race Results and Pit-Stop Strategy Tracker
-- PDB        : tue_20251sen157_ray_f1pit_db   (run as ray_admin)
-- Script     : database/tests/10_validation.sql
-- Purpose    : Task 10 - validate the load:
--                1 row counts: staging vs final table (and why they differ)
--                2 no child row is missing its parent (orphans = 0)
--                3 every constraint is ENABLED and VALIDATED
--                4 the shared-drive rows were loaded on purpose
-- ============================================================================

SET ECHO OFF
SET FEEDBACK ON
SET LINESIZE 200
SET PAGESIZE 100
CLEAR SCREEN
SHOW CON_NAME
SELECT TO_CHAR(SYSDATE, 'YYYY-MM-DD HH24:MI:SS') AS validated_at FROM dual;

PROMPT === 1. Row counts: staging (after cleaning) vs final table. Expect difference 0.
COLUMN table_name FORMAT A14
SELECT 'CIRCUIT' AS table_name, (SELECT COUNT(*) FROM stg_circuits) AS staging_rows,
       (SELECT COUNT(*) FROM circuit) AS table_rows,
       (SELECT COUNT(*) FROM stg_circuits) - (SELECT COUNT(*) FROM circuit) AS difference FROM dual UNION ALL
SELECT 'CONSTRUCTOR', (SELECT COUNT(*) FROM stg_constructors), (SELECT COUNT(*) FROM constructor),
       (SELECT COUNT(*) FROM stg_constructors) - (SELECT COUNT(*) FROM constructor) FROM dual UNION ALL
SELECT 'DRIVER', (SELECT COUNT(*) FROM stg_drivers), (SELECT COUNT(*) FROM driver),
       (SELECT COUNT(*) FROM stg_drivers) - (SELECT COUNT(*) FROM driver) FROM dual UNION ALL
SELECT 'RESULT_STATUS', (SELECT COUNT(*) FROM stg_status), (SELECT COUNT(*) FROM result_status),
       (SELECT COUNT(*) FROM stg_status) - (SELECT COUNT(*) FROM result_status) FROM dual UNION ALL
SELECT 'RACE', (SELECT COUNT(*) FROM stg_races), (SELECT COUNT(*) FROM race),
       (SELECT COUNT(*) FROM stg_races) - (SELECT COUNT(*) FROM race) FROM dual UNION ALL
SELECT 'RESULT', (SELECT COUNT(*) FROM stg_results), (SELECT COUNT(*) FROM result),
       (SELECT COUNT(*) FROM stg_results) - (SELECT COUNT(*) FROM result) FROM dual UNION ALL
SELECT 'PIT_STOP', (SELECT COUNT(*) FROM stg_pit_stops), (SELECT COUNT(*) FROM pit_stop),
       (SELECT COUNT(*) FROM stg_pit_stops) - (SELECT COUNT(*) FROM pit_stop) FROM dual;
PROMPT AUDIT_LOG has no staging table: it starts empty and is filled by a trigger later.

PROMPT === 2. Orphans: child rows whose parent is missing. Expect 0 everywhere.
SELECT (SELECT COUNT(*) FROM race r     WHERE NOT EXISTS (SELECT 1 FROM circuit c       WHERE c.circuit_id = r.circuit_id))         AS race_no_circuit,
       (SELECT COUNT(*) FROM result x   WHERE NOT EXISTS (SELECT 1 FROM race r          WHERE r.race_id = x.race_id))               AS result_no_race,
       (SELECT COUNT(*) FROM result x   WHERE NOT EXISTS (SELECT 1 FROM driver d        WHERE d.driver_id = x.driver_id))           AS result_no_driver,
       (SELECT COUNT(*) FROM result x   WHERE NOT EXISTS (SELECT 1 FROM constructor c   WHERE c.constructor_id = x.constructor_id)) AS result_no_team,
       (SELECT COUNT(*) FROM result x   WHERE x.status_id IS NOT NULL
                                        AND NOT EXISTS (SELECT 1 FROM result_status s   WHERE s.status_id = x.status_id))           AS result_no_status,
       (SELECT COUNT(*) FROM pit_stop p WHERE NOT EXISTS (SELECT 1 FROM race r          WHERE r.race_id = p.race_id))               AS pit_no_race,
       (SELECT COUNT(*) FROM pit_stop p WHERE NOT EXISTS (SELECT 1 FROM driver d        WHERE d.driver_id = p.driver_id))           AS pit_no_driver
FROM   dual;
PAUSE  Screenshot now (Win+PrtScn), then press Enter ...
CLEAR SCREEN

PROMPT === 3. Constraint status per table. Expect every row ENABLED / VALIDATED, 0 other.
COLUMN table_name FORMAT A14
SELECT table_name,
       COUNT(*)                                                                      AS constraints,
       SUM(CASE WHEN status = 'ENABLED' AND validated = 'VALIDATED' THEN 1 ELSE 0 END) AS enabled_validated,
       SUM(CASE WHEN status = 'ENABLED' AND validated = 'VALIDATED' THEN 0 ELSE 1 END) AS other
FROM   user_constraints
WHERE  table_name IN ('CIRCUIT','DRIVER','CONSTRUCTOR','RESULT_STATUS','RACE','RESULT','PIT_STOP','AUDIT_LOG')
AND    constraint_type IN ('P','U','R','C')
GROUP  BY ROLLUP (table_name)
ORDER  BY table_name;

PROMPT === 4. Shared drives (1950-1961): classified results that share a place in one race.
PROMPT     Expect 152 rows, 82 of them repeating a place (data/dataset_card.md). Loaded on
PROMPT     purpose - that is why (race_id, finish_position) is not UNIQUE.
SELECT MIN(ra.season_year) AS first_season,
       MAX(ra.season_year) AS last_season,
       COUNT(*)            AS rows_sharing_a_place,
       COUNT(*) - COUNT(DISTINCT re.race_id || '-' || re.finish_position) AS repeated_places
FROM   result re
JOIN   race ra ON ra.race_id = re.race_id
WHERE  re.finish_position IS NOT NULL
AND    (re.race_id, re.finish_position) IN (SELECT race_id, finish_position
                                           FROM   result
                                           WHERE  finish_position IS NOT NULL
                                           GROUP  BY race_id, finish_position
                                           HAVING COUNT(*) > 1);
PROMPT     From 1962 on no two classified drivers share a place (expect 0):
SELECT COUNT(*) AS shared_places_since_1962
FROM  (SELECT re.race_id, re.finish_position
       FROM   result re JOIN race ra ON ra.race_id = re.race_id
       WHERE  re.finish_position IS NOT NULL AND ra.season_year >= 1962
       GROUP  BY re.race_id, re.finish_position
       HAVING COUNT(*) > 1);
