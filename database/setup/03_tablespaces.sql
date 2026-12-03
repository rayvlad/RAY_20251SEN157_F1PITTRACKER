-- ============================================================================
-- INSY 8311 - Database Development with PL/SQL | Capstone Phase III
-- Student    : Shimwa Ray Vladan
-- Student ID : 20251SEN157
-- Group      : Tuesday (tue)
-- Project    : F1 Race Results and Pit-Stop Strategy Tracker
-- PDB        : tue_20251sen157_ray_f1pit_db
-- Oracle     : 21c Express Edition (local installation, CDB = XE)
-- Script     : 03_tablespaces.sql
-- Run as     : SYS AS SYSDBA (the script switches into the PDB itself)
-- Purpose    : Task 3 - create the data, index and temporary tablespaces and
--              make them ray_admin's defaults, with unlimited quotas.
-- ============================================================================

SET ECHO ON
SET LINESIZE 200
SET VERIFY OFF

ALTER SESSION SET CONTAINER = tue_20251sen157_ray_f1pit_db;
SHOW CON_NAME

-- Put the new files in the same folder as this PDB's own data files.
-- The folder is read from the PDB's SYSTEM data file into the variable pdb_dir.
COLUMN dir NEW_VALUE pdb_dir NOPRINT
SELECT SUBSTR(file_name, 1, INSTR(file_name, '\', -1)) AS dir
FROM   dba_data_files
WHERE  tablespace_name = 'SYSTEM';
PROMPT Data files will be created in: &pdb_dir

-- Data tablespace: 100M, grows 10M at a time up to 1G.
CREATE TABLESPACE f1pit_data
  DATAFILE '&pdb_dir.f1pit_data01.dbf'
  SIZE 100M AUTOEXTEND ON NEXT 10M MAXSIZE 1G;

-- Index tablespace: 50M, grows 10M at a time up to 500M.
CREATE TABLESPACE f1pit_idx
  DATAFILE '&pdb_dir.f1pit_idx01.dbf'
  SIZE 50M AUTOEXTEND ON NEXT 10M MAXSIZE 500M;

-- Temporary tablespace: 50M, grows 10M at a time up to 500M.
CREATE TEMPORARY TABLESPACE f1pit_temp
  TEMPFILE '&pdb_dir.f1pit_temp01.dbf'
  SIZE 50M AUTOEXTEND ON NEXT 10M MAXSIZE 500M;

-- ray_admin: default and temporary tablespaces, unlimited quota on data and index.
ALTER USER ray_admin
  DEFAULT TABLESPACE f1pit_data
  TEMPORARY TABLESPACE f1pit_temp
  QUOTA UNLIMITED ON f1pit_data
  QUOTA UNLIMITED ON f1pit_idx;

-- Quick check (full verification is in 05_verify.sql).
COLUMN username             FORMAT A15
COLUMN default_tablespace   FORMAT A20
COLUMN temporary_tablespace FORMAT A20
SELECT username, default_tablespace, temporary_tablespace
FROM   dba_users WHERE username = 'RAY_ADMIN';

SET ECHO OFF
