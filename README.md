# pki-lab

Hands-on, reproducible PKI labs: building and running certificate authorities with **EJBCA**, signing services with **SignServer**, plus **OpenSSL**, ACME and post-quantum algorithms. Every lab runs on a laptop with Docker and can be rebuilt from this repo.

I work in CA operations as a PKI professional. This repo rebuilds the way a licensed CA runs, from an offline root to end-entity certificates, using lab keys and lab names only.

## Labs

| # | Lab | What it shows | Status |
|---|-----|---------------|--------|
| 00 | [Orientation](labs/00-orientation/) | EJBCA concepts mapped to day-to-day CA operations | 🚧 |
| 01 | [EJBCA in Docker](labs/01-ejbca-docker/) | EJBCA Community + MariaDB, locked down to client-cert admin access | 🚧 |
| 02 | [Three-tier hierarchy](labs/02-three-tier-hierarchy/) | Offline root → licensed CA (external CSR signing) → sub-CA → end entities, with roles and a ceremony log | 📅 |
| 03 | [Revocation](labs/03-revocation/) | CRL and OCSP, proven with OpenSSL | 📅 |
| 04 | HSM and key ceremony | PKCS#11 crypto token with SoftHSM, scripted ceremony (needs Community 9.3.x or the Enterprise trial: Community 9.6+ dropped HSM tokens) | 📅 |
| 05 | Automation | ACME (certbot), EST and REST API enrolment | 📅 |
| 06 | Kubernetes | Helm deploy, cert-manager, ConfigDump as code | 📅 |
| 07 | Post-quantum | ML-DSA and hybrid CA chain, migration runbook | 📅 |
| 08 | [SignServer, production style](labs/08-signserver/) | Oracle schema, named admin certs only, own TLS cert, audit log, restart-safe | 🚧 |
| 09 | Timestamp Authority | RFC 3161 TSA with a certificate from the Lab Sub CA, verified with `openssl ts` | 📅 |
| 10 | PDF document signing | Document-signer certificate from EJBCA, PDF Signer with timestamps | 📅 |
| 11 | Code and pipeline signing | CMS and OpenPGP signing, signing in GitHub Actions | 📅 |

Status: ✅ done · 🚧 in progress · 📅 planned

## Tools

- [`scripts/inspect-cert.sh`](scripts/inspect-cert.sh): one-screen summary of any certificate (subject, issuer, validity, key, EKU, CDP, AIA).
- [`scripts/offline-root.sh`](scripts/offline-root.sh): a lab offline root in OpenSSL that signs a subordinate CA's CSR and issues its CRL.

## Rules for this repo

- Lab keys only. No production data, no real organisation names, nothing from any employer.
- Private keys and keystores are git-ignored. Never force-add them.
- Every lab has a README written from [the lab template](templates/LAB_TEMPLATE.md): goal, steps, proof it worked, what broke.
- Progress is logged in [LOG.md](LOG.md).

## Requirements

Linux, macOS or WSL2 · Docker with Compose · `openssl` 3.x · `curl` · `jq`
