-- Student: Shimwa Ray Vladan
-- Student ID: 20251SEN157
-- Group: B (Tuesday)
-- Project: F1 Race Results and Pit-Stop Strategy Tracker

-- Start SQL*Plus from the project root. Run once on the Phase V schema.
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK
SHOW CON_NAME
@plsql/triggers/01_phase6_tables.sql
@plsql/triggers/02_phase6_policy.sql
@plsql/triggers/03_phase6_triggers.sql
COLUMN object_name FORMAT A32
COLUMN object_type FORMAT A16
SELECT object_name, object_type, status FROM user_objects
WHERE object_name = 'F1_WRITE_POLICY' OR object_name LIKE 'TRG_F1_GUARD_%'
ORDER BY object_name, object_type;
DECLARE
    l_valid NUMBER;
BEGIN
    SELECT COUNT(*) INTO l_valid FROM user_objects
    WHERE (object_name = 'F1_WRITE_POLICY' OR object_name LIKE 'TRG_F1_GUARD_%')
      AND status = 'VALID';
    IF l_valid <> 10 THEN
        RAISE_APPLICATION_ERROR(-20109, 'Expected 10 valid Phase VI code objects.');
    END IF;
END;
/
WHENEVER SQLERROR CONTINUE NONE
