# openset-llm gateway: the only public entry. The engine's server has no
# login, so the API needs the API key and the chat page needs a password.
# The official Caddy image, pinned by tag and digest.
FROM caddy:2.11.9-alpine@sha256:003a97808e781aa9f7e75cc2f43d34d461099031faf5e20faefb9f61126836f0

COPY Caddyfile /etc/caddy/Caddyfile
COPY --chmod=0755 railway-gateway.sh /usr/local/bin/railway-gateway.sh

# Fail the build rather than the deploy on a Caddyfile error.
RUN sh -n /usr/local/bin/railway-gateway.sh \
 && PORT=8080 OPENSET_API_KEY=check-key-check-key-check-key WEB_USER=admin \
    WEB_PASSWORD_HASH="$(caddy hash-password --plaintext check-password)" \
    OPENSET_UPSTREAM=engine.railway.internal:8080 \
    caddy validate --config /etc/caddy/Caddyfile --adapter caddyfile

EXPOSE 8080
ENTRYPOINT ["/usr/local/bin/railway-gateway.sh"]
CMD []
