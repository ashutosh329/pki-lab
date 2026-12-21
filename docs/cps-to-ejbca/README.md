# From CPS to EJBCA

**A step-by-step order for turning a CA's Certification Practice Statement into a working EJBCA configuration.**

Part of [pki-lab](../../README.md). PDF version: [cps-to-ejbca-guide.pdf](cps-to-ejbca-guide.pdf). Blank mapping sheet: [cps-mapping-template.xlsx](cps-mapping-template.xlsx).

Section numbers follow the RFC 3647 layout that most CPS documents use, so "4.9.7" means CRL issuance frequency in almost any CPS. Menu names are from EJBCA 9.x Admin Web; older versions use similar names. Everything here uses lab names: national root, licensed CA, sub-CA, end entity.

## How to use this guide

A CPS is written top-down: who you are, how you verify people, how you run operations, then the technical profiles at the end. EJBCA has to be built bottom-up: keys first, then profiles, then CAs, then the things that hang off a CA. So do not configure while you read. Read the whole CPS once, fill the mapping sheet, then build in the order below.

```
Build order                         CPS sections
 0  Mapping sheet                    all
 1  Crypto tokens                    6.1, 6.2
 2  CA certificate profiles          7.1, 6.3.2
 3  Root (import external)           1.3.1, 6.1.4
 4  Licensed CA and sub-CA           1.3.1, 3.1, 5.6
 5  CA revocation settings           4.9.7-4.9.9, 7.2
 6  End entity certificate profiles  1.4, 6.1.7, 7.1
 7  Validators                       6.1.5, 6.1.6
 8  End entity profiles              3.1, 3.2, 4.1-4.3
 9  Publishers and services          2.1-2.3
10  OCSP responder                   4.9.9, 4.10, 7.3
11  Roles and approvals              5.2, 6.2.2
12  Audit logging and time           5.4, 5.5, 6.8
13  Protocols and RA                 3.2, 4.1-4.4
14  Backup and DR                    5.1.8, 5.7, 6.2.4
15  Test and sign off                8, whole sheet
```

## The hierarchy this guide assumes

```
National root          offline, run by a separate authority (external to your EJBCA)
  └─ Licensed CA       your CA, certified by the national root through a CSR
       ├─ Sub-CA       online issuing CA, signed by the licensed CA
       │    └─ end entities (individual signing, document signer, device)
       └─ (optional) short-lived signing certificates issued directly, if the CPS says so
```

If your CPS describes a different shape, change step 3 and step 4; the order of everything else stays the same.

---

## Step 0. Build the mapping sheet first

**CPS:** the whole document. **Output:** a spreadsheet, one row per requirement.

Before touching EJBCA, go through the CPS and write every value that can become a setting into a sheet with these columns:

| Column | What goes in it |
|---|---|
| CPS section | The clause number, for example 4.9.7 |
| Requirement / value | The exact value or a short quote, for example "CRL issued at least every 24 h, valid 7 days" |
| EJBCA location | Menu path, for example CA Functions > Certificate Authorities > (CA) > CRL Expire Period |
| EJBCA setting | What you will type or tick |
| Lab value | What you use in the lab if it differs (soft token instead of HSM, shorter validity) |
| Status | Not started / configured / tested |
| Notes / open questions | Conflicts, gaps, things to ask the policy owner |

