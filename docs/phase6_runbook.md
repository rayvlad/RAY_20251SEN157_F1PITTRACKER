# Phase VI · F1 Pit Tracker

Shimwa Ray Vladan · 20251SEN157 · Group B (Tuesday)

## Checkpoint 1 · Install

From the project root in Windows CMD, connect to your PDB as RAY_ADMIN using the password prompt. Run the installer once. It creates two tables, the package and eight triggers. Expect 10 VALID objects. Capture the PDB and status list.

```sql
@plsql/triggers/install_phase6.sql
```

HOLIDAYS stores dates at midnight. Load confirmed public-holiday dates for the upcoming calendar month as the owner and keep prior dates. The query in `queries/phase6_audit.sql` shows the half-open next-month date range. The policy checks the actual Kigali date against the calendar regardless of when a holiday was entered. Supply the published calendar before enabling employee use. The test suite uses a fictional holiday and rolls it back.

## Checkpoint 2 · Test the calendar and audit

```sql
@tests/03_phase6_calendar.sql
@queries/phase6_audit.sql
```

Expect four denied statements, two allowed statements and one compound-trigger statement with one processed row. The owner-only date override applies to the current session. It is cleared by the test and is never granted to employees. The autonomous audit records permission decisions even if the business transaction rolls back. ALLOWED means the calendar policy permitted the attempt. The compound trigger also records rows processed after statement execution. A row count does not imply a commit.

## Checkpoint 3 · Demonstrate access control and safe input

Run `@plsql/triggers/04_phase6_employee.sql` once as RAY_ADMIN. Use a unique password at the hidden prompt. The employee receives session access, read access to the reporting view and execute access to F1_PKG. The employee has no direct write privilege on the tables or access to the policy test override. Connect in a fresh window as F1_EMPLOYEE and run `@tests/04_phase6_employee.sql`. Capture the blocked direct update and zero rows for the quote-containing search. Static SQL with the input supplied as a PL/SQL variable treats the entire input as a value.

## Checkpoint 4 · Trace and compare

As RAY_ADMIN from the project root, run `@trace/01_phase6_trace.sql` and `@trace/02_phase6_trace.sql` in separate sessions. Each script enables SQL Trace for a different read transaction and prints the server trace path. In Windows CMD on the Oracle host, run TKPROF on each returned file. Replace the placeholders with the actual paths.

```bat
tkprof "<first trace path>" "trace\phase6_tx1_tkprof.txt" sys=no
tkprof "<second trace path>" "trace\phase6_tx2_tkprof.txt" sys=no
```

Record parse, execute and fetch counts, CPU and elapsed time for both queries. Explain differences in the reported number of rows and work done. Describe any change supported by the measurements. Add both actual outputs and screenshots.

## Checkpoint 5 · Complete the report and submit

Write `docs/phase6_report.pdf` using the actual screenshots and trace measurements. Address the calendar month boundary, simple vs compound triggers, autonomous audit persistence, the trace comparison, account privileges, bound inputs, simulated dates and personal feedback. Capture the PDB name alongside each set of results. Commit the code, actual test logs, report and evidence. Keep login passwords out of Git and screenshots.
