-- Student: Shimwa Ray Vladan
-- Student ID: 20251SEN157
-- Group: B (Tuesday)
-- Project: F1 Race Results and Pit-Stop Strategy Tracker

SHOW CON_NAME
ALTER SESSION SET TRACEFILE_IDENTIFIER = 'F1_P6_TX1';
SELECT value AS trace_path FROM v$diag_info WHERE name = 'Default Trace File';
EXEC DBMS_SESSION.SESSION_TRACE_ENABLE(waits => TRUE, binds => FALSE)
SELECT driver_id, position_order, points FROM result WHERE race_id = 841 ORDER BY position_order;
COMMIT;
EXEC DBMS_SESSION.SESSION_TRACE_DISABLE
