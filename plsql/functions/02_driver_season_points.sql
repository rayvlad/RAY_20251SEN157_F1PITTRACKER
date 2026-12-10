-- Student: Shimwa Ray Vladan
-- Student ID: 20251SEN157
-- Group: B (Tuesday)
-- Project: F1 Race Results and Pit-Stop Strategy Tracker

CREATE OR REPLACE FUNCTION driver_season_points (
    p_driver_id IN driver.driver_id%TYPE,
    p_season IN race.season_year%TYPE
) RETURN NUMBER IS
    l_exists NUMBER;
    l_value NUMBER;

BEGIN
    SELECT 1 INTO l_exists FROM driver WHERE driver_id = p_driver_id;
    SELECT 1 INTO l_exists FROM dual
    WHERE EXISTS (SELECT 1 FROM race WHERE season_year = p_season);
    SELECT NVL(SUM(x.points), 0) INTO l_value
    FROM result x JOIN race r ON r.race_id = x.race_id
    WHERE x.driver_id = p_driver_id AND r.season_year = p_season;
    RETURN l_value;
EXCEPTION
    WHEN NO_DATA_FOUND THEN
        RAISE_APPLICATION_ERROR(-20002, 'Unknown driver or season.');
END driver_season_points;
/
SHOW ERRORS FUNCTION driver_season_points
