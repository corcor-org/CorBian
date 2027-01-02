#!/usr/bin/env bash
# SPDX-License-Identifier: LicenseRef-CPUL-1.1
# CorBian ARM64 TPU user-space cross-build (cvitek cviruntime/cvikernel, GPL-2.0 per owner decision 2027-01-02).
# Non-destructive: writes only under OUT. Build inputs are supplied via env vars
# (W, LAB, CVIRUNTIME_TAR, toolchain/downloads); no private paths are embedded.
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
set -euo pipefail

W="${W:-$PWD/tpu-build}"
LAB="${LAB:?set LAB to the ARM64 lab root (sysroot-arm64, prep/arm64-sd/rootfs)}"
OUT="${OUT:-$W/rebuild}"
LOGS="${LOGS:-$OUT/logs}"
JOBS="${JOBS:-2}"
K_SHA="4f18760b5a23e75a73e424d1739744fd2d2cb1f8b13bba2caea4c8a090b76b47"
B_SHA="379689f896cb855d3844c427de8309e20231bc230125d459dce33019f9e343bc"
CVIRUNTIME_TAR="${CVIRUNTIME_TAR:?set CVIRUNTIME_TAR to the pinned cviruntime source tar (commit cba032da44b61f2b711bfbd2da5c01f0f134f358)}"
LOCAL="$W/toolchain/local"
SYSR="$LAB/sysroot-arm64"
R="$LAB/prep/arm64-sd/rootfs"
K_DIR="$W/src/cvikernel-d94f5d4f6f57b9d05099c9721845fb147fb8049d"
B_DIR="$W/src/cvibuilder-4309f2a649fc7cfe7160389d52a81c469dbdd7bc"
TESTS_DIR="${TESTS_DIR:-$ROOT/sources}"
PATCH_FILE="${PATCH_FILE:-$ROOT/patches/arm64-tpu-userspace-cvitek.patch}"

mkdir -p "$OUT/src" "$OUT/build" "$OUT/stage" "$OUT/cvibuilder-install" "$OUT/deliverables"/{lib,include,bin} "$LOGS"

for f in "$LOCAL/usr/bin/aarch64-linux-gnu-g++-14" "$LOCAL/usr/bin/flatc" "$SYSR/usr/aarch64-linux-gnu/include/stdint.h" "$R/usr/lib/aarch64-linux-gnu/libstdc++.so.6.0.33"; do
  [ -e "$f" ] || { echo "MISSING toolchain/sysroot file: $f" >&2; exit 1; }
done

# --- toolchain wrappers / flatbuffers prefix (derived, no root needed) ---
mkdir -p "$OUT/toolchain/tools" "$OUT/toolchain/wrap" "$OUT/toolchain/flatbuffers/bin"
for t in as ld ld.bfd ar ranlib nm strip objcopy objdump readelf; do
  ln -sf "/usr/bin/aarch64-linux-gnu-$t" "$OUT/toolchain/tools/$t"
done
G="$LOCAL/usr/lib/gcc-cross/aarch64-linux-gnu/14"
X="$LOCAL/usr/libexec/gcc-cross/aarch64-linux-gnu/14"
cat > "$OUT/toolchain/wrap/aarch64-linux-gnu-g++" <<WRAP
#!/bin/sh
exec env PATH="$OUT/toolchain/tools:\$PATH" "$LOCAL/usr/bin/aarch64-linux-gnu-g++-14" --sysroot="$SYSR" \\
 -isystem "$LOCAL/usr/aarch64-linux-gnu/include/c++/14" -isystem "$LOCAL/usr/aarch64-linux-gnu/include/c++/14/aarch64-linux-gnu" \\
 -isystem "$G/include" -isystem "$SYSR/usr/aarch64-linux-gnu/include" \\
 -B"$SYSR/usr/aarch64-linux-gnu/lib/" -L"$SYSR/usr/aarch64-linux-gnu/lib" \\
 -B"$G/" -B"$X/" -fno-use-linker-plugin \\
 -L"$G" -L"$LOCAL/usr/aarch64-linux-gnu/lib" "\$@"
WRAP
cat > "$OUT/toolchain/wrap/aarch64-linux-gnu-gcc" <<WRAP
#!/bin/sh
exec env PATH="$OUT/toolchain/tools:\$PATH" /usr/bin/aarch64-linux-gnu-gcc --sysroot="$SYSR" \\
 -isystem "$SYSR/usr/aarch64-linux-gnu/include" -B"$SYSR/usr/aarch64-linux-gnu/lib/" -L"$SYSR/usr/aarch64-linux-gnu/lib" "\$@"
WRAP
chmod +x "$OUT/toolchain/wrap/"*
CC="$OUT/toolchain/wrap/aarch64-linux-gnu-gcc"
CXX="$OUT/toolchain/wrap/aarch64-linux-gnu-g++"
ln -sf "$LOCAL/usr/bin/flatc" "$OUT/toolchain/flatbuffers/bin/flatc"
ln -sfn "$LOCAL/usr/include" "$OUT/toolchain/flatbuffers/include"
FB="$OUT/toolchain/flatbuffers"

