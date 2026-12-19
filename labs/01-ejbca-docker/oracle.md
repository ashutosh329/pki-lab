# Running lab 01 on Oracle Database

EJBCA supports Oracle, and Keyfactor documents it for its Enterprise containers and appliances. The **Community** container image says it bundles JDBC drivers for MariaDB and PostgreSQL only, so Oracle is an experiment here, not a documented path.

## 1. Prepare the Oracle user

Connect to the pluggable database (for Oracle Free/XE this is usually `FREEPDB1` or `XEPDB1`), not the root container:

```sql
ALTER SESSION SET container = FREEPDB1;   -- use your PDB name (SHOW pdbs;)
CREATE USER ejbca IDENTIFIED BY "<strong password>";
GRANT CREATE SESSION, CREATE TABLE, CREATE VIEW, CREATE SEQUENCE, CREATE SYNONYM TO ejbca;
GRANT CREATE ANY TRIGGER, CREATE ANY PROCEDURE TO ejbca;
GRANT UNLIMITED TABLESPACE TO ejbca;      -- lab only; use a quota on a dedicated tablespace in production
```

Grants are from Keyfactor's [Creating the Database](https://docs.keyfactor.com/ejbca/latest/creating-the-database) page. EJBCA creates its own tables on first start.

## 2. Point EJBCA at Oracle

In `docker-compose.yml`, remove the MariaDB service and change the EJBCA environment:

```yaml
      DATABASE_JDBC_URL: jdbc:oracle:thin:@//oracle-db:1521/FREEPDB1
      DATABASE_USER: ejbca
      DATABASE_PASSWORD: ${DB_PASSWORD}
```

`oracle-db` must resolve from inside the EJBCA container: put both containers on the same Docker network, or use the host's IP if Oracle runs outside Docker.

## 3. Check whether the driver is there

```bash
docker exec ejbca sh -c 'find / -iname "ojdbc*.jar" 2>/dev/null'
docker compose logs ejbca-node1 | grep -iE "oracle|datasource|jdbc" | head -20
```

- **Jar found and no datasource errors:** continue to step 4.
- **No jar, or "No suitable driver" / driver class errors:** the image cannot talk to Oracle as shipped. Either build a custom image that adds the Oracle JDBC driver to WildFly (undocumented for Community, advanced), or run this lab on PostgreSQL and keep Oracle for an Enterprise trial.

## 4. Verify

```sql
-- as ejbca, in the PDB
SELECT COUNT(*) FROM user_tables;            -- dozens of tables after first start
SELECT name, status FROM CAData;              -- after you create a CA
```

Restart EJBCA and confirm the CA is still there.

## What broke and how I fixed it

(fill in)
