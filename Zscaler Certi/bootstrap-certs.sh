#!/bin/bash
#
# Setup additional certificates.
#
# Atlas Copco nv. 2019, All rights reserved.
set -e

log() {
  echo "bootstrap-certs.sh - $1"
}
error() {
  echo "ERROR bootstrap-certs.sh - $1" >&2
}
try() {
  "$@" || {
    error "failed command: $*"
    exit 2
  }
}

log "START!"

if [ "$EUID" -ne 0 ]
  then error "This script has to be run as root."
  exit 2
fi

CERT_REMOTE=http://files.air.emea.group.atlascopco.com/resources/ac/certs/
CERT_LOCAL=/usr/local/share/ca-certificates/

log "downloading certificates"
try wget -r -q -np -nH --cut-dirs=3 $CERT_REMOTE -A '*.crt' -P $CERT_LOCAL

log "certificates downloaded"
ls -al $CERT_LOCAL

log "updating certificates"
try update-ca-certificates

ENV_FILE=/etc/environment
ENV_ADD='SSL_CERT_FILE=/etc/ssl/certs/ca-certificates.crt'
if grep -q "SSL_CERT_FILE" "$ENV_FILE"
then

  log "updating SSL_CERT_FILE in $ENV_FILE"
  # Actually we are removing the SSL_CERT_FILE line from /etc/environment
  try sed -i '/SSL_CERT_FILE=.*/Id' "$ENV_FILE"

else
  log "inserting SSL_CERT_FILE in $ENV_FILE"

fi

# Adding SSL_CERT_FILE line to /etc/environment
echo "$ENV_ADD" >> "$ENV_FILE"

ENV_ADD='CURL_CA_BUNDLE=/etc/ssl/certs/ca-certificates.crt
REQUESTS_CA_BUNDLE=/etc/ssl/certs/ca-certificates.crt'
if grep -q "_CA_BUNDLE" "$ENV_FILE"
then

  log "updating cert bundle settings in $ENV_FILE"
  # Actually we are removing the cert bundle settings from /etc/environment
  try sed -i '/.*_CA_BUNDLE=.*/Id' "$ENV_FILE" > tmp

else
  log "inserting cert bundle settings in $ENV_FILE"

fi

# Adding cert bundle settings to /etc/environment
echo "$ENV_ADD" >> "$ENV_FILE"

log "contents of $ENV_FILE"
cat "$ENV_FILE"

log "sourcing $ENV_FILE"
# shellcheck disable=SC1090
source "$ENV_FILE"

log "DONE!"
