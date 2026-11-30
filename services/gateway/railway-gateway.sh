#!/bin/sh
# Gateway start (Railway): checks the API key and the web password, then runs
# Caddy. No deploy-form value stops the deploy: a missing or unusable secret
# locks that door with a random value nobody knows instead of opening it.
set -u

log() { echo "[railway-gateway] $*"; }
warn() { echo "[railway-gateway] WARNING: $*" >&2; }
random() { od -An -N32 -tx1 /dev/urandom | tr -d ' \n'; }

port="${PORT:-8080}"
case "$port" in
'' | *[!0-9]*) warn "PORT='$port' is not a port number; using 8080"; port=8080 ;;
esac

key=${OPENSET_API_KEY:-}
case "$key" in
*[!A-Za-z0-9._~+/=-]*) bad="has characters other than A-Z a-z 0-9 . _ ~ + / = -" ;;
*) if [ "${#key}" -lt 24 ] || [ "${#key}" -gt 256 ]; then bad="is empty, shorter than 24 or longer than 256 characters"; else bad=""; fi ;;
esac
if [ -n "$bad" ]; then
	warn "OPENSET_API_KEY $bad. The API is LOCKED with a random key nobody knows."
	warn "Set OPENSET_API_KEY (24-256 characters: A-Z a-z 0-9 . _ ~ + / = -) on the Gateway service and redeploy it."
	key=$(random)
fi

user=${WEB_USER:-}
case "$user" in
'' | *[!A-Za-z0-9._-]*) warn "WEB_USER='$user' is empty or has characters other than A-Z a-z 0-9 . _ -; using 'admin'"; user=admin ;;
esac

pw=${WEB_PASSWORD:-}
if [ "${#pw}" -lt 12 ] || [ "${#pw}" -gt 128 ]; then
	warn "WEB_PASSWORD is empty, shorter than 12 or longer than 128 characters."
	warn "The chat page is LOCKED with a random password nobody knows. Set WEB_PASSWORD on the Gateway service and redeploy it."
	pw=$(random)
fi
hash=$(caddy hash-password --plaintext "$pw") || { warn "could not hash the password; locking the chat page"; hash=$(caddy hash-password --plaintext "$(random)"); }

upstream=${OPENSET_UPSTREAM:-}
[ -n "$upstream" ] || { warn "OPENSET_UPSTREAM is empty; using engine.railway.internal:8080"; upstream=engine.railway.internal:8080; }

PORT=$port OPENSET_API_KEY=$key WEB_USER=$user WEB_PASSWORD_HASH=$hash OPENSET_UPSTREAM=$upstream
export PORT OPENSET_API_KEY WEB_USER WEB_PASSWORD_HASH OPENSET_UPSTREAM
unset WEB_PASSWORD pw

log "API key and web login on; engine at $OPENSET_UPSTREAM; port $PORT"
exec caddy run --config /etc/caddy/Caddyfile --adapter caddyfile