# --- sources (extract + verify + patch if needed) ---
if [ ! -f "$K_DIR/CMakeLists.txt" ]; then tar -xzf "$W/src/downloads/cvikernel-d94f5d4f.tar.gz" -C "$W/src"; fi
if [ ! -f "$B_DIR/CMakeLists.txt" ]; then tar -xzf "$W/src/downloads/cvibuilder-4309f2a6.tar.gz" -C "$W/src"; fi
echo "$K_SHA  $W/src/downloads/cvikernel-d94f5d4f.tar.gz" | sha256sum -c -
echo "$B_SHA  $W/src/downloads/cvibuilder-4309f2a6.tar.gz" | sha256sum -c -
SRC="$OUT/src/cviruntime"
rm -rf "$SRC"
mkdir -p "$SRC"
tar -xf "$CVIRUNTIME_TAR" -C "$SRC"
# normalise CRLF -> LF in src/ so the minimal patch applies cleanly
find "$SRC/src" -type f \( -name '*.c' -o -name '*.cpp' -o -name '*.h' -o -name '*.hpp' -o -name '*.txt' \) -exec sed -i 's/\r$//' {} +
( cd "$SRC" && patch -p1 --forward --no-backup-if-mismatch < "$PATCH_FILE" ) > "$LOGS/patch.log" 2>&1

# --- cvikernel (CHIP=cv181x) ---
cmake -G Ninja -S "$K_DIR" -B "$OUT/build/cvikernel" \
  -DCMAKE_SYSTEM_NAME=Linux -DCMAKE_SYSTEM_PROCESSOR=aarch64 \
  -DCMAKE_C_COMPILER="$CC" -DCMAKE_CXX_COMPILER="$CXX" \
  -DCMAKE_BUILD_TYPE=Release -DCMAKE_C_FLAGS_RELEASE="-O2" -DCMAKE_CXX_FLAGS_RELEASE="-O2" \
  -DCHIP=cv181x -DCMAKE_INSTALL_PREFIX="$OUT/stage" > "$LOGS/cvikernel-configure.log" 2>&1
ninja -C "$OUT/build/cvikernel" -j"$JOBS" > "$LOGS/cvikernel-build.log" 2>&1
ninja -C "$OUT/build/cvikernel" install > "$LOGS/cvikernel-install.log" 2>&1

# --- cvibuilder headers ---
cmake -G Ninja -S "$B_DIR" -B "$OUT/build/cvibuilder" \
  -DFLATBUFFERS_PATH="$FB" -DCMAKE_INSTALL_PREFIX="$OUT/cvibuilder-install" > "$LOGS/cvibuilder-configure.log" 2>&1
ninja -C "$OUT/build/cvibuilder" -j"$JOBS" > "$LOGS/cvibuilder-build.log" 2>&1
ninja -C "$OUT/build/cvibuilder" install > "$LOGS/cvibuilder-install.log" 2>&1

# --- cviruntime (CHIP=cv181x RUNTIME=SOC) ---
cmake -G Ninja -S "$SRC" -B "$OUT/build/cviruntime" \
  -DCMAKE_SYSTEM_NAME=Linux -DCMAKE_SYSTEM_PROCESSOR=aarch64 \
  -DCMAKE_C_COMPILER="$CC" -DCMAKE_CXX_COMPILER="$CXX" \
  -DCMAKE_BUILD_TYPE=Release -DCMAKE_C_FLAGS_RELEASE="-O2" -DCMAKE_CXX_FLAGS_RELEASE="-O2" \
  -DCHIP=cv181x -DRUNTIME=SOC \
  -DCVIKERNEL_PATH="$OUT/stage" -DFLATBUFFERS_PATH="$FB" \
  -DCVIBUILDER_PATH="$OUT/cvibuilder-install" -DENABLE_TEST=OFF \
  -DCMAKE_INSTALL_PREFIX="$OUT/stage" > "$LOGS/cviruntime-configure.log" 2>&1
# full install also builds tool/model_runner (needs cnpy+zlib headers not in sysroot); build only runtime libs
ninja -C "$OUT/build/cviruntime" -j"$JOBS" src/soc/181x/libcviruntime.so src/soc/181x/libcviruntime-static.a > "$LOGS/cviruntime-build.log" 2>&1

# --- assemble + tests ---
D="$OUT/deliverables"
cp -f "$OUT/build/cviruntime/src/soc/181x/libcviruntime.so" "$D/lib/"
cp -f "$OUT/build/cviruntime/src/soc/181x/libcviruntime-static.a" "$D/lib/"
cp -f "$OUT/stage/lib/libcvikernel.so" "$D/lib/"
cp -f "$OUT/stage/lib/libcvikernel-static.a" "$D/lib/"
cp -f "$SRC/include/"*.h "$D/include/"
mkdir -p "$D/include/runtime" "$D/include/cvikernel" "$D/include/bmkernel"
cp -f "$SRC/include/runtime/"*.hpp "$D/include/runtime/"
cp -a "$OUT/stage/include/cvikernel/." "$D/include/cvikernel/"
cp -a "$OUT/stage/include/bmkernel/." "$D/include/bmkernel/"
RL="-Wl,-rpath-link,$LOCAL/usr/aarch64-linux-gnu/lib"
"$CXX" -O2 -Wall -Wextra -std=gnu++11 -I"$SRC/include" -I"$D/include" \
  -o "$D/bin/corbian-tpu-gemm-example" "$TESTS_DIR/corbian-tpu-gemm-example.cpp" \
  -L"$D/lib" -lcviruntime -lcvikernel $RL -Wl,-rpath,'$ORIGIN/../lib' > "$LOGS/build-gemm-example.log" 2>&1
"$CC" -O2 -Wall -Wextra -I"$SRC/include" -I"$D/include" \
  -o "$D/bin/corbian-tpu-runtime-health" "$TESTS_DIR/corbian-tpu-runtime-health.c" \
  -L"$D/lib" -lcviruntime $RL -Wl,-rpath,'$ORIGIN/../lib' > "$LOGS/build-runtime-health.log" 2>&1

( cd "$D" && sha256sum lib/libcviruntime.so lib/libcvikernel.so bin/* ) | tee "$LOGS/SHA256SUMS"
echo "OK: $D"
