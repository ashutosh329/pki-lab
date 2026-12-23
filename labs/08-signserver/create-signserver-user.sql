-- Run as SYSDBA:  sqlplus sys/<password>@//localhost:1521/XE as sysdba @create-signserver-user.sql
-- Creates a separate schema for SignServer in the same PDB as EJBCA. Never share EJBCA's user.
ALTER SESSION SET container = XEPDB1;
CREATE USER signserver IDENTIFIED BY "change-me";
GRANT CREATE SESSION, CREATE TABLE, CREATE VIEW, CREATE SEQUENCE, CREATE SYNONYM TO signserver;
GRANT CREATE ANY TRIGGER, CREATE ANY PROCEDURE TO signserver;
ALTER USER signserver QUOTA 2G ON USERS;
EXIT;
