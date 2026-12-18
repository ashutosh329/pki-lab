# Lab 02: Three-tier hierarchy, run the way a licensed CA runs it

**Goal:** build a national-style three-tier PKI and operate it like a professional CA: an offline root run by a separate authority, a licensed CA whose key is certified by that root through a CSR, an online sub-CA, and end-entity certificates.
**Time:** 4 to 6 sessions.
**Based on:** [Create your first Root CA](https://docs.keyfactor.com/how-to/latest/create-your-first-root-ca-using-ejbca), [Create a PKI hierarchy](https://docs.keyfactor.com/how-to/latest/create-a-pki-hierarchy-in-ejbca), [Issue TLS server certificates](https://docs.keyfactor.com/how-to/latest/issue-tls-server-certificates-with-ejbca)

## The model

In many national PKIs the root is not run by the CA that issues to users. A controller or government body runs the root, and each licensed CA sends it a CSR and gets back a certificate. This lab copies that split on purpose:

```
Tier 1  Lab Root CA 2026     offline, OpenSSL (scripts/offline-root.sh)   RSA-4096  20 y  pathLen 2
          │  CSR out, certificate back (the "external CA" workflow)
Tier 2  Lab CA 2026          EJBCA, signed by external CA                 RSA-4096  10 y  pathLen 1
          │
Tier 3  Lab Sub CA 2026      EJBCA, signed by Lab CA                      RSA-4096   5 y  pathLen 0
          │
End     signer.lab (person)  digitalSignature + nonRepudiation           RSA-2048   2 y
        web1.lab (server)    serverAuth                                  EC P-256   1 y
```

Names are lab names. Nothing here belongs to a real CA.

## Roles you play

| Role | Tier | What you do |
|---|---|---|
| Root authority | 1 | Run `offline-root.sh` on a separate machine or folder; sign the Lab CA CSR in a recorded mini-ceremony |
| CA administrator | 2 and 3 | Create crypto tokens, profiles and CAs in EJBCA |
| RA officer | End | Approve and issue end-entity certificates (separate EJBCA role) |
| Auditor | All | Read-only role; reviews the audit log at the end of the lab |

## Steps

**A. Tier 1: offline root**
1. `../../scripts/offline-root.sh init ./root-authority` (run it outside the repo or in `out/`, which is git-ignored).
2. Record the root's SHA-256 fingerprint in `ceremony-log.md`, as you would in a real ceremony record.
3. `../../scripts/offline-root.sh crl ./root-authority`

**B. Tier 2: Lab CA in EJBCA, signed by the external root**
1. Create a crypto token `LabCA-token` with a 4096-bit signing key.
2. Certificate profile `LAB-CA`: clone SUBCA, pathLen 1, validity 10 years, KU keyCertSign + cRLSign.
3. Create CA `Lab CA 2026` with **Signed By: External CA**. EJBCA produces a CSR. Download it.
4. Sign it: `../../scripts/offline-root.sh sign ./root-authority labca.csr labca.pem`
5. In EJBCA, import `labca.pem` (and the root) to activate the CA. Check status is Active.

**C. Tier 3: Lab Sub CA**
1. Profile `LAB-SUBCA`: pathLen 0, validity 5 years, CDP and OCSP URLs filled in.
2. Create CA `Lab Sub CA 2026`, Signed By: `Lab CA 2026`.

**D. End entities**
1. Profile `LAB-SIGNER`: KU digitalSignature + nonRepudiation, EKU emailProtection or document signing, validity 2 years.
2. Profile `LAB-TLS-SERVER`: KU digitalSignature, EKU serverAuth, SAN required, validity 1 year.
3. End entity profiles restricting DN fields (for example O must be `pki-lab`) and DNS names to `*.lab`.
4. As the RA officer role, issue `signer.lab` and `web1.lab`.

**E. Roles and audit**
1. Create the RA officer and Auditor roles (see [Create roles in EJBCA](https://docs.keyfactor.com/how-to/latest/create-roles-in-ejbca)).
2. As Auditor, export the audit log entries for the CA creation and issuance. Note what a real auditor would ask for.

## Proof it works

```
for c in root.pem labca.pem subca.pem signer.pem web1.pem; do ../../scripts/inspect-cert.sh $c; echo; done
openssl verify -CAfile root.pem -untrusted <(cat labca.pem subca.pem) web1.pem
openssl verify -CAfile root.pem -untrusted <(cat labca.pem subca.pem) signer.pem
```

Paste trimmed output here. Commit `ceremony-log.md` and the public certificates; never the keys.

## What broke and how I fixed it

(fill in)

## Real-world notes

(fill in, kept generic: why the root sits with a separate authority, what goes in a key ceremony record, how CA validity must cover the longest end-entity validity, pathLen choices, what changes when keys move to an HSM in lab 04)
