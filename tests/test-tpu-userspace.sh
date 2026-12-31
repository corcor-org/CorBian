#!/usr/bin/env bash
# SPDX-License-Identifier: LicenseRef-CPUL-1.0
# TPU user-space package skeleton contract (host only, no board/root):
# CPUL-only sources, no third-party blobs, host-compiled C tools with
# fixture env overrides, pure stdlib Python module and reproducible .deb
# build via packaging/build-packages.sh.
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PKG="$ROOT/packaging/corbian-tpu-userspace"
fail() { echo "test-tpu-userspace: $*" >&2; exit 1; }
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT

# 1) package skeleton layout, syntax, SPDX headers, no binary blobs
for f in debian/control debian/changelog debian/copyright debian/install debian/build README.md \
         src/corbian-tpu-health.c src/corbian-tpu-gemm-example.c \
         src/python/corbian_tpu/__init__.py; do
  [ -s "$PKG/$f" ] || fail "missing package file: $f"
done
bash -n "$PKG/debian/build" || fail "debian/build syntax"
for f in debian/build src/corbian-tpu-health.c src/corbian-tpu-gemm-example.c \
         src/python/corbian_tpu/__init__.py; do
  grep -q 'SPDX-License-Identifier: LicenseRef-CPUL-1.0' "$PKG/$f" || fail "SPDX missing: $f"
done
grep -q 'Architecture: riscv64' "$PKG/debian/control" || fail "control architecture"
grep -q '0.1.0' "$PKG/debian/changelog" || fail "changelog version"
grep -q 'pending clarification' "$PKG/debian/copyright" || fail "copyright license matrix placeholder"
if find "$PKG" \( -type f \( -name '*.so' -o -name '*.so.*' -o -name '*.bin' \
     -o -name '*.cvimodel' -o -name '*.o' -o -name '*.deb' -o -name '*.pyc' \) \
     -o -type d -name '__pycache__' \) | grep -q .; then
  fail "third-party blob, bytecode or build artefact in package tree"
fi
grep -q '"corbian-tpu-userspace"' "$ROOT/packaging/build-packages.sh" || fail "build-packages wiring"

# 2) host compile of the C tools with the default host compiler
cc -O2 -Wall -Wextra -o "$tmp/corbian-tpu-health" "$PKG/src/corbian-tpu-health.c" -ldl
cc -O2 -Wall -Wextra -o "$tmp/corbian-tpu-gemm-example" "$PKG/src/corbian-tpu-gemm-example.c" -ldl

# 3) health --help and usage error
"$tmp/corbian-tpu-health" --help | grep -q 'Usage: corbian-tpu-health' || fail "health --help"
set +e
"$tmp/corbian-tpu-health" --bogus >/dev/null 2>&1
rc=$?
set -e
[ "$rc" -eq 2 ] || fail "health unknown option exit $rc (expected 2)"

# 4) missing device fixture: exit 1 + clear runtime message
export CORBIAN_TPU_DEV="$tmp/dev/cvi-tpu0"
export CORBIAN_TPU_DMA="$tmp/dev/dma_heap/default_cma_region"
export CORBIAN_TPU_DMA_HEAP="$tmp/dev/dma_heap"
export CORBIAN_TPU_RUNTIME_LIB="$tmp/lib/libcviruntime.so"
set +e
out="$("$tmp/corbian-tpu-health" 2>&1)"
rc=$?
set -e
[ "$rc" -eq 1 ] || fail "missing device exit $rc (expected 1)"
printf '%s\n' "$out" | grep -qF 'runtime library not installed (corbian-tpu-runtime-cvitek not packaged yet)' \
  || fail "runtime missing message"
printf '%s\n' "$out" | grep -q 'device: .* (missing)' || fail "device missing line"

# 5) present device fixture: exit 0, JSON valid, fixture read-only
mkdir -p "$tmp/dev/dma_heap" "$tmp/lib"
: > "$tmp/dev/cvi-tpu0"
: > "$tmp/dev/dma_heap/default_cma_region"
set +e
out="$("$tmp/corbian-tpu-health" 2>&1)"
rc=$?
set -e
[ "$rc" -eq 0 ] || fail "present device exit $rc (expected 0)"
[ ! -e "$tmp/lib/libcviruntime.so" ] || fail "health created a file"
json="$("$tmp/corbian-tpu-health" --json)"
python3 - "$json" <<'PY'
import json, sys
d = json.loads(sys.argv[1])
assert d["tool"] == "corbian-tpu-health", d
assert d["version"] == "0.1.0", d
assert d["device_present"] is True, d
assert d["dma_region_present"] is True, d
assert d["dma_heap_present"] is True, d
assert d["runtime_available"] is False, d
assert d["runtime_symbol_present"] is False, d
assert d["status"] == "ok", d
PY

