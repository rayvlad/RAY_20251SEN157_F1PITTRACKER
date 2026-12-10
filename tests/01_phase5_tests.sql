-- Student: Shimwa Ray Vladan
-- Student ID: 20251SEN157
-- Group: B (Tuesday)
-- Project: F1 Race Results and Pit-Stop Strategy Tracker

WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK
SET SERVEROUTPUT ON SIZE UNLIMITED
SET AUTOCOMMIT OFF
SHOW CON_NAME
SPOOL tests/phase5_test_results.log

DECLARE
    l_race race.race_id%TYPE;
    l_driver driver.driver_id%TYPE;
    l_team constructor.constructor_id%TYPE;
    l_circuit circuit.circuit_id%TYPE;
    l_status result_status.status_id%TYPE;
    l_status_text result_status.status%TYPE;
    l_result result.result_id%TYPE;
    l_second result.result_id%TYPE;
    l_rows NUMBER := 5;
    l_count NUMBER;
    l_points result.points%TYPE;
    c_season CONSTANT PLS_INTEGER := 2099;

    PROCEDURE check_number(p_label IN VARCHAR2, p_expected IN NUMBER, p_actual IN NUMBER) IS
    BEGIN
        DBMS_OUTPUT.PUT_LINE(p_label || ' | expected=' || NVL(TO_CHAR(p_expected), 'NULL') ||
            ' | actual=' || NVL(TO_CHAR(p_actual), 'NULL'));
        IF (p_expected IS NULL AND p_actual IS NOT NULL)
           OR (p_expected IS NOT NULL AND (p_actual IS NULL OR p_expected != p_actual)) THEN
            RAISE_APPLICATION_ERROR(-20091, 'FAILED: ' || p_label);
        END IF;
    END;
