# Lab 03: Revocation with CRL and OCSP

**Goal:** revoke a certificate in EJBCA and prove that both the CRL and OCSP report it.
**Time:** 2 sessions.

## Steps

1. In the Lab Sub CA, confirm CRL period and the CDP / OCSP URLs in the certificate profile.
2. Issue a test cert `revoke-me.lab`, then revoke it (reason: keyCompromise).
3. Generate a new CRL in Admin Web, CA Structure & CRLs.
4. Run the checks below.

## Proof it works

```
# CRL
curl -s -o subca.crl "<CDP URL from the cert>"
openssl crl -inform DER -in subca.crl -noout -text | grep -A2 "Serial Number"

# OCSP
openssl ocsp -issuer subca.pem -cert revoke-me.pem \
  -url "<OCSP URL from the cert>" -resp_text -noverify | grep -E "Cert Status|Revocation"
```

## What broke and how I fixed it

(fill in)