# 6) gemm example: help, missing runtime message, no writes
"$tmp/corbian-tpu-gemm-example" --help | grep -q 'Usage: corbian-tpu-gemm-example' || fail "gemm --help"
set +e
err="$("$tmp/corbian-tpu-gemm-example" 2>&1)"
rc=$?
set -e
[ "$rc" -eq 1 ] || fail "gemm missing runtime exit $rc (expected 1)"
printf '%s\n' "$err" | grep -qF 'runtime library not installed (corbian-tpu-runtime-cvitek not packaged yet)' \
  || fail "gemm runtime missing message"
[ ! -e "$tmp/lib/libcviruntime.so" ] || fail "gemm created a file"

# 6b) root ignores fixture env overrides (unshare -r if available)
if unshare -r true >/dev/null 2>&1; then
  set +e
  out="$(unshare -r env \
    CORBIAN_TPU_DEV="$tmp/dev/cvi-tpu0" \
    CORBIAN_TPU_DMA="$tmp/dev/dma_heap/default_cma_region" \
    CORBIAN_TPU_DMA_HEAP="$tmp/dev/dma_heap" \
    CORBIAN_TPU_RUNTIME_LIB="$tmp/lib/libcviruntime.so" \
    "$tmp/corbian-tpu-health" --json 2>"$tmp/root-health.err")"
  rc=$?
  set -e
  [ "$rc" -eq 0 ] || [ "$rc" -eq 1 ] || fail "root health unexpected exit $rc"
  python3 -B - "$out" <<'PY'
import json, sys
d = json.loads(sys.argv[1])
assert d["device"] == "/dev/cvi-tpu0", d
assert d["dma_region"] == "/dev/dma_heap/default_cma_region", d
assert d["dma_heap"] == "/dev/dma_heap", d
assert d["runtime_lib"] == "libcviruntime.so", d
PY
  grep -q 'ignoring CORBIAN_TPU_DEV' "$tmp/root-health.err" || fail "root health ignore warning missing"
  set +e
  out="$(unshare -r env CORBIAN_TPU_RUNTIME_LIB="$tmp/lib/libcviruntime.so" \
    "$tmp/corbian-tpu-gemm-example" 2>&1)"
  rc=$?
  set -e
  [ "$rc" -eq 0 ] || [ "$rc" -eq 1 ] || fail "root gemm unexpected exit $rc"
  printf '%s\n' "$out" | grep -qF 'ignoring CORBIAN_TPU_RUNTIME_LIB' || fail "root gemm ignore warning missing"
  printf '%s\n' "$out" | grep -qF "$tmp/lib/libcviruntime.so" && fail "root gemm used fixture override"
  if [ "$rc" -eq 1 ]; then
    printf '%s\n' "$out" | grep -q 'looked for libcviruntime.so' || fail "root gemm default lib missing"
  fi
else
  echo "skip root override C tests (unshare -r unavailable)"
fi

# 7) Python module: stdlib only, fixture env overrides (no bytecode written)
printf 'dummy non-ELF runtime fixture\n' > "$tmp/lib/libcviruntime.so"
PYTHONDONTWRITEBYTECODE=1 PYTHONPATH="$PKG/src/python" python3 -B - "$tmp" <<'PY'
import os, sys
tmp = sys.argv[1]
import corbian_tpu as t
assert t.__version__ == "0.1.0", t.__version__
# missing paths
os.environ["CORBIAN_TPU_DEV"] = os.path.join(tmp, "nope", "cvi-tpu0")
os.environ["CORBIAN_TPU_DMA"] = os.path.join(tmp, "nope", "dma_heap", "default_cma_region")
os.environ["CORBIAN_TPU_DMA_HEAP"] = os.path.join(tmp, "nope", "dma_heap")
os.environ["CORBIAN_TPU_RUNTIME_LIB"] = os.path.join(tmp, "nope", "libcviruntime.so")
st = t.device_status()
assert st["ok"] is False and st["device_present"] is False, st
assert st["dma_region_present"] is False and st["dma_heap_present"] is False, st
assert t.runtime_available() is False
assert t.runtime_library() == os.environ["CORBIAN_TPU_RUNTIME_LIB"]
assert t.model_version() is None
# present paths (fake device files and dummy non-ELF library)
dev = os.path.join(tmp, "dev", "cvi-tpu0")
dma = os.path.join(tmp, "dev", "dma_heap", "default_cma_region")
lib = os.path.join(tmp, "lib", "libcviruntime.so")
os.environ["CORBIAN_TPU_DEV"] = dev
os.environ["CORBIAN_TPU_DMA"] = dma
os.environ["CORBIAN_TPU_DMA_HEAP"] = os.path.join(tmp, "dev", "dma_heap")
os.environ["CORBIAN_TPU_RUNTIME_LIB"] = lib
st = t.device_status()
assert st["ok"] is True and st["device_present"] is True, st
assert st["dma_region_present"] is True and st["dma_heap_present"] is True, st
assert t.runtime_available() is True
assert t.model_version() is None  # not callable without audited runtime
# root ignores fixture env overrides (simulate uid 0)
os.geteuid = lambda: 0
st = t.device_status()
assert st["device"] == t.DEFAULT_DEVICE, st
assert st["dma_region"] == t.DEFAULT_DMA_REGION, st
assert st["dma_heap"] == t.DEFAULT_DMA_HEAP, st
assert t.runtime_library() != lib, t.runtime_library()
assert t.model_version() is None
print("python checks: OK")
PY

