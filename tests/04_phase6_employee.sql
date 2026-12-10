-- Student: Shimwa Ray Vladan
-- Student ID: 20251SEN157
-- Group: B (Tuesday)
-- Project: F1 Race Results and Pit-Stop Strategy Tracker

-- Connect as F1_EMPLOYEE from the project root before running this script.
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK
SET SERVEROUTPUT ON
SHOW CON_NAME
SHOW USER
SPOOL tests/phase6_employee_results.log
DECLARE
    l_count NUMBER;
    l_input VARCHAR2(100) := 'No such race'' OR ''x''=''x';
BEGIN
    IF SYS_CONTEXT('USERENV', 'SESSION_USER') <> 'F1_EMPLOYEE' THEN
        RAISE_APPLICATION_ERROR(-20113, 'Run this test as F1_EMPLOYEE.');
    END IF;

    BEGIN
        EXECUTE IMMEDIATE 'UPDATE ray_admin.result SET points = points WHERE 1 = 0';
        RAISE_APPLICATION_ERROR(-20114, 'Employee unexpectedly has direct UPDATE access.');
    EXCEPTION
        WHEN OTHERS THEN
            IF SQLCODE NOT IN (-942, -1031) THEN RAISE; END IF;
            DBMS_OUTPUT.PUT_LINE('PASS: direct table UPDATE blocked. ' || SQLERRM);
    END;

    SELECT COUNT(*) INTO l_count FROM ray_admin.vw_race_results
    WHERE race_name = l_input;
    IF l_count <> 0 THEN
        RAISE_APPLICATION_ERROR(-20115, 'Unexpected match for quote-containing search input.');
    END IF;
    DBMS_OUTPUT.PUT_LINE('PASS: quote-containing input matched ' || l_count || ' rows.');
END;
/
SPOOL OFF
WHENEVER SQLERROR CONTINUE NONE
