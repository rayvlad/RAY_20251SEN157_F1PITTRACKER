-- Student: Shimwa Ray Vladan
-- Student ID: 20251SEN157
-- Group: B (Tuesday)
-- Project: F1 Race Results and Pit-Stop Strategy Tracker

CREATE TABLE holidays (
    holiday_date DATE CONSTRAINT pk_holidays PRIMARY KEY,
    holiday_name VARCHAR2(100 CHAR) CONSTRAINT nn_holidays_name NOT NULL,
    CONSTRAINT ck_holiday_midnight CHECK (holiday_date = TRUNC(holiday_date))
) TABLESPACE f1pit_data;

CREATE TABLE dml_access_audit (
    attempt_id NUMBER GENERATED ALWAYS AS IDENTITY CONSTRAINT pk_dml_access_audit PRIMARY KEY,
    attempted_at TIMESTAMP WITH TIME ZONE DEFAULT SYSTIMESTAMP CONSTRAINT nn_dml_audit_time NOT NULL,
    db_username VARCHAR2(128 CHAR) CONSTRAINT nn_dml_audit_user NOT NULL,
    table_name VARCHAR2(128 CHAR) CONSTRAINT nn_dml_audit_table NOT NULL,
    operation VARCHAR2(6 CHAR) CONSTRAINT nn_dml_audit_op NOT NULL,
    decision VARCHAR2(7 CHAR) CONSTRAINT nn_dml_audit_decision NOT NULL,
    reason VARCHAR2(100 CHAR) CONSTRAINT nn_dml_audit_reason NOT NULL,
    rows_processed NUMBER,
    CONSTRAINT ck_dml_audit_op CHECK (operation IN ('INSERT','UPDATE','DELETE')),
    CONSTRAINT ck_dml_audit_decision CHECK (decision IN ('ALLOWED','DENIED')),
    CONSTRAINT ck_dml_audit_rows CHECK (rows_processed >= 0)
) TABLESPACE f1pit_data;
