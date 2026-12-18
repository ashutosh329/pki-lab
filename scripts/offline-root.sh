#!/usr/bin/env bash
# offline-root.sh: a lab "offline root" run with OpenSSL, outside EJBCA.
# It plays the part of the national / top-level root that signs a licensed CA's CSR.
#
#   offline-root.sh init <dir>                       create root key + self-signed cert
#   offline-root.sh sign <dir> <ca.csr> <out.pem>    sign a subordinate CA CSR (pathLen 1)
#   offline-root.sh crl  <dir>                       issue the root's CRL
#
# LAB ONLY: the key is a file. In production it lives in an HSM and is used only in a key ceremony.
set -euo pipefail

cmd=${1:-}; dir=${2:-}
[[ -n "$cmd" && -n "$dir" ]] || { sed -n '2,10p' "$0"; exit 1; }

ROOT_CN=${ROOT_CN:-"Lab Root CA 2026"}
ROOT_O=${ROOT_O:-"pki-lab"}
ROOT_C=${ROOT_C:-"IN"}
CDP_URL=${CDP_URL:-"http://pki.lab/crl/labroot.crl"}
AIA_URL=${AIA_URL:-"http://pki.lab/certs/labroot.cer"}
CA_DAYS=${CA_DAYS:-3650}

write_conf() {
cat > "$dir/openssl.cnf" <<CNF
[ ca ]
default_ca = root
[ root ]
dir              = $dir
database         = \$dir/index.txt
serial           = \$dir/serial
crlnumber        = \$dir/crlnumber
new_certs_dir    = \$dir/newcerts
certificate      = \$dir/root.pem
private_key      = \$dir/private/root.key
default_md       = sha256
default_crl_days = 365
policy           = policy_any
copy_extensions  = none
unique_subject   = no
[ policy_any ]
countryName            = optional
organizationName       = supplied
organizationalUnitName = optional
commonName             = supplied
[ req ]
distinguished_name = dn
prompt             = no
[ dn ]
C  = $ROOT_C
O  = $ROOT_O
CN = $ROOT_CN
[ v3_root ]
basicConstraints       = critical, CA:true, pathlen:2
keyUsage               = critical, keyCertSign, cRLSign
subjectKeyIdentifier   = hash
[ v3_licensed_ca ]
basicConstraints       = critical, CA:true, pathlen:1
keyUsage               = critical, keyCertSign, cRLSign
subjectKeyIdentifier   = hash
authorityKeyIdentifier = keyid:always
certificatePolicies    = 2.5.29.32.0
crlDistributionPoints  = URI:$CDP_URL
authorityInfoAccess    = caIssuers;URI:$AIA_URL
CNF
}

case "$cmd" in
  init)
    [[ -e "$dir/root.pem" ]] && { echo "root already exists in $dir" >&2; exit 1; }
    mkdir -p "$dir/private" "$dir/newcerts"; chmod 700 "$dir/private"
    : > "$dir/index.txt"; echo 1000 > "$dir/crlnumber"
    openssl rand -hex 16 > "$dir/serial"
    write_conf
    openssl genpkey -algorithm RSA -pkeyopt rsa_keygen_bits:4096 -out "$dir/private/root.key"
    chmod 400 "$dir/private/root.key"
    openssl req -config "$dir/openssl.cnf" -new -x509 -sha256 -days 7300 \
      -key "$dir/private/root.key" -extensions v3_root -out "$dir/root.pem"
    echo "Root created: $dir/root.pem"
    openssl x509 -in "$dir/root.pem" -noout -fingerprint -sha256
    ;;
  sign)
    csr=${3:?csr}; out=${4:?out}
    echo "CSR to be signed:"; openssl req -in "$csr" -noout -subject -verify
    openssl ca -batch -config "$dir/openssl.cnf" -extensions v3_licensed_ca \
      -days "$CA_DAYS" -notext -in "$csr" -out "$out"
    echo "Signed: $out"
    openssl verify -CAfile "$dir/root.pem" "$out"
    ;;
  crl)
    openssl ca -config "$dir/openssl.cnf" -gencrl -out "$dir/labroot.crl.pem"
    openssl crl -in "$dir/labroot.crl.pem" -outform DER -out "$dir/labroot.crl"
    echo "CRL: $dir/labroot.crl"
    ;;
  *) sed -n '2,10p' "$0"; exit 1 ;;
esac
