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
RUN bash -n /usr/local/bin/railway-entrypoint.sh

ENV PORT=8080
EXPOSE 8080
ENTRYPOINT ["/usr/local/bin/railway-entrypoint.sh"]
CMD []
