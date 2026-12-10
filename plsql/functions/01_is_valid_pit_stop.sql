-- Student: Shimwa Ray Vladan
-- Student ID: 20251SEN157
-- Group: B (Tuesday)
-- Project: F1 Race Results and Pit-Stop Strategy Tracker

CREATE OR REPLACE FUNCTION is_valid_pit_stop (
    p_race_id IN race.race_id%TYPE,
    p_driver_id IN driver.driver_id%TYPE,
    p_lap_no IN pit_stop.lap_no%TYPE,
    p_duration_ms IN pit_stop.duration_ms%TYPE
) RETURN NUMBER IS
    l_last_lap result.laps%TYPE;
    l_entries NUMBER;
BEGIN
    IF p_duration_ms IS NULL OR p_duration_ms <= 0
       OR p_duration_ms != TRUNC(p_duration_ms)
       OR p_lap_no IS NULL OR p_lap_no < 1 OR p_lap_no != TRUNC(p_lap_no) THEN
        RETURN 0;
    END IF;
    SELECT MAX(laps), COUNT(CASE WHEN driver_id = p_driver_id THEN 1 END)
    INTO l_last_lap, l_entries
    FROM result
    WHERE race_id = p_race_id;
    IF l_entries > 0 AND p_lap_no <= l_last_lap THEN
        RETURN 1;
    END IF;
    RETURN 0;
EXCEPTION
    WHEN VALUE_ERROR THEN
        RAISE_APPLICATION_ERROR(-20001, 'Invalid pit-stop input value.', TRUE);
END is_valid_pit_stop;
/
SHOW ERRORS FUNCTION is_valid_pit_stop
