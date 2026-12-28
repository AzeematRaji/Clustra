#!/usr/bin/env bash
# Creates throwaway TLS files and logins for local testing. Never use the output
# on the VM: the real certificate and passwords come from the secret store.
set -euo pipefail

cd "$(dirname "$0")"
mkdir -p secrets
cd secrets

if [ -e tls.key ]; then
  echo "docker/nginx/secrets already has files. Delete them first to start again." >&2
  exit 1
fi

openssl req -x509 -newkey rsa:2048 -nodes -days 30 -subj "/CN=clustra local test CA" \
  -keyout ca.key -out ca.crt 2>/dev/null
openssl req -newkey rsa:2048 -nodes -subj "/CN=localhost" \
  -keyout tls.key -out tls.csr 2>/dev/null
printf 'subjectAltName=DNS:localhost,IP:127.0.0.1\nextendedKeyUsage=serverAuth\n' > san.ext
openssl x509 -req -in tls.csr -CA ca.crt -CAkey ca.key -CAcreateserial -days 30 \
  -extfile san.ext -out tls.crt 2>/dev/null
rm -f tls.csr san.ext ca.srl

: > htpasswd
: > passwords.txt
for user in region-1 region-2; do
  password=$(openssl rand -hex 24)
  echo "$user:$(printf '%s' "$password" | openssl passwd -apr1 -stdin)" >> htpasswd
  echo "$user:$password" >> passwords.txt
done

# nginx reads the key as root, but checks passwords as an unprivileged user.
chmod 600 ca.key tls.key passwords.txt
chmod 644 htpasswd

echo "Created docker/nginx/secrets. Logins are in passwords.txt."
