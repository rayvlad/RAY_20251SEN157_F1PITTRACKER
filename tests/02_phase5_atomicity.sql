-- Student: Shimwa Ray Vladan
-- Student ID: 20251SEN157
-- Group: B (Tuesday)
-- Project: F1 Race Results and Pit-Stop Strategy Tracker

-- Use a fresh session. The test trigger is scoped to this session via its marker.
-- DDL commits the current transaction, so create/drop outside the test DML.
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK
SET SERVEROUTPUT ON
SET AUTOCOMMIT OFF
SHOW CON_NAME
SPOOL tests/phase5_atomicity_results.log

DECLARE
    l_id result.result_id%TYPE;
    l_before result.points%TYPE;
    l_after result.points%TYPE;
    l_audit_before NUMBER;
    l_audit_after NUMBER;
    l_trigger_created BOOLEAN := FALSE;
    l_previous_identifier VARCHAR2(64) := SYS_CONTEXT('USERENV', 'CLIENT_IDENTIFIER');
BEGIN
    EXECUTE IMMEDIATE q'[
        CREATE TRIGGER f1_test_reject_points_audit
        BEFORE INSERT ON audit_log
        FOR EACH ROW
        BEGIN
            IF SYS_CONTEXT('USERENV', 'CLIENT_IDENTIFIER') = 'F1_PHASE5_FORCE_AUDIT_FAILURE'
               AND :NEW.action = 'UPDATE' AND :NEW.column_name = 'POINTS' THEN
                RAISE_APPLICATION_ERROR(-20089, 'Intentional audit insert failure.');
            END IF;
        END;
    ]';
    l_trigger_created := TRUE;
    DBMS_SESSION.SET_IDENTIFIER('F1_PHASE5_FORCE_AUDIT_FAILURE');

    SELECT MIN(result_id) INTO l_id FROM result;
    SELECT points INTO l_before FROM result WHERE result_id = l_id;
    SELECT COUNT(*) INTO l_audit_before FROM audit_log WHERE result_id = l_id;
    BEGIN
        f1_pkg.correct_result_points(l_id, CASE WHEN l_before = 0 THEN 1 ELSE 0 END);
        RAISE_APPLICATION_ERROR(-20091, 'Expected the audit insert to fail.');
    EXCEPTION
        WHEN OTHERS THEN
            IF SQLCODE != -20011 OR INSTR(DBMS_UTILITY.FORMAT_ERROR_STACK, 'ORA-20089') = 0 THEN
                RAISE;
            END IF;
            DBMS_OUTPUT.PUT_LINE('Expected ORA-20011 and ORA-20089 received.');
    END;
    SELECT points INTO l_after FROM result WHERE result_id = l_id;
    SELECT COUNT(*) INTO l_audit_after FROM audit_log WHERE result_id = l_id;
    DBMS_OUTPUT.PUT_LINE('Points before/after: ' || l_before || ' / ' || l_after);
    DBMS_OUTPUT.PUT_LINE('Audit rows before/after: ' || l_audit_before || ' / ' || l_audit_after);
    IF l_before != l_after OR l_audit_before != l_audit_after THEN
        RAISE_APPLICATION_ERROR(-20091, 'Partial change survived the failed correction.');
    END IF;

    ROLLBACK;
    EXECUTE IMMEDIATE 'DROP TRIGGER f1_test_reject_points_audit';
    l_trigger_created := FALSE;
    DBMS_SESSION.SET_IDENTIFIER(l_previous_identifier);
    DBMS_OUTPUT.PUT_LINE('PASS: the failed audit write rolled back the points change.');
EXCEPTION
    WHEN OTHERS THEN
        ROLLBACK;
        DBMS_SESSION.SET_IDENTIFIER(l_previous_identifier);
        IF l_trigger_created THEN
            EXECUTE IMMEDIATE 'DROP TRIGGER f1_test_reject_points_audit';
        END IF;
        RAISE;
END;
/
SPOOL OFF
WHENEVER SQLERROR CONTINUE NONE
