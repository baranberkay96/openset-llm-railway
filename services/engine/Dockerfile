# syntax=docker/dockerfile:1
#
# openset-llm engine for Railway (private network only; the Gateway service
# in front of it checks the API key and the web password).
#
# Upstream release image, pinned by tag and digest. The model is not in the
# image: the entry script downloads it from Hugging Face on first start.
# To upgrade, replace the tag and digest together and redeploy.
ARG OPENSET_IMAGE=ghcr.io/opensetlabs/openset-llm:v0.3.5@sha256:383e44fc691ea70a5995fc198e9de91946a4cdc1ac8e41638ff0ac24fa65b42c
FROM ${OPENSET_IMAGE}

COPY --chmod=0755 railway-entrypoint.sh /usr/local/bin/railway-entrypoint.sh
# Railway's runtime reports a small MemTotal (3.7 GB) in /proc/meminfo while
# the real limit is the cgroup's memory.max (up to 8 GB on Hobby). Upstream's
# installer and serve script take the lower of the two, so the installer
# refused to start. Let both read the value our entry script computes from the
# cgroup (OPENSET_MEM_KB); unset, they behave exactly as upstream.
RUN set -eu; cd /opt/openset-llm/app; \
    for f in install.sh serve; do \
      grep -q "awk '/^MemTotal:/ {print \$2}' /proc/meminfo)" "$f"; \
      sed -i "s|=\$(awk '/^MemTotal:/ {print \$2}' /proc/meminfo)|=\${OPENSET_MEM_KB:-\$(awk '/^MemTotal:/ {print \$2}' /proc/meminfo)}|" "$f"; \
      grep -n 'OPENSET_MEM_KB' "$f"; \
    done; \
    bash -n install.sh; bash -n serve; \
    bash -n /usr/local/bin/railway-entrypoint.sh

ENV PORT=8080
EXPOSE 8080
ENTRYPOINT ["/usr/local/bin/railway-entrypoint.sh"]
CMD []
