-- Student: Shimwa Ray Vladan
-- Student ID: 20251SEN157
-- Group: B (Tuesday)
-- Project: F1 Race Results and Pit-Stop Strategy Tracker

SET LINESIZE 180
SET PAGESIZE 100
COLUMN db_username FORMAT A18
COLUMN table_name FORMAT A15
COLUMN reason FORMAT A36
SHOW CON_NAME
SELECT attempt_id, TO_CHAR(attempted_at, 'YYYY-MM-DD HH24:MI:SS TZH:TZM') AS attempted_at,
       db_username, table_name, operation, decision, reason, rows_processed
FROM dml_access_audit
ORDER BY attempt_id DESC
FETCH FIRST 20 ROWS ONLY;

-- Next calendar month, including the December to January rollover.
SELECT holiday_date, holiday_name
FROM holidays
WHERE holiday_date >= ADD_MONTHS(TRUNC(SYSDATE, 'MM'), 1)
  AND holiday_date < ADD_MONTHS(TRUNC(SYSDATE, 'MM'), 2)
ORDER BY holiday_date;
