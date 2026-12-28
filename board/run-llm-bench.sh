#!/usr/bin/env bash
# SPDX-License-Identifier: LicenseRef-CPUL-1.0
# Measure a local OpenAI-compatible completion endpoint without recording
# its internal model name or paths. Usage: run-llm-bench.sh OUTDIR
# Env: LLM_URL (default http://127.0.0.1:18216), PROMPT, TOKENS, RUNS
set -euo pipefail

OUT="${1:?usage: $0 OUTDIR}"
LLM_URL="${LLM_URL:-http://127.0.0.1:18216}"
PROMPT="${PROMPT:-The capital of France is}"
TOKENS="${TOKENS:-16}"
RUNS="${RUNS:-5}"

mkdir -p "$OUT"
{
	echo "date_utc=$(date -u +%FT%TZ)"
	echo "kernel=$(uname -r)"
	echo "boot_id=$(cat /proc/sys/kernel/random/boot_id 2>/dev/null || echo unavailable)"
	echo "prompt=$PROMPT"
	echo "max_tokens=$TOKENS"
	echo "temperature=0"
	echo "runs=$RUNS"
} > "$OUT/system.txt"

MODEL="$(curl -s -m 5 "$LLM_URL/v1/models" | python3 -c '
import json, sys
d = json.load(sys.stdin)
items = d.get("models") or d.get("data") or []
print(items[0].get("model") or items[0].get("id") or "")
')"
[ -n "$MODEL" ]

for i in $(seq 1 "$RUNS"); do
	python3 - "$LLM_URL" "$MODEL" "$PROMPT" "$TOKENS" "$OUT/run-$i.json" <<'PY'
import json, sys, time, urllib.request
url, model, prompt, tokens, out = sys.argv[1:6]
payload = json.dumps({
    "model": model,
    "prompt": prompt,
    "max_tokens": int(tokens),
    "temperature": 0,
}).encode()
req = urllib.request.Request(url.rstrip("/") + "/v1/completions",
                             data=payload,
                             headers={"Content-Type": "application/json"})
t0 = time.monotonic()
with urllib.request.urlopen(req, timeout=60) as resp:
    data = json.load(resp)
wall_ms = (time.monotonic() - t0) * 1000.0
choices = [
    {"text": c.get("text"), "finish_reason": c.get("finish_reason")}
    for c in data.get("choices", [])
]
clean = {
    "wall_ms": round(wall_ms, 3),
    "usage": data.get("usage", {}),
    "timings": data.get("timings", {}),
    "choices": choices,
}
with open(out, "w") as f:
    json.dump(clean, f, indent=2, sort_keys=True)
    f.write("\n")
PY
done
