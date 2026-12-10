-- Student: Shimwa Ray Vladan
-- Student ID: 20251SEN157
-- Group: B (Tuesday)
-- Project: F1 Race Results and Pit-Stop Strategy Tracker

WHENEVER SQLERROR EXIT SQL.SQLCODE
SHOW CON_NAME
@@functions/01_is_valid_pit_stop.sql
@@functions/02_driver_season_points.sql
@@functions/03_avg_pit_duration.sql
@@functions/04_get_result_status.sql
@@procedures/05_record_result.sql
@@procedures/06_record_pit_stop.sql
@@procedures/07_correct_result_points.sql
@@procedures/08_print_race_standings.sql
@@packages/09_f1_pkg_spec.sql
@@packages/10_f1_pkg_body.sql
SELECT object_name, object_type, status
FROM user_objects
WHERE object_name IN ('IS_VALID_PIT_STOP', 'DRIVER_SEASON_POINTS',
    'AVG_PIT_DURATION', 'GET_RESULT_STATUS', 'RECORD_RESULT',
    'RECORD_PIT_STOP', 'CORRECT_RESULT_POINTS', 'PRINT_RACE_STANDINGS', 'F1_PKG')
ORDER BY object_name, object_type;

DECLARE
    l_valid NUMBER;
BEGIN
    SELECT COUNT(*) INTO l_valid FROM user_objects
    WHERE object_name IN ('IS_VALID_PIT_STOP', 'DRIVER_SEASON_POINTS',
        'AVG_PIT_DURATION', 'GET_RESULT_STATUS', 'RECORD_RESULT',
        'RECORD_PIT_STOP', 'CORRECT_RESULT_POINTS', 'PRINT_RACE_STANDINGS', 'F1_PKG')
      AND object_type IN ('FUNCTION', 'PROCEDURE', 'PACKAGE', 'PACKAGE BODY')
      AND status = 'VALID';
    IF l_valid != 10 THEN
        RAISE_APPLICATION_ERROR(-20090, 'Expected 10 valid Phase V objects.');
    END IF;
END;
/
WHENEVER SQLERROR CONTINUE NONE
