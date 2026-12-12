# F1 Pit Tracker · Live Oracle demo

The proposal named Oracle APEX. This implementation uses Python and Streamlit to run locally with the existing Oracle XE service and employee account. The interface reads live standings and race pit-stop summaries, and submits a points correction through F1_PKG. It uses a rollback-only correction demo to preserve the imported dataset. Calendar policy decisions survive rollback in the Phase VI audit.

## Run from Windows CMD

1. From the project root, connect as RAY_ADMIN using the SQL*Plus password prompt and run `@innovation/grant_read_access.sql`. This adds read access to the existing pit-stop summary view. The Phase VI employee setup must already have granted access to the race-results view and F1_PKG.
2. Exit SQL*Plus and run the following from the project root.

```bat
py -m venv .venv
.venv\Scripts\python -m pip install -r innovation\requirements.txt
.venv\Scripts\python -m streamlit run innovation\app.py --server.address 127.0.0.1
```

3. Open the local URL shown by Streamlit. Enter the existing F1_EMPLOYEE password in the sidebar. The app shows the Oracle PDB and session account after connecting.
4. Record the installed package versions for your submission with `.venv\Scripts\python -m pip show streamlit oracledb`. The app uses the default python-oracledb Thin connection to the local Oracle listener.

## Demonstrate

- Select a 2024 race and show the live standings and pit-stop metrics. Capture the PDB, account and results under `innovation/screenshots/`.
- Choose a result and submit a test points correction. On a weekday or a stored holiday, expect Oracle's ORA-20101 policy message. On an allowed weekend, Oracle can accept the procedure call and the app rolls back the change.
- To show the policy audit, run `@queries/phase6_audit.sql` as RAY_ADMIN and find the F1_EMPLOYEE attempt. On a weekend use the existing owner-only simulated-date test to demonstrate a denied statement separately.
- Explain why the employee reads reporting views and calls F1_PKG while the owner manages the calendar. Both the query filters and the procedure arguments use bind values.

Keep the password out of screenshots and Git. The `.venv` folder belongs only on your laptop.
