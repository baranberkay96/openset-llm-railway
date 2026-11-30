# TEMPLATE: openset-llm (27B LLM on CPU, OpenAI API)

Composer spec. `template.json` is the machine-readable copy.

## Services

| Field | Gateway | Engine |
|---|---|---|
| Source | repo `baranberkay96/openset-llm-railway`, root `/services/gateway` | same repo, root `/services/engine` |
| Base | `caddy:2.11.9-alpine@sha256:003a9780…` | `ghcr.io/opensetlabs/openset-llm:v0.3.5@sha256:383e44fc…` (2026-11-30) |
| Public domain | yes, 8080 | none |
| Healthcheck | `/healthz` (no login), 300 s | `/health` on 8080, 1200 s (first start downloads the model) |
| Restart | ALWAYS | ALWAYS |
| Volume | none | none (see design) |

Gateway variables: `OPENSET_API_KEY` (secret 48), `WEB_USER` (admin), `WEB_PASSWORD` (secret 24), `API_BASE_URL`, `OPENSET_UPSTREAM` (`${{Engine.RAILWAY_PRIVATE_DOMAIN}}:8080`), `PORT`.
Engine variables: `OPENSET_THREADS` (empty = quota, max 8), `OPENSET_CTX` (8192), `OPENSET_PARALLEL` (1), `PORT` (8080). No required inputs.

## Design

- Gateway: Bearer / X-Api-Key → proxy; anything else needs HTTP basic auth (chat page; the page's own fetches reuse the browser login). Auth headers stripped before the engine and from the access log. Fail-closed start script: bad key/password → random lock + log (8.29, 8.40).
- Engine: upstream image with our entry script: memory check with a clear message below 7.6 GB (8.31), thread count from cgroup quota capped at 8 (8.15), numbers validated with fallback, model download with retries, then upstream `serve`.
- No volume: upstream needs ~15 GB free disk at peak (base 6.0 + MTP 1.4 + grafted 6.2 GB), above Hobby's 5 GB volume. The model lives on the container disk and is re-downloaded per deployment.

## Improvements over market templates

- No Railway marketplace template existed for openset-llm (2026-11-30). Compared with upstream compose: pinned digest, API key and password gateway (upstream listens with no auth), CPU thread sizing for Railway, healthchecks.

## Resources

| Service | Idle RAM | Typical RAM | CPU |
|---|---|---|---|
| Gateway | ≈25 MB | 20–40 MB | ≈0 |
| Engine | ≈7 GB (model resident) | 7–8 GB | up to 8 vCPU while generating |

Estimated ≈$70–80/month RAM plus CPU per request. Minimum plan: Hobby.

## Verification checklist

- Gateway `/healthz` 200; `/v1/models` without key 401, with key 200.
- `/v1/chat/completions` answers (stream and non-stream); chat page asks for login and answers after it.
- Engine log: memory, threads from quota, model download, serving.
- Short `WEB_PASSWORD` / `OPENSET_API_KEY` → Gateway SUCCESS, locked, warning in log.

## Open questions

- Railway container disk size for the ~15 GB peak (checked in the deploy test).
