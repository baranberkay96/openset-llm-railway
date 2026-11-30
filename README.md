# Deploy and Host openset-llm with Railway

openset-llm runs a 27-billion-parameter language model on ordinary CPUs, with no GPU, in about 8 GB of RAM. This template deploys the engine privately and puts a small gateway in front of it: an OpenAI-compatible API behind an API key, and the built-in chat page behind a password.

## About Hosting openset-llm

openset-llm (Open Set Labs, MIT) is a set of CPU kernels and runtime patches on a llama.cpp fork. It serves PrismML's ternary Bonsai-2-27B build of Qwen3.8-27B (Apache-2.0) through llama-server's OpenAI-compatible API, with speculative decoding and agent-loop prompt resume. The engine has no login of its own, so this template never exposes it: the Gateway service is the only public entry and checks an API key for `/v1` and a browser login for the chat page. On first start the engine downloads the model from Hugging Face (about 7.3 GB) into the container's disk; later restarts of the same deployment reuse it. This is a community template, not affiliated with Open Set Labs.

## Common Use Cases

- A private OpenAI-compatible endpoint for agents, coding tools and scripts without per-token fees
- A self-hosted chat page for a small team, with no data leaving your Railway project
- Batch jobs such as extraction, classification and summarisation on a fixed monthly cost
- Testing apps against a large open model before choosing a hosted provider

## Dependencies for openset-llm Hosting

- About 8 GB of RAM for the engine (Railway Hobby or Pro plan; Trial and Free cannot run it)
- Outbound internet to Hugging Face for the first model download

### Deployment Dependencies

- openset-llm: https://github.com/opensetlabs/openset-llm
- Model card: https://huggingface.co/prism-ml/Ternary-Bonsai-2-27B-gguf
- Caddy: https://caddyserver.com/docs/

### Implementation Details

| Service | What it does | Public |
|---|---|---|
| Gateway | Caddy: API key for `/v1`, browser login for the chat page, streaming proxy | yes |
| Engine | openset-llm v0.3.5 (llama-server) with the 27B model | no (private network) |

First steps:

1. Wait until the Engine is healthy. The first start downloads and prepares the model, which takes a few minutes.
2. Open the Gateway's public URL and log in with `WEB_USER` (default `admin`) and `WEB_PASSWORD` from the Gateway's variables to use the chat page.
3. For API clients, use the base URL `https://{your-domain}/v1`, the key from `OPENSET_API_KEY` and the model name `openset-llm`.

Tuning: `OPENSET_THREADS` (default: the service's CPU quota, at most 8), `OPENSET_CTX` (default 8192 tokens) and `OPENSET_PARALLEL` (requests decoded together, default 1) on the Engine service. Speed depends on the CPU share Railway gives the service; give the Engine 8 vCPU for the best results.

The model is downloaded again for each new deployment of the Engine (a volume large enough for the model and its preparation needs about 15 GB, beyond Hobby's 5 GB volume limit). To upgrade, change the image tag and digest in `services/engine/Dockerfile` of your copy of this repository and redeploy.

### Why Deploy openset-llm on Railway?

Railway runs the engine and its gateway as two services on a private network with one click, so you get a password-protected chat page and an API-key protected OpenAI endpoint without managing servers, TLS or firewalls. You pay for the RAM and CPU the model uses and can scale the CPU up when you need faster replies.
