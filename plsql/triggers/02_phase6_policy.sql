-- Student: Shimwa Ray Vladan
-- Student ID: 20251SEN157
-- Group: B (Tuesday)
-- Project: F1 Race Results and Pit-Stop Strategy Tracker

CREATE OR REPLACE PACKAGE f1_write_policy AUTHID DEFINER AS
    FUNCTION blocked_reason(p_date IN DATE) RETURN VARCHAR2;
    PROCEDURE set_owner_test_date(p_date IN DATE);
    PROCEDURE check_attempt(p_table IN VARCHAR2, p_operation IN VARCHAR2,
                            p_attempt_id OUT NUMBER);
    PROCEDURE record_row_count(p_attempt_id IN NUMBER, p_rows IN NUMBER);
END f1_write_policy;
/
SHOW ERRORS PACKAGE f1_write_policy

CREATE OR REPLACE PACKAGE BODY f1_write_policy AS
    g_test_date DATE;

    FUNCTION blocked_reason(p_date IN DATE) RETURN VARCHAR2 IS
        l_date DATE := TRUNC(p_date);
        l_count NUMBER;
    BEGIN
        IF l_date IS NULL THEN
            RAISE_APPLICATION_ERROR(-20100, 'Policy date is required.');
        END IF;
        SELECT COUNT(*) INTO l_count FROM holidays WHERE holiday_date = l_date;
        IF l_count > 0 THEN
            RETURN 'Public holiday';
        ELSIF l_date - TRUNC(l_date, 'IW') < 5 THEN
            RETURN 'Weekday (Monday through Friday)';
        END IF;
        RETURN NULL;
    END blocked_reason;

    PROCEDURE set_owner_test_date(p_date IN DATE) IS
    BEGIN
        IF SYS_CONTEXT('USERENV', 'SESSION_USER') <> SYS_CONTEXT('USERENV', 'CURRENT_USER') THEN
            RAISE_APPLICATION_ERROR(-20102, 'Only the schema owner can set the test date.');
        END IF;
        g_test_date := TRUNC(p_date);
    END set_owner_test_date;

    PROCEDURE save_attempt(p_table IN VARCHAR2, p_operation IN VARCHAR2,
                           p_decision IN VARCHAR2, p_reason IN VARCHAR2,
                           p_attempt_id OUT NUMBER) IS
        PRAGMA AUTONOMOUS_TRANSACTION;
    BEGIN
        INSERT INTO dml_access_audit (db_username, table_name, operation, decision, reason)
        VALUES (SYS_CONTEXT('USERENV', 'SESSION_USER'), p_table, p_operation, p_decision, p_reason)
        RETURNING attempt_id INTO p_attempt_id;
        COMMIT;
    EXCEPTION WHEN OTHERS THEN
        ROLLBACK;
        RAISE;
    END save_attempt;

    PROCEDURE check_attempt(p_table IN VARCHAR2, p_operation IN VARCHAR2,
                            p_attempt_id OUT NUMBER) IS
        l_reason dml_access_audit.reason%TYPE;
        l_date DATE := TRUNC(CAST(SYSTIMESTAMP AT TIME ZONE 'Africa/Kigali' AS TIMESTAMP));
    BEGIN
        IF g_test_date IS NOT NULL THEN
            l_reason := blocked_reason(g_test_date);
        ELSIF SYS_CONTEXT('USERENV', 'SESSION_USER') <> SYS_CONTEXT('USERENV', 'CURRENT_USER') THEN
            l_reason := blocked_reason(l_date);
        END IF;

        IF l_reason IS NOT NULL THEN
            save_attempt(p_table, p_operation, 'DENIED', l_reason, p_attempt_id);
            RAISE_APPLICATION_ERROR(-20101, p_operation || ' on ' || p_table || ' denied: ' || l_reason || '.');
        END IF;

        save_attempt(p_table, p_operation, 'ALLOWED', 'Passed the calendar policy', p_attempt_id);
    END check_attempt;

    PROCEDURE record_row_count(p_attempt_id IN NUMBER, p_rows IN NUMBER) IS
        PRAGMA AUTONOMOUS_TRANSACTION;
    BEGIN
        UPDATE dml_access_audit SET rows_processed = p_rows WHERE attempt_id = p_attempt_id;
        COMMIT;
    EXCEPTION WHEN OTHERS THEN
        ROLLBACK;
        RAISE;
    END record_row_count;
END f1_write_policy;
/
SHOW ERRORS PACKAGE BODY f1_write_policy