The sheet is the real deliverable of this step. It shows gaps early (a validity the CPS never states, a policy OID that does not match the regulator's list), it becomes your test plan in step 15, and it is what an auditor asks for when they say "show me how the CPS is implemented".

Also note anything the CPS **forbids** (no key escrow of signing keys, no renewal without re-verification, no anonymous certificates). Those become negative tests.

**Watch for:** regulator orders newer than the CPS. A CPS revision often lags a regulatory change (for example a move to larger key sizes). Record both values and which one wins.

---

## Step 1. Crypto tokens

**CPS:** 6.1 (key pair generation), 6.1.5 (key sizes), 6.2 (private key protection, FIPS level, m-of-n, activation). **EJBCA:** CA Functions > Crypto Tokens.

1. Create **one crypto token per CA** (licensed CA, sub-CA, and later the OCSP signer). Never share a token between CAs: it ties their key lifecycles together.
2. Production: a **PKCS#11** token on an HSM at the FIPS 140-2/140-3 level your CPS states (usually Level 3 for CA keys). Lab: a **Soft** token.
3. Generate keys with clear aliases, for example `signKey` (CA signing), `defaultKey` (encryption, RSA only), `testKey` (health checks). Key spec comes from 6.1.5, for example RSA 4096 or EC P-384.
4. **Auto-activation:** off in production. The CPS activation rules (6.2.8, 6.2.9) normally require a person to enter activation data. In a lab it can be on for convenience; write that down as a lab deviation.

**Note:** EJBCA Community 9.6 and later removed PKCS#11 crypto tokens. To practise HSM tokens use Community 9.3.x with SoftHSM, or the Enterprise trial (pki-lab lab 04).

**Watch for:** key size in the CPS versus key size the HSM partition policy allows, and whether the CPS requires key generation inside the module (it almost always does for CA keys).

---

## Step 2. CA certificate profiles

**CPS:** 7.1 (certificate profile), 7.1.2 (extensions), 7.1.6 (policy OIDs), 6.3.2 (validity). **EJBCA:** CA Functions > Certificate Profiles.

Clone the built-in `ROOTCA` or `SUBCA` profile, never edit the originals. For each CA tier set:

| Setting | From the CPS |
|---|---|
| Available key algorithms and bit lengths / curves | 6.1.5 |
| Signature algorithm | 6.1.5 / 7.1.3, for example SHA256WithRSA |
| Validity | 5.6 / 6.3.2 (CA certificate lifetime) |
| Basic Constraints | CA:true, critical; **Path Length Constraint** per tier (see step 4) |
| Key Usage | keyCertSign + cRLSign, critical (some CPSs add digitalSignature for OCSP signing by the CA) |
| Certificate Policies | CA policy OID and any class OIDs the CA may issue under; CPS URI qualifier if required |
| CRL Distribution Points / Authority Information Access | "Use CA defined" so the values come from the issuing CA (step 5) |

**Watch for:** the CA validity must cover the longest validity of anything it will issue. A 10-year sub-CA cannot issue a 3-year certificate in its 8th year without the certificate being cut short.

---

## Step 3. The root

**CPS:** 1.3.1 (CA hierarchy), 6.1.4 (CA public key delivery).

- **Real national hierarchy:** the root is run by a separate authority, outside your EJBCA. You only **import its certificate**: CA Functions > Certificate Authorities > Import CA certificate. Verify the fingerprint against the value the root authority publishes before you import.
- **Lab:** create the offline root with [`scripts/offline-root.sh`](../../scripts/offline-root.sh) (`init`, then `crl`), record its SHA-256 fingerprint in a ceremony log, and import it the same way.

The imported root shows as an external CA. It never signs anything inside EJBCA.

---

## Step 4. Licensed CA and sub-CA

**CPS:** 1.3.1, 3.1 (naming), 5.6 (key changeover and lifetimes), 7.1.4 (name forms). **EJBCA:** CA Functions > Certificate Authorities.

**Licensed CA (signed by the external root):**

1. Create the CA with **Signed By: External CA**, its crypto token from step 1, the CA certificate profile from step 2, and the subject DN exactly as the CPS naming section and the root authority require.
2. Click **Make Certificate Request** and download the CSR.
3. Have the root sign it. Real world: send it to the root authority through its formal process, usually inside a key ceremony. Lab: `offline-root.sh sign <dir> licensedca.csr licensedca.pem`.
4. Back in EJBCA, **Receive Certificate Response** with the signed certificate. The CA status changes to Active.

**Sub-CA (signed by the licensed CA):** create it with **Signed By:** the licensed CA, its own crypto token, and a sub-CA certificate profile.

**Path length:** a typical three-tier national chain is root pathLen 2 (or none), licensed CA pathLen 1, sub-CA pathLen 0. Use what the CPS and the root's own CPS state.

**Also set on each CA now:** Enforce unique public keys (on), Enforce unique DN (per CPS), serial number size (at least 64 bits of randomness, 20 octets is common), and Finish User (on).

---

## Step 5. CA-level revocation settings

**CPS:** 4.9.7 (CRL issuance frequency), 4.9.8 (CRL latency), 4.9.9 (online status checking), 7.2 (CRL profile), 2.1 (repositories). **EJBCA:** CA Functions > Certificate Authorities > (CA) and System Functions > Services.

| EJBCA field | From the CPS | Example |
|---|---|---|
| CRL Expire Period | CRL validity / nextUpdate | 7 days |
| CRL Issue Interval | how often a new CRL is issued | 24 hours or less |
| CRL Overlap Time | publish a new CRL before the old one expires | 10 minutes to several hours |
| Delta CRL Period | only if the CPS offers delta CRLs | 0 (off) |
| Generate CRL upon revocation | CPS rules for urgent revocation (key compromise) | on |
| Default CRL Distribution Point | URL in the CPS / repository section | `http://pki.lab/crl/subca.crl` |
| Default OCSP Service Locator | OCSP URL | `http://pki.lab/ocsp` |
| Authority Information Access (CA issuers) | where the CA certificate is published | `http://pki.lab/certs/subca.cer` |

Then create a **CRL Updater** service (System Functions > Services) that runs often enough to meet the issue interval. Without it, CRLs only appear when you click Create CRL.

**Watch for:** "issued at least every 24 hours" and "valid for 7 days" are two different settings. The first is the issue interval, the second is the expire period.

---

## Step 6. End entity certificate profiles

**CPS:** 1.4 (certificate usage), 6.1.7 (key usage purposes), 6.3.2 (subscriber validity), 7.1 (profile). **EJBCA:** CA Functions > Certificate Profiles.

Make **one profile per certificate class or type** the CPS defines. Common ones in a government-style CPS:

| Profile | Key usage | EKU | Notes |
|---|---|---|---|
| Individual signing | digitalSignature, nonRepudiation | per CPS (often none, or emailProtection / document signing) | class policy OID |
| Individual encryption | keyEncipherment (RSA) or keyAgreement (EC) | emailProtection | only if the CPS issues separate encryption certificates; key escrow rules apply |
| Document signer (organisation) | digitalSignature, nonRepudiation | document signing OID if the CPS defines one | organisation DN fields required |
| Device / server | digitalSignature, keyEncipherment | serverAuth, clientAuth | SAN required |
| Short-lived signing (online signing service) | digitalSignature, nonRepudiation | per CPS | validity in minutes; often no revocation and no CRL entry |
| OCSP signer | digitalSignature | OCSPSigning | id-pkix-ocsp-nocheck; short validity (step 10) |

For each profile set: allowed key algorithms and sizes, signature algorithm, validity (and whether validity override is allowed), key usage and criticality, EKU, **Certificate Policies** (class OID, CPS URI, user notice text if the CPS requires one), subject alternative name rules, CDP and AIA ("use CA defined"), available CAs (only the sub-CA, usually), and publishers (step 9).

**Watch for:** the policy OID list. Each class usually has its own OID under the regulator's arc, plus the CA's own CPS OID. A missing OID breaks relying-party validation silently.

---

## Step 7. Validators

**CPS:** 6.1.5, 6.1.6 (key sizes, parameter generation and quality checking). **EJBCA:** CA Functions > Validators.

Add an **RSA Key Validator** and an **ECC Key Validator** that reject anything outside 6.1.5 (minimum size, allowed curves, public exponent), and a **Public Key Blacklist** validator if the CPS requires weak-key checks. Attach them to the CAs (CA edit page > Other Data > Validators). For TLS certificates, add a **CAA Validator**.

This is the control that proves "the CA only issues the key sizes in 6.1.5", which certificate profiles alone do not fully enforce.

---

## Step 8. End entity profiles

**CPS:** 3.1 (naming), 3.2 (initial identity validation), 4.1 to 4.3 (application and issuance). **EJBCA:** RA Functions > End Entity Profiles.

One end entity profile per certificate profile is a clean start. In each, set:

- **Subject DN fields:** which are required, which are modifiable, fixed values (for example a fixed C=IN or O), and regex validation where the CPS names a format.
- **Subject Alternative Name fields:** email, DNS name, or none, per 3.1.
- **Default and available certificate profiles and CAs:** lock each EE profile to its one certificate profile and its one CA.
- **Token type:** user generated (PKCS#10 from the subscriber's token) when the CPS says the subscriber generates the key; P12 only where the CPS allows server-side key generation.
- **Key recovery:** off for signing certificates (no escrow of signing keys is a near-universal CPS rule).
- **Max number of failed login attempts**, **password required**, and **approvals** that match the RA process in 3.2 and 4.2.

**Watch for:** the CPS says "Common Name is the subscriber's legal name" or "no anonymous certificates". Make the field required and not modifiable by the subscriber.

---

## Step 9. Publishers and services

**CPS:** 2.1 (repositories), 2.2 (publication of certification information), 2.3 (time or frequency of publication). **EJBCA:** CA Functions > Publishers, System Functions > Services.

1. Create a publisher for each repository the CPS names: LDAP directory, a file or HTTP location for CRLs and CA certificates, or a custom publisher.
2. Attach publishers to the **CAs** (for CRLs and CA certificates) and to the **certificate profiles** (for end entity certificates, only if the CPS says certificates are published).
3. Add a **Publisher Queue Process** service so failed publications retry.
4. Add a **Certificate Expiration Check** service if the CPS promises renewal notices.

**Watch for:** the CPS publication frequency is a promise. If a publisher fails silently, you break it. Monitor the publisher queue.

---

## Step 10. OCSP responder

**CPS:** 4.9.9, 4.9.10 (online revocation checking), 4.10 (status services), 7.3 (OCSP profile). **EJBCA:** System Functions > Internal Key Bindings > OcspKeyBinding.

1. Create an OCSP signer certificate profile (step 6 table) and a crypto token or key for the responder.
2. Create an **OCSP key binding** per issuing CA, issue its certificate from that CA, and activate it. This gives you a delegated responder instead of signing OCSP with the CA key.
3. Set response validity ("until next update", "max age") to match 4.9.9 and the CRL interval, decide on nonce support, and decide how to answer for unknown serials.
4. Make sure the URL in the certificates (step 5) reaches the responder.

**Lab:** the responder built into the CA instance is enough. **Production:** a separate validation authority node, often outside the CA network zone.

---

## Step 11. Roles, approvals and administrator access

**CPS:** 5.2 (procedural controls: trusted roles, number of persons per task, separation of duties), 6.2.2 (m-of-n). **EJBCA:** System Functions > Roles and Access Rules, System Functions > Approval Profiles.

1. Issue administrator certificates from a separate **management CA**, never from the production hierarchy.
2. Create a role for each trusted role in 5.2.1. Typical mapping:

| CPS trusted role | EJBCA role |
|---|---|
| CA Administrator | CA Administrators (manage CAs, profiles, tokens) |
| CA Officer / RA Officer | RA Administrators (approve, issue, revoke end entities) |
| Audit Administrator | Supervisors / Auditor (read-only plus audit log) |
| System Administrator | No EJBCA role, or a narrow one; OS, DB and network only |

3. Create **approval profiles** for actions the CPS says need two or more people (CA activation, revocation, issuance of certain classes) and attach them to the CA or the certificate profile.
4. Remove the initial superadmin access and any public access rules once the roles work.

**Watch for:** separation-of-duty rules such as "an officer cannot also be an auditor". Check that no single administrator certificate is a member of conflicting roles.

---

## Step 12. Audit logging and time

**CPS:** 5.4 (audit logging: events, review frequency, retention, protection), 5.5 (records archival), 6.8 (time-stamping and time source).

1. EJBCA writes a security events audit log to its database (Supervision Functions > View Log). Configure the **integrity protected** audit device if the CPS requires tamper-evidence.
2. Forward application and audit logs to a central log system (syslog or SIEM) so review (5.4.2) happens outside the CA.
3. Set database and log retention to the CPS archive period (5.5.2). This is usually years after certificate expiry.
4. Synchronise every node with the time source named in the CPS.
5. Write down how a weekly or monthly log review is done and by whom.

**Watch for:** "If the audit system fails, CA operations stop" is a common CPS clause. That needs monitoring and an alert, not only a setting.

---

## Step 13. Enrolment protocols and RA interfaces

**CPS:** 3.2, 4.1 to 4.3 (application, processing, issuance), 4.4 (acceptance). **EJBCA:** System Configuration > Protocol Configuration.

Turn on only the protocols your CPS describes (RA Web, REST, SCEP, CMP, EST, ACME, web services) and turn the rest off. For each one in use, decide how the RA or application authenticates, which end entity profiles it may use, and whether issuance needs approval.

---

## Step 14. Backup and disaster recovery

**CPS:** 5.1.8 (off-site backup), 5.7 (compromise and disaster recovery), 6.2.4 (CA key backup).

- Back up the database and the EJBCA configuration on the schedule the CPS states.
- Back up CA keys only the way the CPS allows: under multi-person control, encrypted, a limited number of copies (HSM backup or cloning in production).
- Export profiles as code: `bin/ejbca.sh ca exportprofiles -d <dir>` (Community) or ConfigDump (Enterprise). Keep them under version control.
- **Test a restore.** A backup that has never been restored is an assumption, not a control.

---

## Step 15. Test and sign off against the mapping sheet

**CPS:** 8 (compliance audit) and every row of the mapping sheet.

1. **Issue one certificate per profile** and inspect it: `scripts/inspect-cert.sh cert.pem`. Compare every field with the mapping sheet row.
2. **Lint** the certificates and CRLs with a linter such as pkilint or zlint.
3. **Path validation:** `openssl verify -CAfile root.pem -untrusted chain.pem cert.pem`.
4. **Revocation:** revoke a test certificate, confirm it appears in the next CRL and that OCSP answers `revoked` (pki-lab lab 03).
5. **Negative tests:** try a key size the CPS forbids, a DN that breaks the naming rules, an administrator acting outside their role. Each must fail.
6. **Mark each row** of the mapping sheet as tested, with the evidence (file name, screenshot, log line).
7. Keep the sheet, the certificates, the test output and the ceremony log together. That pack answers most compliance audit questions.

---

## Appendix A. CPS section to EJBCA quick map

| CPS section | Topic | EJBCA area | Step |
|---|---|---|---|
| 1.3.1 | CA hierarchy | CA structure, Signed By | 3, 4 |
| 1.4 | Certificate usage | Certificate profiles (KU, EKU) | 6 |
| 2.1 to 2.3 | Repositories, publication | Publishers, CDP/AIA URLs | 5, 9 |
| 3.1 | Naming | End entity profiles, CA subject DN | 4, 8 |
| 3.2 | Initial identity validation | End entity profiles, approvals, RA | 8, 11, 13 |
| 4.1 to 4.4 | Application, issuance, acceptance | Protocols, RA Web, approvals | 13 |
| 4.6 to 4.8 | Renewal, re-key, modification | End entity profiles, CA renewal | 8 |
| 4.9 | Revocation and suspension | CA CRL settings, services, OCSP | 5, 10 |
| 4.10 | Status services | OCSP key bindings | 10 |
| 4.12 | Key escrow and recovery | Key recovery setting | 8 |
| 5.2 | Trusted roles | Roles, approval profiles | 11 |
| 5.4, 5.5 | Audit logs, archival | Audit log device, retention | 12 |
| 5.6 | Key changeover | CA validity, renewal plan | 2, 4 |
| 5.7 | Compromise and DR | Backup, restore | 14 |
| 6.1 | Key generation, sizes | Crypto tokens, validators | 1, 7 |
| 6.2 | Private key protection | Crypto token type, activation | 1 |
| 6.3.2 | Validity periods | Certificate profiles | 2, 6 |
| 6.8 | Time-stamping / time source | NTP, TSA if offered | 12 |
| 7.1 | Certificate profile | Certificate profiles | 2, 6 |
| 7.2 | CRL profile | CA CRL settings | 5 |
| 7.3 | OCSP profile | OCSP key bindings | 10 |
| 8 | Compliance audit | Test pack | 15 |

## Appendix B. Common traps

- Configuring while reading the CPS, then discovering a conflict three steps later. Build the sheet first.
- Editing the built-in profiles instead of cloning them.
- One crypto token shared by two CAs.
- CRL Issue Interval and CRL Expire Period swapped.
- No CRL Updater service, so CRLs go stale over a weekend.
- Policy OIDs typed by hand with a missing digit. Copy them from the CPS and check the issued certificate.
- Auto-activation left on in production.
- Superadmin access left in place after roles are set up.
- Backups never restored.

## Sources

- RFC 3647, Certificate Policy and Certification Practices Framework: <https://www.rfc-editor.org/rfc/rfc3647>
- RFC 5280, X.509 certificate and CRL profile: <https://www.rfc-editor.org/rfc/rfc5280>
- RFC 6960, OCSP: <https://www.rfc-editor.org/rfc/rfc6960>
- Keyfactor EJBCA documentation and how-to guides: <https://docs.keyfactor.com/>

*Lab material, written for learning. It is not legal or compliance advice, and every CA must follow its own approved CPS and its regulator.*
