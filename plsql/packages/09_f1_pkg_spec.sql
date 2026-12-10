-- Student: Shimwa Ray Vladan
-- Student ID: 20251SEN157
-- Group: B (Tuesday)
-- Project: F1 Race Results and Pit-Stop Strategy Tracker

CREATE OR REPLACE PACKAGE f1_pkg AS
FUNCTION is_valid_pit_stop (
    p_race_id IN race.race_id%TYPE,
    p_driver_id IN driver.driver_id%TYPE,
    p_lap_no IN pit_stop.lap_no%TYPE,
    p_duration_ms IN pit_stop.duration_ms%TYPE
) RETURN NUMBER;

FUNCTION driver_season_points (
    p_driver_id IN driver.driver_id%TYPE,
    p_season IN race.season_year%TYPE
) RETURN NUMBER;

FUNCTION avg_pit_duration (
    p_constructor_id IN constructor.constructor_id%TYPE,
    p_season IN race.season_year%TYPE
) RETURN NUMBER;

FUNCTION get_result_status (
    p_result_id IN result.result_id%TYPE
) RETURN result_status.status%TYPE;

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
);

PROCEDURE record_pit_stop (
    p_race_id IN race.race_id%TYPE,
    p_driver_id IN driver.driver_id%TYPE,
    p_stop_no IN pit_stop.stop_no%TYPE,
    p_lap_no IN pit_stop.lap_no%TYPE,
    p_duration_ms IN pit_stop.duration_ms%TYPE
);

PROCEDURE correct_result_points (
    p_result_id IN result.result_id%TYPE,
    p_points IN result.points%TYPE
);

PROCEDURE print_race_standings (
    p_race_id IN race.race_id%TYPE,
    p_rows IN OUT NUMBER
);
END f1_pkg;
/
SHOW ERRORS PACKAGE f1_pkg
