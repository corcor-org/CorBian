#!/usr/bin/env bash
# SPDX-License-Identifier: LicenseRef-CPUL-1.0
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
RESTORE="$ROOT/scripts/board-restore.sh"
BACKUP="$ROOT/scripts/board-backup.sh"
bash -n "$BACKUP"; bash -n "$RESTORE"
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
b="$tmp/backup"
mkdir -p "$b/images" "$b/meta" "$b/boot/etc" "$b/modules/lib" "$b/etc-root/etc"
head -c 1048576 /dev/urandom > "$tmp/p1.raw"
head -c 2097152 /dev/urandom > "$tmp/p2.raw"
head -c 4096 /dev/urandom > "$tmp/b0.raw"
head -c 4096 /dev/urandom > "$tmp/b1.raw"
for n in mmcblk1p1:1048576:p1 mmcblk1p2:2097152:p2 mmcblk1boot0:4096:b0 mmcblk1boot1:4096:b1; do
  IFS=: read -r name bytes short <<<"$n"
  zstd -q -19 -o "$b/images/$name.raw.zst" "$tmp/$short.raw"
  sha="$(sha256sum "$tmp/$short.raw" | awk '{print $1}')"
  echo "$name raw_bytes=$bytes expected=$bytes raw_sha256=$sha" >> "$b/meta/images.txt"
done
echo boot > "$b/boot/etc/marker"; mkdir -p "$b/modules/lib/modules/test"; echo mod > "$b/modules/lib/modules/test/m"; echo cfg > "$b/etc-root/etc/x"
mkdir -p "$tmp/t/boot" "$tmp/t/lib" "$tmp/te/etc"
cp -a "$b/boot/." "$tmp/t/boot/"; cp -a "$b/modules/lib/." "$tmp/t/lib/"; cp -a "$b/etc-root/etc/." "$tmp/te/etc/"
tar -C "$tmp/t" -cf - boot | zstd -q -o "$b/boot.tar.zst"
tar -C "$tmp/t" -cf - lib | zstd -q -o "$b/modules.tar.zst"
tar -C "$tmp/te" -cf - etc | zstd -q -o "$b/etc.tar.zst"
# fixture device files
truncate -s 1048576 "$tmp/devp1"; truncate -s 2097152 "$tmp/devp2"; truncate -s 4096 "$tmp/devboot0"; truncate -s 4096 "$tmp/devboot1"
# dry-run must write nothing
(cd "$tmp" && bash "$RESTORE" --backup "$b" --device "$tmp/dev" --parts boot0,boot1,p1,p2 --allow-file) > "$tmp/dry.txt"
! cmp -s "$tmp/devp1" "$tmp/p1.raw"
grep -q 'DRY-RUN: verified mmcblk1p1' "$tmp/dry.txt"
# apply restore
(cd "$tmp" && bash "$RESTORE" --backup "$b" --device "$tmp/dev" --parts boot0,boot1,p1,p2 --allow-file --apply) > "$tmp/apply.txt"
truncate -s 1048576 "$tmp/devp1"; truncate -s 2097152 "$tmp/devp2"; truncate -s 4096 "$tmp/devboot0"; truncate -s 4096 "$tmp/devboot1"
rm -rf "$tmp/target"; mkdir -p "$tmp/target"
bash "$RESTORE" --backup "$b" --root "$tmp/target" --files > "$tmp/fdry.txt"
[ ! -e "$tmp/target/boot" ]
bash "$RESTORE" --backup "$b" --root "$tmp/target" --files --apply > "$tmp/fapply.txt"
[ -f "$tmp/target/boot/etc/marker" ] && [ -f "$tmp/target/lib/modules/test/m" ] && [ -f "$tmp/target/etc/x" ]
# corrupt backup must be rejected
printf 'X' >> "$b/images/mmcblk1p1.raw.zst"
if bash "$RESTORE" --backup "$b" --device "$tmp/dev" --parts p1 --allow-file --apply >/dev/null 2>&1; then
  echo "FAIL: corrupt backup accepted" >&2; exit 1
fi
echo "test-board-restore: OK"
