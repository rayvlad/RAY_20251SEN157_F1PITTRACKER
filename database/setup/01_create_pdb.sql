-- ============================================================================
-- INSY 8311 - Database Development with PL/SQL | Capstone Phase III
-- Student    : Shimwa Ray Vladan
-- Student ID : 20251SEN157
-- Group      : Tuesday (tue)
-- Project    : F1 Race Results and Pit-Stop Strategy Tracker
-- PDB        : tue_20251sen157_ray_f1pit_db
-- Oracle     : 21c Express Edition (local installation, CDB = XE)
-- Script     : 01_create_pdb.sql
-- Run as     : SYS AS SYSDBA, connected to the CDB root (CDB$ROOT)
-- Purpose    : Task 1 - create, open and save the state of the PDB
--              Task 5 - set the EM Express HTTPS port for the PDB (5557)
-- ============================================================================

SET ECHO ON
SET LINESIZE 200
SET PAGESIZE 100
COLUMN name      FORMAT A35
COLUMN open_mode FORMAT A12

SHOW CON_NAME
SELECT TO_CHAR(SYSDATE, 'YYYY-MM-DD HH24:MI:SS') AS run_time FROM dual;

-- ---------------------------------------------------------------------------
-- Task 1: create the PDB from the seed (PDB$SEED).
-- ADMIN USER is required by Oracle when creating a PDB from the seed; it gets
-- only the PDB_DBA role. The project admin user ray_admin is created in 02.
-- FILE_NAME_CONVERT copies the seed's data files into a new folder named after
-- the PDB. Both upper- and lower-case pairs are given because Windows paths in
-- XE are usually stored in upper case; Oracle uses the first pair that matches.
-- Oracle 21c XE allows up to 3 user PDBs (XEPDB1 already uses one).
-- ---------------------------------------------------------------------------
CREATE PLUGGABLE DATABASE tue_20251sen157_ray_f1pit_db
  ADMIN USER pdbadmin IDENTIFIED BY ray
  FILE_NAME_CONVERT = ('PDBSEED', 'TUE_20251SEN157_RAY_F1PIT_DB',
                       'pdbseed', 'tue_20251sen157_ray_f1pit_db');

-- Open the PDB and save its state so it opens automatically after a restart.
ALTER PLUGGABLE DATABASE tue_20251sen157_ray_f1pit_db OPEN;
ALTER PLUGGABLE DATABASE tue_20251sen157_ray_f1pit_db SAVE STATE;

-- Confirm: the PDB is open READ WRITE and its state is saved.
SELECT con_id, name, open_mode FROM v$pdbs ORDER BY con_id;

COLUMN con_name FORMAT A35
COLUMN state    FORMAT A12
SELECT con_name, state FROM dba_pdb_saved_states;

-- ---------------------------------------------------------------------------
-- Task 5: EM Express HTTPS port for this PDB.
-- Port 55xx where xx = last two digits of the student ID (20251SEN157 -> 57).
-- Then open https://localhost:5557/em and log in as ray_admin / ray
-- (leave the "Container Name" box empty when using the PDB's own port).
-- ---------------------------------------------------------------------------
ALTER SESSION SET CONTAINER = tue_20251sen157_ray_f1pit_db;
EXEC DBMS_XDB_CONFIG.SETHTTPSPORT(5557);
SELECT DBMS_XDB_CONFIG.GETHTTPSPORT AS em_https_port FROM dual;

ALTER SESSION SET CONTAINER = CDB$ROOT;
SET ECHO OFF
