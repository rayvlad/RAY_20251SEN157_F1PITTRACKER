-- Student: Shimwa Ray Vladan
-- Student ID: 20251SEN157
-- Group: B (Tuesday)
-- Project: F1 Race Results and Pit-Stop Strategy Tracker

CREATE OR REPLACE PROCEDURE print_race_standings (
    p_race_id IN race.race_id%TYPE,
    p_rows IN OUT NUMBER
) IS
    CURSOR cur_standings IS
        SELECT x.position_order, d.driver_code, x.points
        FROM result x JOIN driver d ON d.driver_id = x.driver_id
        WHERE x.race_id = p_race_id
        ORDER BY x.position_order, x.result_id;
    TYPE t_standings IS TABLE OF cur_standings%ROWTYPE;
    l_batch t_standings;
    l_count NUMBER := p_rows;
    l_exists NUMBER;
    c_batch_size CONSTANT PLS_INTEGER := 50;
BEGIN
    IF p_rows IS NULL OR p_rows < 0 OR p_rows != TRUNC(p_rows) THEN
        RAISE_APPLICATION_ERROR(-20012, 'Starting row count must be a nonnegative integer.');
    END IF;
    SELECT 1 INTO l_exists FROM race WHERE race_id = p_race_id;
    OPEN cur_standings;
    LOOP
        FETCH cur_standings BULK COLLECT INTO l_batch LIMIT c_batch_size;
        EXIT WHEN l_batch.COUNT = 0;
        FOR i IN 1 .. l_batch.COUNT LOOP
            DBMS_OUTPUT.PUT_LINE(l_batch(i).position_order || ' | ' ||
                                 l_batch(i).driver_code || ' | ' || l_batch(i).points);
        END LOOP;
        l_count := l_count + l_batch.COUNT;
    END LOOP;
    CLOSE cur_standings;
    p_rows := l_count;
EXCEPTION
    WHEN NO_DATA_FOUND THEN
        RAISE_APPLICATION_ERROR(-20005, 'Unknown race ID.');
    WHEN OTHERS THEN
        IF cur_standings%ISOPEN THEN
            CLOSE cur_standings;
        END IF;
        RAISE;
END print_race_standings;
/
SHOW ERRORS PROCEDURE print_race_standings
