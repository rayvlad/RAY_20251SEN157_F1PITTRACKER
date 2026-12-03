-- ============================================================================
-- INSY 8311 - Database Development with PL/SQL | Capstone Phase III
-- Student    : Shimwa Ray Vladan
-- Student ID : 20251SEN157
-- Group      : Tuesday (tue)
-- Project    : F1 Race Results and Pit-Stop Strategy Tracker
-- PDB        : tue_20251sen157_ray_f1pit_db
-- Oracle     : 21c Express Edition (local installation, CDB = XE)
-- Script     : 02_create_user.sql
-- Run as     : SYS AS SYSDBA (the script switches into the PDB itself)
-- Purpose    : Task 2 - create the PDB admin user ray_admin with the DBA role
--              and confirm the connection.
-- Note       : Password = first name. Lab-only convention; never use weak
--              passwords on a real system.
-- ============================================================================

SET ECHO ON
SET LINESIZE 200

ALTER SESSION SET CONTAINER = tue_20251sen157_ray_f1pit_db;
SHOW CON_NAME

-- Local user: it exists only inside this PDB (no C## prefix).
CREATE USER ray_admin IDENTIFIED BY ray;

GRANT CREATE SESSION TO ray_admin;
GRANT DBA TO ray_admin;

-- Default and temporary tablespaces and quotas are set in 03_tablespaces.sql,
-- because those tablespaces must exist first.

-- ---------------------------------------------------------------------------
-- Connection test: connect as the new user to the PDB's own service.
-- Take the Task 2 screenshot of this output.
-- ---------------------------------------------------------------------------
CONNECT ray_admin/ray@localhost:1521/tue_20251sen157_ray_f1pit_db

SHOW CON_NAME
SHOW USER
COLUMN role FORMAT A20
SELECT granted_role AS role FROM user_role_privs;
SELECT TO_CHAR(SYSDATE, 'YYYY-MM-DD HH24:MI:SS') AS connected_at FROM dual;

SET ECHO OFF
