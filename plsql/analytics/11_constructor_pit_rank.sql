-- Student: Shimwa Ray Vladan
-- Student ID: 20251SEN157
-- Group: B (Tuesday)
-- Project: F1 Race Results and Pit-Stop Strategy Tracker

-- Which constructors have the fastest median recorded pit stops each season?
WITH team_medians AS (
    SELECT r.season_year, c.constructor_id, c.name,
           ROUND(MEDIAN(p.duration_ms) / 1000, 3) AS median_seconds
    FROM race r JOIN pit_stop p ON p.race_id = r.race_id
    CROSS JOIN constructor c
    WHERE EXISTS (
        SELECT 1 FROM result x WHERE x.race_id = p.race_id
        AND x.driver_id = p.driver_id AND x.constructor_id = c.constructor_id
    )
    GROUP BY r.season_year, c.constructor_id, c.name
)
SELECT t.*, DENSE_RANK() OVER (
    PARTITION BY season_year ORDER BY median_seconds
) AS pit_rank
FROM team_medians t
ORDER BY season_year DESC, pit_rank, constructor_id
FETCH FIRST 20 ROWS ONLY;
