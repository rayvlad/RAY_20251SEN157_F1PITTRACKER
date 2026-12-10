-- Student: Shimwa Ray Vladan
-- Student ID: 20251SEN157
-- Group: B (Tuesday)
-- Project: F1 Race Results and Pit-Stop Strategy Tracker

CREATE OR REPLACE FUNCTION avg_pit_duration (
    p_constructor_id IN constructor.constructor_id%TYPE,
    p_season IN race.season_year%TYPE
) RETURN NUMBER IS
    l_exists NUMBER;
    l_value NUMBER;
    c_ms_per_second CONSTANT PLS_INTEGER := 1000;
BEGIN
    SELECT 1 INTO l_exists FROM constructor WHERE constructor_id = p_constructor_id;
    SELECT 1 INTO l_exists FROM dual
    WHERE EXISTS (SELECT 1 FROM race WHERE season_year = p_season);
    SELECT AVG(p.duration_ms) / c_ms_per_second INTO l_value
    FROM pit_stop p JOIN race r ON r.race_id = p.race_id
    WHERE r.season_year = p_season
      AND EXISTS (
          SELECT 1 FROM result x
          WHERE x.race_id = p.race_id AND x.driver_id = p.driver_id
            AND x.constructor_id = p_constructor_id
      );
    RETURN l_value;
EXCEPTION
    WHEN NO_DATA_FOUND THEN
        RAISE_APPLICATION_ERROR(-20002, 'Unknown constructor or season.');
END avg_pit_duration;
/
SHOW ERRORS FUNCTION avg_pit_duration
