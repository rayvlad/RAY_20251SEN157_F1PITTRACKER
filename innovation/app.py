# Student: Shimwa Ray Vladan
# Student ID: 20251SEN157
# Group: B (Tuesday)
# Project: F1 Race Results and Pit-Stop Strategy Tracker

import oracledb
import streamlit as st

st.set_page_config(page_title="F1 Pit Tracker", layout="wide")
st.title("F1 Pit Tracker")
st.caption("Race results and pit-stop analytics")

with st.sidebar:
    st.subheader("Oracle connection")
    password = st.text_input("F1_EMPLOYEE password", type="password")

if not password:
    st.info("Enter your Oracle employee password to connect.")
    st.stop()


def read_rows(connection, statement, **binds):
    with connection.cursor() as cursor:
        cursor.execute(statement, binds)
        return [dict(zip((col[0] for col in cursor.description), row))
                for row in cursor]


def show_database_error(error):
    message = error.args[0].message
    if "ORA-20101" in message:
        policy_line = next(line for line in message.splitlines() if "ORA-20101" in line)
        st.error(policy_line)
    else:
        st.error(message)


try:
    with oracledb.connect(
        user="F1_EMPLOYEE", password=password,
        dsn="localhost:1521/tue_20251sen157_ray_f1pit_db",
    ) as connection:
        session = read_rows(connection, """
            SELECT SYS_CONTEXT('USERENV', 'CON_NAME') AS PDB_NAME,
                   SYS_CONTEXT('USERENV', 'SESSION_USER') AS ACCOUNT FROM dual
        """)[0]
        st.caption(f"{session['PDB_NAME']} · {session['ACCOUNT']}")
        seasons = read_rows(connection, """
            SELECT DISTINCT season_year
            FROM ray_admin.vw_race_results ORDER BY season_year DESC
        """)
        if not seasons:
            st.info("No race results are available.")
            st.stop()

        season_col, race_col = st.columns([1, 3])
        season = season_col.selectbox("Season", [row["SEASON_YEAR"] for row in seasons])
        races = read_rows(connection, """
            SELECT DISTINCT race_id, round_no, race_name
            FROM ray_admin.vw_race_results WHERE season_year = :season
            ORDER BY round_no, race_id
        """, season=season)
        race_labels = {row["RACE_ID"]: f"Round {row['ROUND_NO']} · {row['RACE_NAME']}"
                       for row in races}
        race_id = race_col.selectbox("Race", race_labels, format_func=race_labels.get)
        results = read_rows(connection, """
            SELECT result_id, position_order AS position, driver_code AS driver,
                   constructor_name AS constructor, points, laps, status
            FROM ray_admin.vw_race_results WHERE race_id = :race_id
            ORDER BY position_order, result_id
        """, race_id=race_id)
        pit = read_rows(connection, """
            SELECT pit_stops, avg_stop_sec, fastest_stop_sec
            FROM ray_admin.vw_race_pit_summary WHERE race_id = :race_id
        """, race_id=race_id)
        if pit:
            row = pit[0]
            count, average, fastest = st.columns(3)
            count.metric("Pit stops", row["PIT_STOPS"])
            average.metric("Average stop", f"{row['AVG_STOP_SEC']:.3f} s")
            fastest.metric("Fastest stop", f"{row['FASTEST_STOP_SEC']:.3f} s")
        else:
            st.caption("No pit stops were recorded for this race in the dataset.")

        st.subheader("Race standings")
        st.dataframe([{key.title(): value for key, value in row.items()
                       if key != "RESULT_ID"} for row in results], hide_index=True)

        st.subheader("Points correction demo")
        st.caption("Tries the Oracle correction procedure and rolls back any points change. "
                   "Phase VI policy decisions remain in the database audit.")
        result_labels = {row["RESULT_ID"]: f"{row['DRIVER']} · {row['CONSTRUCTOR']} · "
                                            f"{row['POINTS']} points · result {row['RESULT_ID']}"
                         for row in results}
        result_id = st.selectbox("Result", result_labels, format_func=result_labels.get)
        current_points = float(next(row["POINTS"] for row in results
                                    if row["RESULT_ID"] == result_id))
        points = st.number_input("Replacement points", value=current_points,
                                 step=0.25, format="%.2f", key=f"points-{result_id}")
        if st.button("Test correction"):
            try:
                with connection.cursor() as cursor:
                    cursor.callproc("RAY_ADMIN.F1_PKG.CORRECT_RESULT_POINTS", [result_id, points])
                st.success("Oracle accepted the correction. The demo rolled back the points change.")
            except oracledb.DatabaseError as error:
                show_database_error(error)
            finally:
                connection.rollback()
except oracledb.Error as error:
    show_database_error(error)
