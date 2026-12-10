-- Student: Shimwa Ray Vladan
-- Student ID: 20251SEN157
-- Group: B (Tuesday)
-- Project: F1 Race Results and Pit-Stop Strategy Tracker

CREATE OR REPLACE PROCEDURE record_result (
    p_race_id IN race.race_id%TYPE,
    p_driver_id IN driver.driver_id%TYPE,
    p_constructor_id IN constructor.constructor_id%TYPE,
    p_status_id IN result.status_id%TYPE,
    p_grid_position IN result.grid_position%TYPE,
    p_finish_position IN result.finish_position%TYPE,
    p_position_order IN result.position_order%TYPE,
    p_points IN result.points%TYPE,
    p_laps IN result.laps%TYPE,
    p_result_id OUT result.result_id%TYPE
) IS
    l_race_id race.race_id%TYPE;
    l_duplicates NUMBER;
    e_missing_parent EXCEPTION;
    PRAGMA EXCEPTION_INIT(e_missing_parent, -2291);
BEGIN
    SELECT race_id INTO l_race_id FROM race WHERE race_id = p_race_id FOR UPDATE;
    SELECT COUNT(*) INTO l_duplicates FROM result
    WHERE race_id = p_race_id
      AND (driver_id = p_driver_id OR finish_position = p_finish_position);

    IF l_duplicates > 0 THEN
        RAISE_APPLICATION_ERROR(-20004, 'Driver or finishing position already recorded for this race.');
    END IF;

    INSERT INTO result (
        race_id, driver_id, constructor_id, status_id, grid_position,
        finish_position, position_order, points, laps
    ) VALUES (
        p_race_id, p_driver_id, p_constructor_id, p_status_id, p_grid_position,
        p_finish_position, p_position_order, p_points, p_laps
    ) RETURNING result_id INTO p_result_id;
EXCEPTION
    WHEN NO_DATA_FOUND THEN
        RAISE_APPLICATION_ERROR(-20005, 'Unknown race ID.');
    WHEN e_missing_parent THEN
        RAISE_APPLICATION_ERROR(-20006, 'Unknown driver, constructor or status.', TRUE);
    WHEN OTHERS THEN
        IF SQLCODE IN (-1400, -1438, -2290) THEN
            RAISE_APPLICATION_ERROR(-20007, 'Missing or invalid classification details.', TRUE);
        END IF;
        RAISE;
END record_result;
/
SHOW ERRORS PROCEDURE record_result
