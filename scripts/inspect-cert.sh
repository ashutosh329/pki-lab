#!/usr/bin/env bash
# inspect-cert.sh: one-screen summary of an X.509 certificate (PEM or DER).
# Usage: inspect-cert.sh cert.pem|cert.der|cert.crt
set -euo pipefail

if [[ $# -ne 1 || ! -f "$1" ]]; then
  echo "usage: $0 <certificate file>" >&2
  exit 1
fi

form=PEM
grep -q -- "-----BEGIN CERTIFICATE-----" "$1" || form=DER

x() { openssl x509 -inform "$form" -in "$1" "${@:2}"; }

echo "Subject : $(x "$1" -noout -subject -nameopt RFC2253 | sed 's/^subject=//')"
echo "Issuer  : $(x "$1" -noout -issuer  -nameopt RFC2253 | sed 's/^issuer=//')"
echo "Serial  : $(x "$1" -noout -serial | cut -d= -f2)"
echo "Valid   : $(x "$1" -noout -startdate | cut -d= -f2)  ->  $(x "$1" -noout -enddate | cut -d= -f2)"

text=$(x "$1" -noout -text)
echo "Key     : $(grep -m1 'Public Key Algorithm' <<<"$text" | sed 's/.*: //') $(grep -m1 -oE '\([0-9]+ bit\)|ASN1 OID: [^ ]+' <<<"$text" || true)"
echo "Sig alg : $(grep -m1 'Signature Algorithm' <<<"$text" | sed 's/.*: //')"
echo "SHA-256 : $(x "$1" -noout -fingerprint -sha256 | cut -d= -f2)"

show() {  # print the line(s) after an extension header
  local name=$1
  local val
  val=$(awk -v n="$name" 'index($0,n){f=1;next} f&&/^ {16,}/{gsub(/^ +/,"");print;next} f{exit}' <<<"$text" | paste -sd' ' -)
  [[ -n "$val" ]] && printf '%-8s: %s\n' "$2" "$val"
  return 0
}
show "X509v3 Basic Constraints"        "BC"
show "X509v3 Key Usage"                "KU"
show "X509v3 Extended Key Usage"       "EKU"
show "X509v3 Subject Alternative Name" "SAN"
show "X509v3 CRL Distribution Points"  "CDP"
show "Authority Information Access"    "AIA"
show "X509v3 Certificate Policies"     "Policy"