# 8) debian/build with the cross compiler: RISC-V ELF tools in staging
command -v riscv64-linux-gnu-gcc >/dev/null || fail "riscv64-linux-gnu-gcc missing"
bash "$PKG/debian/build" "$tmp/stage" "$PKG"
for b in corbian-tpu-health corbian-tpu-gemm-example; do
  [ -x "$tmp/stage/usr/bin/$b" ] || fail "staged binary missing: $b"
  file "$tmp/stage/usr/bin/$b" | grep -q 'RISC-V' || fail "staged binary not RISC-V: $b"
done

# 9) full reproducible .deb build through packaging/build-packages.sh
command -v dpkg-deb >/dev/null || fail "dpkg-deb missing"
if ! CORBIAN_POOL_DIR="$tmp/pool" bash "$ROOT/packaging/build-packages.sh" >"$tmp/build.log" 2>&1; then
  cat "$tmp/build.log" >&2
  fail "build-packages failed"
fi
deb="$tmp/pool/main/c/corbian-tpu-userspace/corbian-tpu-userspace_0.1.0_riscv64.deb"
[ -s "$deb" ] || fail "built .deb missing"
dpkg-deb --info "$deb" > "$tmp/info"
grep -q '^ Package: corbian-tpu-userspace$' "$tmp/info" || fail "deb package name"
grep -q '^ Architecture: riscv64$' "$tmp/info" || fail "deb architecture"
grep -q '^ Version: 0.1.0$' "$tmp/info" || fail "deb version"
dpkg-deb --contents "$deb" > "$tmp/contents"
grep -q '\./usr/bin/corbian-tpu-health$' "$tmp/contents" || fail "deb lacks health binary"
grep -q '\./usr/bin/corbian-tpu-gemm-example$' "$tmp/contents" || fail "deb lacks gemm example"
grep -q '\./usr/lib/python3/dist-packages/corbian_tpu/__init__.py$' "$tmp/contents" || fail "deb lacks python module"
grep -q '\./usr/share/doc/corbian-tpu-userspace/copyright$' "$tmp/contents" || fail "deb lacks copyright"
grep -q '\./usr/share/doc/corbian-tpu-userspace/README.md$' "$tmp/contents" || fail "deb lacks README"
if grep -qE '\.(so|so\.[0-9]+|cvimodel|bin|o|deb|pyc)$|/__pycache__(/|$)' "$tmp/contents"; then
  fail "third-party blob or bytecode in built .deb"
fi

# 10) build-packages.sh skips TPU package without cross compiler, STRICT=1 fails
skipbin="$tmp/skipbin"; mkdir -p "$skipbin"
ln -s "$(command -v dirname)" "$skipbin/dirname"
set +e
out="$(env -i PATH="$skipbin" SOURCE_DATE_EPOCH=0 \
  CORBIAN_POOL_DIR="$tmp/pool-skip" /bin/bash \
  "$ROOT/packaging/build-packages.sh" corbian-tpu-userspace 2>&1)"
rc=$?
set -e
[ "$rc" -eq 0 ] || fail "build-packages with missing cross compiler failed (rc $rc): $out"
printf '%s\n' "$out" | grep -q 'SKIP corbian-tpu-userspace: missing riscv64-linux-gnu-gcc' \
  || fail "SKIP message missing: $out"
[ ! -e "$tmp/pool-skip/main/c/corbian-tpu-userspace" ] || fail "skipped package produced output"
set +e
out="$(env -i PATH="$skipbin" SOURCE_DATE_EPOCH=0 STRICT=1 \
  CORBIAN_POOL_DIR="$tmp/pool-strict" /bin/bash \
  "$ROOT/packaging/build-packages.sh" corbian-tpu-userspace 2>&1)"
rc=$?
set -e
[ "$rc" -ne 0 ] || fail "STRICT=1 must fail when cross compiler is missing"
printf '%s\n' "$out" | grep -q 'missing cross compiler' || fail "STRICT error message missing: $out"

if find "$PKG" \( -type d -name '__pycache__' -o -type f -name '*.pyc' \) | grep -q .; then
  fail "test left bytecode in package tree"
fi
echo "test-tpu-userspace: OK"
