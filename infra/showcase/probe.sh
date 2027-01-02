#!/usr/bin/env bash
# Report public status codes only. Run from the host or an authorized tailnet peer.
set -euo pipefail

if [[ $# -ne 1 ]]; then
    printf 'Usage: bash probe.sh http://127.0.0.1:8000|https://HOST.TAILNET.ts.net\n' >&2
    exit 2
fi
origin=${1%/}
if [[ $origin != http://127.0.0.1:8000 && ! $origin =~ ^https://[a-zA-Z0-9-]+\.[a-zA-Z0-9-]+\.ts\.net$ ]]; then
    printf 'Use the loopback service or its Tailscale Serve HTTPS origin.\n' >&2
    exit 2
fi

probe() {
    local path=$1 expected=$2 status
    if ! status=$(curl --disable --silent --noproxy '*' --connect-timeout 5 --max-time 15 \
        --output /dev/null --write-out '%{http_code}' "$origin$path"); then
        printf '%s transport failure\n' "$path" >&2
        return 1
    fi
    printf '%s HTTP %s (expected %s)\n' "$path" "$status" "$expected"
    [[ $status == "$expected" ]]
}

probe /healthz 200
probe /readyz 200
probe /v7/me 401
probe /v8/me 401
probe /v9/me 401
