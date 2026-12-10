-- Student: Shimwa Ray Vladan
-- Student ID: 20251SEN157
-- Group: B (Tuesday)
-- Project: F1 Race Results and Pit-Stop Strategy Tracker

CREATE OR REPLACE PROCEDURE record_pit_stop (
    p_race_id IN race.race_id%TYPE,
    p_driver_id IN driver.driver_id%TYPE,
    p_stop_no IN pit_stop.stop_no%TYPE,
    p_lap_no IN pit_stop.lap_no%TYPE,
    p_duration_ms IN pit_stop.duration_ms%TYPE
) IS
    e_invalid_stop EXCEPTION;
BEGIN
    IF p_stop_no IS NULL OR p_stop_no < 1 OR p_stop_no != TRUNC(p_stop_no)
       OR is_valid_pit_stop(p_race_id, p_driver_id, p_lap_no, p_duration_ms) = 0 THEN
        RAISE e_invalid_stop;
    END IF;
    INSERT INTO pit_stop (race_id, driver_id, stop_no, lap_no, duration_ms)
    VALUES (p_race_id, p_driver_id, p_stop_no, p_lap_no, p_duration_ms);
EXCEPTION
    WHEN e_invalid_stop THEN
        RAISE_APPLICATION_ERROR(-20008, 'Invalid race participation, stop number, lap or duration.');
    WHEN DUP_VAL_ON_INDEX THEN
        RAISE_APPLICATION_ERROR(-20009, 'That stop number already exists for the driver in this race.');
    WHEN OTHERS THEN
        IF SQLCODE IN (-1438, -2290, -2291) THEN
            RAISE_APPLICATION_ERROR(-20008, 'Pit stop exceeds a column limit or its parent is unavailable.', TRUE);
        END IF;
        RAISE;
END record_pit_stop;
/
SHOW ERRORS PROCEDURE record_pit_stop
