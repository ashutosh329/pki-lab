# Lab 08: SignServer, production style

**Goal:** run SignServer the way a signing service is run in production, then log in to its admin web with a named certificate.
**Time:** 2 sessions.
**Based on:** [Quick Start SignServer container](https://docs.keyfactor.com/how-to/latest/quick-start-signserver-container-with-client-certi), container scripts in `keyfactor/signserver-ce:7.7.1`.

## What makes it production style

| Control | Demo setup | This lab |
|---|---|---|
| Database | Built-in H2 file | Oracle 21c XE, own schema user `signserver` (same PDB as EJBCA) |
| Admin access | `ALLOW_ANY=true`, any trusted cert is admin | `ALLOW_ANY=false`, only listed certificates (serial + issuer) |
| Server TLS | Self-signed, generated at start | `signserver.lab` certificate issued by the lab CA |
| Secrets | In the command line | `.env` and `./secrets`, both git-ignored |
| State | Lost with `--rm` | Named volume + database, survives restarts |
| Audit | Default | Audit log written to the database and reviewed |
| Version | `latest` | Pinned `7.7.1` |

## Steps

1. **Database.** As SYSDBA, edit the password in `create-signserver-user.sql` and run it. It creates the `signserver` user in XEPDB1.
2. **Certificates from EJBCA** (preferred). In EJBCA, issue from your Lab Sub CA (or ManagementCA):
   - an admin client certificate, CN `SignServer Admin 1`, EKU clientAuth, as a .p12 for your browser;
   - a server certificate, CN `signserver.lab`, SAN `signserver.lab` and `localhost`, EKU serverAuth, as a .p12.
   Then lay out the secrets:
   ```
   mkdir -p secrets/tls/cas secrets/tls/ks
   cp <issuing CA>.pem   secrets/tls/cas/ManagementCA.crt   # CA that issued the admin cert
   cp <server>.p12       secrets/tls/ks/server.p12           # its password = TLS_KEYSTORE_PASSWORD
   ```
   **EJBCA not running?** Run `TLS_KEYSTORE_PASSWORD=<same as .env> ./make-certs-openssl.sh` instead. It builds the same layout from a throwaway OpenSSL CA.
3. **Config.** `cp .env.example .env` and set the JDBC URL and passwords. Add `127.0.0.1 signserver.lab` to your hosts file.
4. **Start.** `docker compose up -d && docker compose logs -f signserver` and wait for `SignServer is now running!`. The log must say `Oracle database.` and `Using an externally provided server side TLS keystore.`
5. **Authorize your admin** (nobody is admin until you do this):
   ```
   SERIAL=$(openssl x509 -noout -serial -in admin.pem | cut -d= -f2)
   ISSUER=$(openssl x509 -noout -issuer -nameopt RFC2253 -in admin.pem | sed 's/^issuer=//; s/,/, /g')
   docker exec signserver signserver wsadmins -add -certserialno $SERIAL -issuerdn "$ISSUER"
   docker exec signserver signserver wsadmins -list
   ```
6. **Offboarding drill.** Add the second certificate, confirm it gets in, then remove it with `wsadmins -remove -certserialno ... -issuerdn ...` and confirm it is locked out again.
7. **Log in.** Import the admin .p12 into your browser, open `https://signserver.lab:8444/signserver/adminweb/`, choose the certificate, click Login. You land on **Workers** (empty for now).

## Proof it works

Tested on 2026-12-23 with SignServer CE 7.7.1, Oracle 21c XE and PostgreSQL 16:

- [ ] Server certificate: `openssl s_client -connect 127.0.0.1:8444 -servername signserver.lab </dev/null | openssl x509 -noout -subject -issuer` shows `signserver.lab` issued by your lab CA.
- [ ] Before step 5, the admin cert gets **Administrator not authorized to resource**.
- [ ] After step 5, the admin cert reaches **Workers**.
- [ ] A second cert from the same CA that is not listed still gets **not authorized**.
- [ ] `docker compose down && docker compose up -d`: the admin list and login survive.
- [ ] Oracle has SignServer's tables: `select count(*) from user_tables;` as `signserver` (6 on 7.7.1).
- [ ] Audit log shows the admin change, for example in the admin web's Audit Log page, or `select eventtype, eventstatus, authtoken from auditrecorddata order by timestamp desc;` (the `wsadmins -add` appears as `SET_GLOBAL_PROPERTY` by `CLI user`).

## Where this still falls short of real production

- **Keys are in software.** SignServer Community workers here use keystore files. Production signing keys live in an HSM with dual control.
- **Community edition.** Keyfactor says it is not for production: no PAdES/XAdES/CAdES, no Authenticode, no vendor support or security SLA.
- **One node, one database.** No high availability, no database backup or restore drill yet (add one as an exercise).
- **Admin cert check is serial + issuer.** No revocation check of admin certificates is set up in this lab.
- **The CLI is root-equivalent.** Anyone with `docker exec` on the host can add admins. In production that host access is itself a controlled, audited role.

## What broke and how I fixed it

(fill in)
