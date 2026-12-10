-- ============================================================================
-- INSY 8311 - Database Development with PL/SQL | Capstone Phase IV
-- Student    : Shimwa Ray Vladan
-- Student ID : 20251SEN157
-- Group      : Tuesday (tue)
-- Project    : F1 Race Results and Pit-Stop Strategy Tracker
-- PDB        : tue_20251sen157_ray_f1pit_db   (run as ray_admin)
-- Script     : database/ddl/03_indexes.sql
-- Purpose    : Task 5 - index every foreign key column and the columns used
--              most in WHERE / JOIN / ORDER BY, in the index tablespace
--              F1PIT_IDX: one composite and one function-based index
--              included. Shows the execution plan of one query BEFORE and
--              AFTER the index.
-- Run after  : 07_load_tables.sql (the plan needs real data and statistics)
-- ============================================================================

SET ECHO OFF
SET FEEDBACK ON
SET LINESIZE 200
SET PAGESIZE 200
CLEAR SCREEN
SHOW CON_NAME

-- Clean start if run again
BEGIN
  FOR i IN (SELECT index_name FROM user_indexes WHERE index_name LIKE 'IDX\_%' ESCAPE '\') LOOP
    EXECUTE IMMEDIATE 'DROP INDEX ' || i.index_name;
  END LOOP;
END;
/

-- Fresh optimizer statistics for all tables
EXEC DBMS_STATS.GATHER_SCHEMA_STATS(ownname => USER, cascade => TRUE);

-- ===========================================================================
-- Execution plan BEFORE: the classification of one race, in finishing order.
-- This is the most common question of the tracker ("who finished where?").
-- Expected: TABLE ACCESS FULL on RESULT (all 26,759 rows read) + SORT.
-- ===========================================================================
PROMPT === Plan BEFORE the composite index
EXPLAIN PLAN SET STATEMENT_ID = 'before' FOR
SELECT position_order, driver_id, constructor_id, points
FROM   result
WHERE  race_id = 1100
ORDER  BY position_order;

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY(NULL, 'before', 'BASIC +COST +ROWS'));

-- ===========================================================================
-- Indexes (idx_<table>_<column>), all in F1PIT_IDX
-- ===========================================================================

-- Foreign key RACE.circuit_id -> CIRCUIT (races held at one circuit; protects
-- deletes on CIRCUIT from a full scan and lock of RACE)
CREATE INDEX idx_race_circuit_id ON race (circuit_id) TABLESPACE f1pit_idx;

-- Composite. Foreign key RESULT.race_id (leading column, so it also covers
-- the ON DELETE CASCADE from RACE) plus position_order, so a race's
-- classification is read already sorted.
CREATE INDEX idx_result_race_position ON result (race_id, position_order) TABLESPACE f1pit_idx;

-- Foreign key RESULT.driver_id -> DRIVER (career of one driver)
CREATE INDEX idx_result_driver_id ON result (driver_id) TABLESPACE f1pit_idx;

-- Foreign key RESULT.constructor_id -> CONSTRUCTOR (results of one team)
CREATE INDEX idx_result_constructor_id ON result (constructor_id) TABLESPACE f1pit_idx;

-- Foreign key RESULT.status_id -> RESULT_STATUS. Needed for ON DELETE SET
-- NULL, otherwise deleting a status scans and locks the whole RESULT table.
CREATE INDEX idx_result_status_id ON result (status_id) TABLESPACE f1pit_idx;

-- Foreign key PIT_STOP.driver_id -> DRIVER (pit stops of one driver).
-- PIT_STOP.race_id is the leading column of pk_pit_stop, so it is covered.
CREATE INDEX idx_pit_stop_driver_id ON pit_stop (driver_id) TABLESPACE f1pit_idx;

-- Function-based: team search that ignores upper/lower case,
-- e.g. WHERE UPPER(name) = 'RED BULL'
CREATE INDEX idx_constructor_upper_name ON constructor (UPPER(name)) TABLESPACE f1pit_idx;

-- History of one result in the audit log
CREATE INDEX idx_audit_log_result_id ON audit_log (result_id) TABLESPACE f1pit_idx;

EXEC DBMS_STATS.GATHER_SCHEMA_STATS(ownname => USER, cascade => TRUE);

-- ===========================================================================
-- Execution plan AFTER: same query.
-- Expected: INDEX RANGE SCAN on IDX_RESULT_RACE_POSITION, no full scan and
-- no SORT step, with a much lower cost.
-- ===========================================================================
PROMPT === Plan AFTER the composite index
EXPLAIN PLAN SET STATEMENT_ID = 'after' FOR
SELECT position_order, driver_id, constructor_id, points
FROM   result
WHERE  race_id = 1100
ORDER  BY position_order;

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY(NULL, 'after', 'BASIC +COST +ROWS'));

PAUSE  Screenshot the two plans now (Win+PrtScn), then press Enter ...
CLEAR SCREEN

-- ===========================================================================
-- All indexes, their type, columns and tablespace
-- ===========================================================================
COLUMN index_name      FORMAT A28
COLUMN table_name      FORMAT A14
COLUMN columns         FORMAT A34
COLUMN index_type      FORMAT A22
COLUMN tablespace_name FORMAT A10
SELECT i.index_name, i.table_name, i.index_type, i.uniqueness, i.tablespace_name,
       LISTAGG(c.column_name, ', ') WITHIN GROUP (ORDER BY c.column_position) AS columns
FROM   user_indexes i
JOIN   user_ind_columns c ON c.index_name = i.index_name
WHERE  i.table_name NOT LIKE 'STG%'
GROUP  BY i.index_name, i.table_name, i.index_type, i.uniqueness, i.tablespace_name
ORDER  BY i.table_name, i.index_name;

PROMPT === Expression of the function-based index (shown as SYS_NC... above)
COLUMN column_expression FORMAT A30
SELECT index_name, column_expression FROM user_ind_expressions;
