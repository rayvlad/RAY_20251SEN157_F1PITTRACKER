-- Student: Shimwa Ray Vladan
-- Student ID: 20251SEN157
-- Group: B (Tuesday)
-- Project: F1 Race Results and Pit-Stop Strategy Tracker

SHOW CON_NAME
ALTER SESSION SET TRACEFILE_IDENTIFIER = 'F1_P6_TX2';
SELECT value AS trace_path FROM v$diag_info WHERE name = 'Default Trace File';
EXEC DBMS_SESSION.SESSION_TRACE_ENABLE(waits => TRUE, binds => FALSE)
SELECT constructor_id, SUM(points) AS total_points
FROM result JOIN race USING (race_id)
WHERE season_year = 2024
GROUP BY constructor_id ORDER BY total_points DESC;
COMMIT;
EXEC DBMS_SESSION.SESSION_TRACE_DISABLE
