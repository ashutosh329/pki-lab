#!/usr/bin/env bash
# Fallback only: use when your EJBCA is not running. Makes a throwaway lab CA, an admin
# client cert, a second (unauthorized) client cert and the SignServer TLS cert, then lays
# out ./secrets the way the container expects. Preferred path: issue these from EJBCA.
# Usage: TLS_KEYSTORE_PASSWORD=... ./make-certs-openssl.sh
set -euo pipefail
: "${TLS_KEYSTORE_PASSWORD:?set TLS_KEYSTORE_PASSWORD (same value as in .env)}"
cd "$(dirname "$0")"; mkdir -p out secrets/tls/cas secrets/tls/ks; cd out
openssl req -x509 -newkey rsa:3072 -nodes -days 365 -subj "/O=pki-lab/CN=Lab Admin CA" \
  -addext "basicConstraints=critical,CA:true,pathlen:0" -addext "keyUsage=critical,keyCertSign,cRLSign" \
  -keyout ca.key -out ca.pem 2>/dev/null
issue() {  # name subject extensions
  openssl req -newkey rsa:2048 -nodes -subj "$2" -keyout "$1.key" -out "$1.csr" 2>/dev/null
  printf "$3" > "$1.ext"
  openssl x509 -req -in "$1.csr" -CA ca.pem -CAkey ca.key -CAcreateserial -days 365 -extfile "$1.ext" -out "$1.pem" 2>/dev/null
}
issue admin  "/O=pki-lab/CN=SignServer Admin 1" "extendedKeyUsage=clientAuth\nkeyUsage=critical,digitalSignature\n"
issue other  "/O=pki-lab/CN=Not An Admin"       "extendedKeyUsage=clientAuth\nkeyUsage=critical,digitalSignature\n"
issue server "/O=pki-lab/CN=signserver.lab"     "extendedKeyUsage=serverAuth\nkeyUsage=critical,digitalSignature,keyEncipherment\nsubjectAltName=DNS:signserver.lab,DNS:localhost\n"
read -rsp "Password for the browser .p12 files: " P12; echo
openssl pkcs12 -export -inkey admin.key -in admin.pem -name "SignServer Admin 1" -out admin.p12 -passout "pass:$P12"
openssl pkcs12 -export -inkey other.key -in other.pem -name "Not An Admin" -out other.p12 -passout "pass:$P12"
openssl pkcs12 -export -inkey server.key -in server.pem -certfile ca.pem -name server \
  -out ../secrets/tls/ks/server.p12 -passout "pass:$TLS_KEYSTORE_PASSWORD"
cp ca.pem ../secrets/tls/cas/ManagementCA.crt
chmod -R a+r ../secrets
echo "Done. Import out/admin.p12 into your browser. Trust out/ca.pem to avoid the TLS warning."
