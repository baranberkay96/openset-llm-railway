#!/bin/bash
# openset-llm on Railway.
#
# 1. Checks memory: the engine needs about 8 GB. Below that it explains why in
#    the log (Trial/Free plans) instead of failing later with an OOM kill.
# 2. Sizes the thread pool from the service's CPU quota, capped at 8
#    (OPENSET_THREADS overrides). The upstream default is nproc, which on
#    Railway is the host's core count, far more than the CPU time granted.
# 3. Downloads the model from Hugging Face when it is missing, then serves the
#    OpenAI-compatible API and the chat page on PORT (private network).
# No deploy-form value stops the deploy: bad numbers fall back to defaults.
set -uo pipefail

HOME_DIR=${OPENSET_LLM_HOME:-/opt/openset-llm}
APP=$HOME_DIR/app
AUTO_THREAD_CAP=8
DEFAULT_CTX=8192
MIN_MEM_KB=7600000

log() { echo "[railway] $*"; }
warn() { echo "[railway] WARNING: $*" >&2; }

num_or_default() { # name value default min max
	local name=$1 v=$2 def=$3 min=$4 max=$5
	if [[ -z "$v" ]]; then echo "$def"; return; fi
	if [[ "$v" =~ ^[0-9]+$ ]] && (( 10#$v >= min && 10#$v <= max )); then echo $((10#$v)); return; fi
	warn "$name='$v' is not a number between $min and $max; using ${def:-the automatic value}" >&2
	echo "$def"
}

cgroup_cpu_limit() {
	local quota period
	if [[ -r /sys/fs/cgroup/cpu.max ]]; then
		read -r quota period < /sys/fs/cgroup/cpu.max
		if [[ "$quota" =~ ^[0-9]+$ && "$period" =~ ^[0-9]+$ ]] && (( period > 0 )); then
			local n=$(( quota / period )); (( n < 1 )) && n=1; echo "$n"; return
		fi
	fi
	return 0
}

# The cgroup limit is the real one on Railway; /proc/meminfo's MemTotal there
# is a smaller virtual figure. Fall back to MemTotal only without a limit.
mem_kb=$(awk '/^MemTotal:/ {print $2}' /proc/meminfo)
if [[ -r /sys/fs/cgroup/memory.max ]]; then
	lim=$(cat /sys/fs/cgroup/memory.max)
	[[ "$lim" =~ ^[0-9]+$ ]] && mem_kb=$(( lim / 1024 ))
fi
export OPENSET_MEM_KB=$mem_kb
log "memory available to this service: $(( mem_kb / 1024 )) MiB (MemTotal $(awk '/^MemTotal:/ {print int($2/1024)}' /proc/meminfo) MiB, cgroup memory.max $(cat /sys/fs/cgroup/memory.max 2>/dev/null || echo n/a))"
if (( mem_kb < MIN_MEM_KB )); then
	warn "openset-llm needs about 8 GB of RAM for its 27B model; this service has $(( mem_kb / 1024 )) MiB."
	warn "Railway's Trial (1 GB) and Free (0.5 GB) plans cannot run it. Use the Hobby or Pro plan,"
	warn "and make sure the service's memory limit is at least 8 GB."
	exit 1
fi

threads=$(num_or_default OPENSET_THREADS "${OPENSET_THREADS:-}" "" 1 64)
if [[ -z "$threads" ]]; then
	q=$(cgroup_cpu_limit)
	if [[ -n "$q" ]]; then threads=$q; src="cgroup CPU quota $q"; else threads=$(nproc); src="nproc $threads (no quota visible)"; fi
	if (( threads > AUTO_THREAD_CAP )); then threads=$AUTO_THREAD_CAP; src="$src, capped at $AUTO_THREAD_CAP"; fi
else
	src="OPENSET_THREADS"
fi
ctx=$(num_or_default OPENSET_CTX "${OPENSET_CTX:-}" "$DEFAULT_CTX" 1024 131072)
multi=$(num_or_default OPENSET_PARALLEL "${OPENSET_PARALLEL:-}" 1 1 8)
port=$(num_or_default PORT "${PORT:-}" 8080 1 65535)

if [[ ! -f "$HOME_DIR/models/model.gguf" ]]; then
	log "downloading and preparing the model from Hugging Face (about 7.3 GB, first start of this deployment)"
	for attempt in 1 2 3; do
		if "$APP/install.sh" --model-only; then break; fi
		warn "model download attempt $attempt failed"
		(( attempt == 3 )) && { warn "giving up; Railway restarts the service and it tries again"; exit 1; }
		sleep $(( attempt * 15 ))
	done
fi

args=(--host 0.0.0.0 --port "$port" --threads "$threads" --ctx "$ctx")
(( multi > 1 )) && args+=(--multi "$multi")
log "serving on port $port: $threads threads ($src), context $ctx, parallel streams $multi"
exec "$APP/serve" "${args[@]}"
