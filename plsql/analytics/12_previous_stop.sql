-- Student: Shimwa Ray Vladan
-- Student ID: 20251SEN157
-- Group: B (Tuesday)
-- Project: F1 Race Results and Pit-Stop Strategy Tracker

-- Which stops took longer than a driver's previous stop in the same race?
WITH stop_history AS (
    SELECT r.name AS race_name, p.race_id, d.driver_code, p.stop_no,
           p.duration_ms / 1000 AS stop_seconds,
           LAG(p.duration_ms / 1000) OVER (
               PARTITION BY p.race_id, p.driver_id ORDER BY p.stop_no
           ) AS previous_seconds
    FROM pit_stop p JOIN race r ON r.race_id = p.race_id
    JOIN driver d ON d.driver_id = p.driver_id
    WHERE r.season_year = (SELECT MAX(season_year) FROM race)
)
SELECT h.*, stop_seconds - previous_seconds AS increase_seconds
FROM stop_history h
WHERE stop_seconds > previous_seconds
ORDER BY increase_seconds DESC, race_id, driver_code, stop_no
FETCH FIRST 10 ROWS ONLY;
