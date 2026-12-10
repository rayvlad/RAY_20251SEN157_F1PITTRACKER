-- Student: Shimwa Ray Vladan
-- Student ID: 20251SEN157
-- Group: B (Tuesday)
-- Project: F1 Race Results and Pit-Stop Strategy Tracker

WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK
SET SERVEROUTPUT ON
SET AUTOCOMMIT OFF
SHOW CON_NAME
SPOOL tests/phase6_calendar_results.log
DECLARE
    c_monday CONSTANT DATE := TRUNC(DATE '2098-06-01', 'IW');
    l_constructor_id constructor.constructor_id%TYPE;
    l_result_id result.result_id%TYPE;
    l_before NUMBER;
    l_denied NUMBER;
    l_allowed NUMBER;
    l_compound NUMBER;
    l_insert_weekday BOOLEAN := FALSE;
    l_update_weekday BOOLEAN := FALSE;
    l_delete_weekday BOOLEAN := FALSE;
    l_holiday BOOLEAN := FALSE;
BEGIN
    SAVEPOINT phase6_fixture;
    SELECT NVL(MAX(attempt_id), 0) INTO l_before FROM dml_access_audit;

    f1_write_policy.set_owner_test_date(c_monday + 5);
    INSERT INTO constructor (name, nationality) VALUES ('Phase VI temporary team', 'Rwandan')
    RETURNING constructor_id INTO l_constructor_id;
    DBMS_OUTPUT.PUT_LINE('PASS: weekend INSERT allowed.');

    SELECT MIN(result_id) INTO l_result_id FROM result;
    UPDATE result SET points = points WHERE result_id = l_result_id;
    DBMS_OUTPUT.PUT_LINE('PASS: compound trigger processed the weekend UPDATE.');

    f1_write_policy.set_owner_test_date(c_monday);
    BEGIN
        INSERT INTO constructor (name, nationality) VALUES ('Phase VI weekday fixture', 'Rwandan');
    EXCEPTION WHEN OTHERS THEN
        IF SQLCODE <> -20101 THEN RAISE; END IF;
        l_insert_weekday := TRUE;
        DBMS_OUTPUT.PUT_LINE(SQLERRM);
    END;
    BEGIN
        UPDATE constructor SET nationality = 'Changed' WHERE constructor_id = l_constructor_id;
    EXCEPTION WHEN OTHERS THEN
        IF SQLCODE <> -20101 THEN RAISE; END IF;
        l_update_weekday := TRUE;
        DBMS_OUTPUT.PUT_LINE(SQLERRM);
    END;
    BEGIN
        DELETE FROM constructor WHERE constructor_id = l_constructor_id;
    EXCEPTION WHEN OTHERS THEN
        IF SQLCODE <> -20101 THEN RAISE; END IF;
        l_delete_weekday := TRUE;
        DBMS_OUTPUT.PUT_LINE(SQLERRM);
    END;

    INSERT INTO holidays (holiday_date, holiday_name)
    VALUES (c_monday + 6, 'Simulated weekend holiday');
    f1_write_policy.set_owner_test_date(c_monday + 6);
    BEGIN
        INSERT INTO constructor (name, nationality) VALUES ('Phase VI holiday fixture', 'Rwandan');
    EXCEPTION WHEN OTHERS THEN
        IF SQLCODE <> -20101 OR INSTR(SQLERRM, 'Public holiday') = 0 THEN RAISE; END IF;
        l_holiday := TRUE;
        DBMS_OUTPUT.PUT_LINE(SQLERRM);
    END;
    IF NOT (l_insert_weekday AND l_update_weekday AND l_delete_weekday AND l_holiday) THEN
        RAISE_APPLICATION_ERROR(-20110, 'A test write unexpectedly passed.');
    END IF;

    ROLLBACK TO phase6_fixture;
    f1_write_policy.set_owner_test_date(NULL);
    SELECT COUNT(CASE WHEN decision = 'DENIED' THEN 1 END),
           COUNT(CASE WHEN decision = 'ALLOWED' THEN 1 END),
           COUNT(CASE WHEN table_name = 'RESULT' AND rows_processed = 1 THEN 1 END)
    INTO l_denied, l_allowed, l_compound
    FROM dml_access_audit WHERE attempt_id > l_before
      AND db_username = SYS_CONTEXT('USERENV', 'SESSION_USER');
    DBMS_OUTPUT.PUT_LINE('Audit survived rollback: denied=' || l_denied ||
                         ', allowed=' || l_allowed || ', compound statement=' || l_compound);
    IF l_denied <> 4 OR l_allowed <> 2 OR l_compound <> 1 THEN
        RAISE_APPLICATION_ERROR(-20111, 'Unexpected audit counts.');
    END IF;
    DBMS_OUTPUT.PUT_LINE('PASS: calendar tests and persistent audit.');
EXCEPTION WHEN OTHERS THEN
    ROLLBACK TO phase6_fixture;
    f1_write_policy.set_owner_test_date(NULL);
    RAISE;
END;
/
SPOOL OFF
WHENEVER SQLERROR CONTINUE NONE
