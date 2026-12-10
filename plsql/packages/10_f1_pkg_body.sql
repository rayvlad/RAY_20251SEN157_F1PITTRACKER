-- Student: Shimwa Ray Vladan
-- Student ID: 20251SEN157
-- Group: B (Tuesday)
-- Project: F1 Race Results and Pit-Stop Strategy Tracker

SET DEFINE ON
SET VERIFY OFF
COLUMN f1_schema NEW_VALUE f1_owner NOPRINT
SELECT USER AS f1_schema FROM dual;

CREATE OR REPLACE PACKAGE BODY f1_pkg AS
PROCEDURE require_race (p_race_id IN race.race_id%TYPE) IS
    l_exists NUMBER;
BEGIN
    SELECT 1 INTO l_exists FROM race WHERE race_id = p_race_id;
EXCEPTION
    WHEN NO_DATA_FOUND THEN
        RAISE_APPLICATION_ERROR(-20005, 'Unknown race ID.');
END require_race;

FUNCTION is_valid_pit_stop (
    p_race_id IN race.race_id%TYPE,
    p_driver_id IN driver.driver_id%TYPE,
    p_lap_no IN pit_stop.lap_no%TYPE,
    p_duration_ms IN pit_stop.duration_ms%TYPE
) RETURN NUMBER IS
BEGIN
    RETURN &&f1_owner..is_valid_pit_stop(p_race_id, p_driver_id, p_lap_no, p_duration_ms);
END is_valid_pit_stop;

FUNCTION driver_season_points (
    p_driver_id IN driver.driver_id%TYPE,
    p_season IN race.season_year%TYPE
) RETURN NUMBER IS
BEGIN
    RETURN &&f1_owner..driver_season_points(p_driver_id, p_season);
END driver_season_points;

FUNCTION avg_pit_duration (
    p_constructor_id IN constructor.constructor_id%TYPE,
    p_season IN race.season_year%TYPE
) RETURN NUMBER IS
BEGIN
    RETURN &&f1_owner..avg_pit_duration(p_constructor_id, p_season);
END avg_pit_duration;

FUNCTION get_result_status (
    p_result_id IN result.result_id%TYPE
) RETURN result_status.status%TYPE IS
BEGIN
    RETURN &&f1_owner..get_result_status(p_result_id);
END get_result_status;

PROCEDURE record_result (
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
BEGIN
    require_race(p_race_id);
    &&f1_owner..record_result(p_race_id, p_driver_id, p_constructor_id, p_status_id, p_grid_position, p_finish_position, p_position_order, p_points, p_laps, p_result_id);
END record_result;

PROCEDURE record_pit_stop (
    p_race_id IN race.race_id%TYPE,
    p_driver_id IN driver.driver_id%TYPE,
    p_stop_no IN pit_stop.stop_no%TYPE,
    p_lap_no IN pit_stop.lap_no%TYPE,
    p_duration_ms IN pit_stop.duration_ms%TYPE
) IS
BEGIN
    require_race(p_race_id);
    &&f1_owner..record_pit_stop(p_race_id, p_driver_id, p_stop_no, p_lap_no, p_duration_ms);
END record_pit_stop;

PROCEDURE correct_result_points (
    p_result_id IN result.result_id%TYPE,
    p_points IN result.points%TYPE
) IS
BEGIN
    &&f1_owner..correct_result_points(p_result_id, p_points);
END correct_result_points;

PROCEDURE print_race_standings (
    p_race_id IN race.race_id%TYPE,
    p_rows IN OUT NUMBER
) IS
BEGIN
    require_race(p_race_id);
    &&f1_owner..print_race_standings(p_race_id, p_rows);
END print_race_standings;
END f1_pkg;
/
SHOW ERRORS PACKAGE BODY f1_pkg
UNDEFINE f1_owner
