#!/bin/bash
# One-time: creates a self-signed code-signing identity in the login keychain.
# Signing every build with the same certificate keeps the Accessibility permission across rebuilds
# (with ad-hoc signing macOS ties the permission to the exact binary hash).
set -euo pipefail
NAME="WordBar Local Signing"
KEYCHAIN="$HOME/Library/Keychains/login.keychain-db"

if security find-identity -v -p codesigning | grep -q "$NAME"; then
    echo "\"$NAME\" already exists"
    exit 0
fi

TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
cat > "$TMP/cfg" <<CFG
[req]
distinguished_name = dn
x509_extensions = ext
prompt = no
[dn]
CN = $NAME
[ext]
keyUsage = critical, digitalSignature
extendedKeyUsage = critical, codeSigning
basicConstraints = critical, CA:false
CFG

# /usr/bin/openssl is LibreSSL: its .p12 format is one `security import` accepts
/usr/bin/openssl req -x509 -newkey rsa:2048 -nodes -days 3650 -config "$TMP/cfg" \
    -keyout "$TMP/key.pem" -out "$TMP/cert.pem" 2>/dev/null
/usr/bin/openssl pkcs12 -export -inkey "$TMP/key.pem" -in "$TMP/cert.pem" \
    -name "$NAME" -passout pass:wordbar -out "$TMP/id.p12"
security import "$TMP/id.p12" -k "$KEYCHAIN" -P wordbar -T /usr/bin/codesign
echo "macOS will ask for your password to trust the certificate for code signing"
security add-trusted-cert -r trustRoot -p codeSign -k "$KEYCHAIN" "$TMP/cert.pem"
echo "Done. Run ./build.sh --install, then grant Accessibility once more — it will stick from now on."
