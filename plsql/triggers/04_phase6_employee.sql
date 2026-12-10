-- Student: Shimwa Ray Vladan
-- Student ID: 20251SEN157
-- Group: B (Tuesday)
-- Project: F1 Race Results and Pit-Stop Strategy Tracker

-- Run once as the schema owner with administrative privileges in the project PDB.
-- Use a new password made up of letters, numbers, and standard punctuation.
-- Avoid double quotes and ampersands for this SQL*Plus prompt.
WHENEVER SQLERROR EXIT SQL.SQLCODE ROLLBACK
SET ECHO OFF
SET VERIFY OFF
SHOW CON_NAME
ACCEPT f1_employee_password CHAR PROMPT 'New password for F1_EMPLOYEE: ' HIDE
CREATE USER f1_employee IDENTIFIED BY "&f1_employee_password";
UNDEFINE f1_employee_password
GRANT CREATE SESSION TO f1_employee;
GRANT SELECT ON vw_race_results TO f1_employee;
GRANT EXECUTE ON f1_pkg TO f1_employee;
WHENEVER SQLERROR CONTINUE NONE
