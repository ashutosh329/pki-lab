# Lab 00: EJBCA concepts for CA operators

**Goal:** map EJBCA's objects to the jobs a CA team already does.

| EJBCA object | What it is | Day-to-day CA equivalent |
|---|---|---|
| Crypto Token | Where the CA's keys live (soft keystore or PKCS#11 HSM) | HSM partition and key labels |
| CA | The signing entity, its keys, validity, CRL settings | Root CA / issuing (sub) CA |
| Certificate Profile | What the issued certificate looks like: key types, validity, KU, EKU, extensions, CDP/AIA | Certificate profile in the CP/CPS |
| End Entity Profile | Who may request what: DN fields, SANs, allowed cert profiles and CAs | Subscriber vetting rules and request form |
| End Entity | A registered subscriber with a username and enrolment secret | Approved subscriber / application |
| Publisher | Pushes certs and CRLs out (LDAP, folders, VA) | Repository publication |
| Roles and access rules | Who can do what in the admin UI and APIs | Trusted roles, separation of duties |
| Approval profiles | N-of-M approval for sensitive actions | Dual control |
| CA / RA / VA split | Separate nodes for signing, registration and validation | Offline/online separation, OCSP responders |
| Audit log | Signed, tamper-evident log of every action | Audit trail reviewed by auditors |

## My notes

Add your own observations here as you go: where EJBCA matches how you work, and where it differs.
