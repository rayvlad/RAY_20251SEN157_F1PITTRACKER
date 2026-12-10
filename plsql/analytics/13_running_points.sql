-- Student: Shimwa Ray Vladan
-- Student ID: 20251SEN157
-- Group: B (Tuesday)
-- Project: F1 Race Results and Pit-Stop Strategy Tracker

-- How did driver race points accumulate by round in the latest season?
WITH round_points AS (
    SELECT r.season_year, r.round_no, d.driver_code, SUM(x.points) AS points
    FROM result x JOIN race r ON r.race_id = x.race_id
    JOIN driver d ON d.driver_id = x.driver_id
    WHERE r.season_year = (SELECT MAX(season_year) FROM race)
    GROUP BY r.season_year, r.round_no, d.driver_code
)
SELECT p.*, SUM(points) OVER (
    PARTITION BY season_year, driver_code ORDER BY round_no
    ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
) AS running_points
FROM round_points p
ORDER BY driver_code, round_no
FETCH FIRST 24 ROWS ONLY;
