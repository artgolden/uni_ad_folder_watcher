#!/usr/bin/env bash
set -euo pipefail

echo "[entrypoint] starting…"

# Basic sanity checks
: "${SAMBA_SERVER:?Set SAMBA_SERVER}"
: "${SAMBA_SHARE:?Set SAMBA_SHARE}"
: "${SAMBA_MOUNT:?Set SAMBA_MOUNT}"
: "${LOCAL_TARGET:?Set LOCAL_TARGET}"
: "${KRB5_PRINCIPAL:?Set KRB5_PRINCIPAL}"
: "${KRB5_KEYTAB:?Set KRB5_KEYTAB}"

mkdir -p "$SAMBA_MOUNT" "$LOCAL_TARGET"

# One-shot kinit
kinit_with_keytab() {
  echo "[entrypoint] obtaining Kerberos ticket for ${KRB5_PRINCIPAL}…"
  kinit -kt "$KRB5_KEYTAB" "$KRB5_PRINCIPAL"
}

# First ticket
kinit_with_keytab

# Mount Samba share via Kerberos
echo "[entrypoint] mounting //$SAMBA_SERVER/$SAMBA_SHARE -> $SAMBA_MOUNT"
mount -t cifs "//$SAMBA_SERVER/$SAMBA_SHARE" "$SAMBA_MOUNT" \
  -o "sec=krb5,vers=3.0,multiuser,cruid=0"

echo "[entrypoint] mount done."

# Main loop – renew ticket & move files
while true; do
  # Renew ticket; if that fails, get a new one from keytab
  if ! kinit -R >/dev/null 2>&1; then
    kinit_with_keytab
  fi

  /usr/local/bin/move_files.sh || echo "[entrypoint] move_files.sh failed"

  sleep "${LOOP_INTERVAL}"
done