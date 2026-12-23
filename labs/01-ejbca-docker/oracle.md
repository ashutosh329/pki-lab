# Running lab 01 on Oracle Database

EJBCA supports Oracle, and the Community image ships the Oracle driver. Checked on 2026-12-23: `keyfactor/ejbca-ce` 9.6.3 contains `/opt/keyfactor/dbopt/oracle/jdbc-driver.jar` and selects it automatically when `DATABASE_JDBC_URL` starts with `jdbc:oracle:`. (Docker Hub's page only mentions MariaDB and PostgreSQL.)

## 1. Prepare the Oracle user

Connect to the pluggable database (for Oracle 21c XE it is `XEPDB1`; for 23ai Free it is `FREEPDB1`), not the root container:

```sql
ALTER SESSION SET container = XEPDB1;     -- 21c XE; check with SHOW pdbs;
CREATE USER ejbca IDENTIFIED BY "<strong password>";
GRANT CREATE SESSION, CREATE TABLE, CREATE VIEW, CREATE SEQUENCE, CREATE SYNONYM TO ejbca;
GRANT CREATE ANY TRIGGER, CREATE ANY PROCEDURE TO ejbca;
GRANT UNLIMITED TABLESPACE TO ejbca;      -- lab only; use a quota on a dedicated tablespace in production
```

Grants are from Keyfactor's [Creating the Database](https://docs.keyfactor.com/ejbca/latest/creating-the-database) page. EJBCA creates its own tables on first start.

## 2. Point EJBCA at Oracle

In `docker-compose.yml`, remove the MariaDB service and change the EJBCA environment:

```yaml
      DATABASE_JDBC_URL: jdbc:oracle:thin:@//oracle-db:1521/XEPDB1
      DATABASE_USER: ejbca
      DATABASE_PASSWORD: ${DB_PASSWORD}
```

`oracle-db` must resolve from inside the EJBCA container. If Oracle runs in Docker, put both containers on the same Docker network and use its container name. If Oracle runs on the host, use `host.docker.internal` (Docker Desktop) or the host IP, and make sure the listener accepts remote connections on 1521.

## 3. Check the driver was picked up

```bash
docker compose logs ejbca-node1 | grep -iE "Oracle database|datasource|jdbc" | head -20
```

The log should say `Oracle database.` near the start. The driver file is named `jdbc-driver.jar`, so searching for `ojdbc*.jar` finds nothing even though it is there.

## 4. Verify

```sql
-- as ejbca, in the PDB
SELECT COUNT(*) FROM user_tables;            -- dozens of tables after first start
SELECT name, status FROM CAData;              -- after you create a CA
```

Restart EJBCA and confirm the CA is still there.

## What broke and how I fixed it

(fill in)
