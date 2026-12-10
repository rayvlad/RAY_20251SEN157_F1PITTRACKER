-- Student: Shimwa Ray Vladan
-- Student ID: 20251SEN157
-- Group: B (Tuesday)
-- Project: F1 Race Results and Pit-Stop Strategy Tracker

CREATE OR REPLACE TRIGGER trg_f1_guard_result
FOR INSERT OR UPDATE OR DELETE ON result
COMPOUND TRIGGER
    g_attempt_id NUMBER;
    g_rows NUMBER := 0;

    BEFORE STATEMENT IS
    BEGIN
        IF INSERTING THEN
            f1_write_policy.check_attempt('RESULT', 'INSERT', g_attempt_id);
        ELSIF UPDATING THEN
            f1_write_policy.check_attempt('RESULT', 'UPDATE', g_attempt_id);
        ELSE
            f1_write_policy.check_attempt('RESULT', 'DELETE', g_attempt_id);
        END IF;
    END BEFORE STATEMENT;

    AFTER EACH ROW IS
    BEGIN
        g_rows := g_rows + 1;
    END AFTER EACH ROW;

    AFTER STATEMENT IS
    BEGIN
        f1_write_policy.record_row_count(g_attempt_id, g_rows);
    END AFTER STATEMENT;
END trg_f1_guard_result;
/
SHOW ERRORS TRIGGER trg_f1_guard_result

CREATE OR REPLACE TRIGGER trg_f1_guard_circuit
BEFORE INSERT OR UPDATE OR DELETE ON CIRCUIT
DECLARE
    l_attempt_id NUMBER;
BEGIN
        IF INSERTING THEN
            f1_write_policy.check_attempt('CIRCUIT', 'INSERT', l_attempt_id);
        ELSIF UPDATING THEN
            f1_write_policy.check_attempt('CIRCUIT', 'UPDATE', l_attempt_id);
        ELSE
            f1_write_policy.check_attempt('CIRCUIT', 'DELETE', l_attempt_id);
        END IF;
END;
/
SHOW ERRORS TRIGGER trg_f1_guard_circuit

CREATE OR REPLACE TRIGGER trg_f1_guard_constructor
BEFORE INSERT OR UPDATE OR DELETE ON CONSTRUCTOR
DECLARE
    l_attempt_id NUMBER;
BEGIN
        IF INSERTING THEN
            f1_write_policy.check_attempt('CONSTRUCTOR', 'INSERT', l_attempt_id);
        ELSIF UPDATING THEN
            f1_write_policy.check_attempt('CONSTRUCTOR', 'UPDATE', l_attempt_id);
        ELSE
            f1_write_policy.check_attempt('CONSTRUCTOR', 'DELETE', l_attempt_id);
        END IF;
END;
/
SHOW ERRORS TRIGGER trg_f1_guard_constructor

CREATE OR REPLACE TRIGGER trg_f1_guard_driver
BEFORE INSERT OR UPDATE OR DELETE ON DRIVER
DECLARE
    l_attempt_id NUMBER;
BEGIN
        IF INSERTING THEN
            f1_write_policy.check_attempt('DRIVER', 'INSERT', l_attempt_id);
        ELSIF UPDATING THEN
            f1_write_policy.check_attempt('DRIVER', 'UPDATE', l_attempt_id);
        ELSE
            f1_write_policy.check_attempt('DRIVER', 'DELETE', l_attempt_id);
        END IF;
END;
/
SHOW ERRORS TRIGGER trg_f1_guard_driver

CREATE OR REPLACE TRIGGER trg_f1_guard_result_status
BEFORE INSERT OR UPDATE OR DELETE ON RESULT_STATUS
DECLARE
    l_attempt_id NUMBER;
BEGIN
        IF INSERTING THEN
            f1_write_policy.check_attempt('RESULT_STATUS', 'INSERT', l_attempt_id);
        ELSIF UPDATING THEN
            f1_write_policy.check_attempt('RESULT_STATUS', 'UPDATE', l_attempt_id);
        ELSE
            f1_write_policy.check_attempt('RESULT_STATUS', 'DELETE', l_attempt_id);
        END IF;
END;
/
SHOW ERRORS TRIGGER trg_f1_guard_result_status

CREATE OR REPLACE TRIGGER trg_f1_guard_race
BEFORE INSERT OR UPDATE OR DELETE ON RACE
DECLARE
    l_attempt_id NUMBER;
BEGIN
        IF INSERTING THEN
            f1_write_policy.check_attempt('RACE', 'INSERT', l_attempt_id);
        ELSIF UPDATING THEN
            f1_write_policy.check_attempt('RACE', 'UPDATE', l_attempt_id);
        ELSE
            f1_write_policy.check_attempt('RACE', 'DELETE', l_attempt_id);
        END IF;
END;
/
SHOW ERRORS TRIGGER trg_f1_guard_race

CREATE OR REPLACE TRIGGER trg_f1_guard_pit_stop
BEFORE INSERT OR UPDATE OR DELETE ON PIT_STOP
DECLARE
    l_attempt_id NUMBER;
BEGIN
        IF INSERTING THEN
            f1_write_policy.check_attempt('PIT_STOP', 'INSERT', l_attempt_id);
        ELSIF UPDATING THEN
            f1_write_policy.check_attempt('PIT_STOP', 'UPDATE', l_attempt_id);
        ELSE
            f1_write_policy.check_attempt('PIT_STOP', 'DELETE', l_attempt_id);
        END IF;
END;
/
SHOW ERRORS TRIGGER trg_f1_guard_pit_stop

CREATE OR REPLACE TRIGGER trg_f1_guard_audit_log
BEFORE INSERT OR UPDATE OR DELETE ON AUDIT_LOG
DECLARE
    l_attempt_id NUMBER;
BEGIN
        IF INSERTING THEN
            f1_write_policy.check_attempt('AUDIT_LOG', 'INSERT', l_attempt_id);
        ELSIF UPDATING THEN
            f1_write_policy.check_attempt('AUDIT_LOG', 'UPDATE', l_attempt_id);
        ELSE
            f1_write_policy.check_attempt('AUDIT_LOG', 'DELETE', l_attempt_id);
        END IF;
END;
/
SHOW ERRORS TRIGGER trg_f1_guard_audit_log
