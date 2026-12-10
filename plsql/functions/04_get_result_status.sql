-- Student: Shimwa Ray Vladan
-- Student ID: 20251SEN157
-- Group: B (Tuesday)
-- Project: F1 Race Results and Pit-Stop Strategy Tracker

CREATE OR REPLACE FUNCTION get_result_status (
    p_result_id IN result.result_id%TYPE
) RETURN result_status.status%TYPE IS
    l_status result_status.status%TYPE;
BEGIN
    SELECT s.status INTO l_status
    FROM result x LEFT JOIN result_status s ON s.status_id = x.status_id
    WHERE x.result_id = p_result_id;
    RETURN l_status;
EXCEPTION
    WHEN NO_DATA_FOUND THEN
        RAISE_APPLICATION_ERROR(-20003, 'Unknown result ID.');
END get_result_status;
/
SHOW ERRORS FUNCTION get_result_status
