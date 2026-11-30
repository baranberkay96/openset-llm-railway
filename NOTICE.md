# Notice

This package is a community Railway template. It is not affiliated with or endorsed by Open Set Labs or PrismML.

## Upstream software (not copied into this repository)

- openset-llm, Copyright (c) Open Set Labs, MIT License: https://github.com/opensetlabs/openset-llm. Used unchanged as the container image `ghcr.io/opensetlabs/openset-llm:v0.3.5` (digest pinned in `services/engine/Dockerfile`). Checked against upstream `Dockerfile`, `docker-compose.yml`, `docker/entrypoint.sh`, `install.sh` and `serve` at tag v0.3.5 on 2026-11-30.
- Model weights are downloaded at run time from Hugging Face by upstream's installer and are not redistributed here: `prism-ml/Ternary-Bonsai-2-27B-gguf` (Apache-2.0, derived from Qwen3.8-27B) and the MTP draft head from `unsloth/Qwen3.8-27B-GGUF`. Check the model cards for their terms.
- Caddy, Apache-2.0: official image `caddy:2.11.9-alpine`.

## Written for this template

`services/engine/railway-entrypoint.sh`, `services/gateway/*` and the documentation were written for this template. The gateway design is reused from our own Ollama API template.
