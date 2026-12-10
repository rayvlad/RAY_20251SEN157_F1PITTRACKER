-- Student: Shimwa Ray Vladan
-- Student ID: 20251SEN157
-- Group: B (Tuesday)
-- Project: F1 Race Results and Pit-Stop Strategy Tracker

CREATE OR REPLACE PROCEDURE correct_result_points (
    p_result_id IN result.result_id%TYPE,
    p_points IN result.points%TYPE
) IS
    l_old_points result.points%TYPE;
    l_saved_points result.points%TYPE;
BEGIN
    SAVEPOINT f1_points_correction;
    IF p_points IS NULL OR p_points < 0 THEN
        RAISE_APPLICATION_ERROR(-20010, 'Points must be zero or greater.');
    END IF;
    SELECT points INTO l_old_points FROM result
    WHERE result_id = p_result_id FOR UPDATE;

    UPDATE result SET points = p_points WHERE result_id = p_result_id
    RETURNING points INTO l_saved_points;
    INSERT INTO audit_log (result_id, action, column_name, old_value, new_value)
    VALUES (p_result_id, 'UPDATE', 'POINTS', TO_CHAR(l_old_points), TO_CHAR(l_saved_points));
EXCEPTION
    WHEN NO_DATA_FOUND THEN
        ROLLBACK TO f1_points_correction;
        RAISE_APPLICATION_ERROR(-20003, 'Unknown result ID.');
    WHEN OTHERS THEN
        ROLLBACK TO f1_points_correction;
        IF SQLCODE = -20010 THEN
            RAISE;
        END IF;
        RAISE_APPLICATION_ERROR(-20011, 'Points correction failed and was rolled back.', TRUE);
END correct_result_points;
/
SHOW ERRORS PROCEDURE correct_result_points