BEGIN
    SAVEPOINT f1_test_fixture;
    SELECT MIN(circuit_id) INTO l_circuit FROM circuit;
    SELECT MIN(driver_id) INTO l_driver FROM driver;
    SELECT MIN(constructor_id) INTO l_team FROM constructor;
    SELECT MIN(status_id) INTO l_status FROM result_status;
    SELECT status INTO l_status_text FROM result_status WHERE status_id = l_status;
    INSERT INTO race (season_year, round_no, circuit_id, name, race_date)
    VALUES (c_season, 1, l_circuit, 'Phase V test race', DATE '2099-01-01')
    RETURNING race_id INTO l_race;
    f1_pkg.print_race_standings(l_race, l_rows);
    check_number('standings edge: empty race preserves input count', 5, l_rows);

    f1_pkg.record_result(l_race, l_driver, l_team, l_status, 1, 1, 1, 25, 50, l_result);
    check_number('result normal: generated ID', 1, CASE WHEN l_result IS NOT NULL THEN 1 ELSE 0 END);
    check_number('status normal: existing status', 1,
        CASE WHEN f1_pkg.get_result_status(l_result) = l_status_text THEN 1 ELSE 0 END);
    check_number('points normal', 25, f1_pkg.driver_season_points(l_driver, c_season));
    check_number('average edge: no stops', NULL, f1_pkg.avg_pit_duration(l_team, c_season));
    check_number('valid stop normal', 1, f1_pkg.is_valid_pit_stop(l_race, l_driver, 10, 20000));
    check_number('valid stop edge: final lap', 1, f1_pkg.is_valid_pit_stop(l_race, l_driver, 50, 20000));
    check_number('valid stop invalid: zero duration', 0, f1_pkg.is_valid_pit_stop(l_race, l_driver, 10, 0));
    f1_pkg.record_pit_stop(l_race, l_driver, 1, 10, 20000);
    f1_pkg.record_pit_stop(l_race, l_driver, 2, 50, 22000);
    check_number('pit stop normal and edge: average seconds', 21, f1_pkg.avg_pit_duration(l_team, c_season));

    SELECT MIN(driver_id) INTO l_driver FROM driver WHERE driver_id > l_driver;
    check_number('points edge: no results', 0, f1_pkg.driver_season_points(l_driver, c_season));
    f1_pkg.record_result(l_race, l_driver, l_team, NULL, 0, NULL, 2, 0, 0, l_second);
    check_number('result edge: unclassified with unset status', 1,
        CASE WHEN f1_pkg.get_result_status(l_second) IS NULL THEN 1 ELSE 0 END);
    f1_pkg.print_race_standings(l_race, l_rows);
    check_number('standings normal: accumulated two rows', 7, l_rows);

    f1_pkg.correct_result_points(l_result, 18);
    SELECT points INTO l_points FROM result WHERE result_id = l_result;
    check_number('correction normal: points', 18, l_points);
    f1_pkg.correct_result_points(l_result, 0);
    SELECT points INTO l_points FROM result WHERE result_id = l_result;
    check_number('correction edge: zero points', 0, l_points);
    SELECT COUNT(*) INTO l_count FROM audit_log WHERE result_id = l_result;
    check_number('correction: two audit rows', 2, l_count);

    BEGIN
        f1_pkg.record_result(l_race, l_driver, l_team, NULL, 0, NULL, 2, 0, 0, l_second);
        check_number('duplicate result', -20004, 0);
    EXCEPTION WHEN OTHERS THEN check_number('duplicate result', -20004, SQLCODE);
    END;
    BEGIN
        f1_pkg.record_pit_stop(l_race, l_driver, 1, 51, 22000);
        check_number('invalid stop lap', -20008, 0);
    EXCEPTION WHEN OTHERS THEN check_number('invalid stop lap', -20008, SQLCODE);
    END;
    BEGIN
        f1_pkg.correct_result_points(l_result, -1);
        check_number('negative points', -20010, 0);
    EXCEPTION WHEN OTHERS THEN check_number('negative points', -20010, SQLCODE);
    END;
    BEGIN
        l_rows := -1;
        f1_pkg.print_race_standings(l_race, l_rows);
        check_number('invalid standings count', -20012, 0);
    EXCEPTION WHEN OTHERS THEN check_number('invalid standings count', -20012, SQLCODE);
    END;
    BEGIN
        l_points := f1_pkg.driver_season_points(NULL, c_season);
        check_number('unknown driver', -20002, 0);
    EXCEPTION WHEN OTHERS THEN check_number('unknown driver', -20002, SQLCODE);
    END;
    BEGIN
        l_points := f1_pkg.avg_pit_duration(NULL, c_season);
        check_number('unknown constructor', -20002, 0);
    EXCEPTION WHEN OTHERS THEN check_number('unknown constructor', -20002, SQLCODE);
    END;
    BEGIN
        l_status_text := f1_pkg.get_result_status(NULL);
        check_number('unknown result', -20003, 0);
    EXCEPTION WHEN OTHERS THEN check_number('unknown result', -20003, SQLCODE);
    END;

    ROLLBACK TO f1_test_fixture;
    SELECT COUNT(*) INTO l_count FROM race WHERE race_id = l_race;
    check_number('fixture removed after rollback', 0, l_count);
    DBMS_OUTPUT.PUT_LINE('PASS: Phase V normal, edge and invalid cases.');
EXCEPTION
    WHEN OTHERS THEN
        ROLLBACK TO f1_test_fixture;
        RAISE;
END;
/
-- Caller-owned commit demonstration with a disposable audit row.
VARIABLE f1_committed_audit_id NUMBER
DECLARE
    l_result_id result.result_id%TYPE;
BEGIN
    SELECT MIN(result_id) INTO l_result_id FROM result;
    INSERT INTO audit_log (result_id, action) VALUES (l_result_id, 'INSERT')
    RETURNING audit_id INTO :f1_committed_audit_id;
END;
/
COMMIT;
SELECT audit_id, action FROM audit_log WHERE audit_id = :f1_committed_audit_id;
DELETE FROM audit_log WHERE audit_id = :f1_committed_audit_id;
COMMIT;
SELECT COUNT(*) AS committed_fixture_rows_left
FROM audit_log WHERE audit_id = :f1_committed_audit_id;
SPOOL OFF
WHENEVER SQLERROR CONTINUE NONE
