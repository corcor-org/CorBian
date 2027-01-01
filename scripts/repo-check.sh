#!/usr/bin/env bash
# SPDX-License-Identifier: LicenseRef-CPUL-1.1
# CorBian repository pre-commit/CI gate: license notice, English-only text,
# forbidden-reference, local link and shell syntax checks.
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"
fail=0
err() { printf 'repo-check: ERROR: %s\n' "$*" >&2; fail=1; }
note() { printf 'repo-check: NOTE: %s\n' "$*" >&2; }

bash scripts/license-check.sh >/dev/null || fail=1

if git ls-files | grep -q '^development/'; then
  err "internal development directory is tracked"
fi

# Shell syntax check for *.sh and extensionless executable scripts, choosing
# the interpreter from the shebang (sh -n / bash -n).
while IFS= read -r f; do
  case "$f" in
    *.sh)
      if head -n1 "$f" | grep -q 'bash'; then bash -n "$f" || err "shell syntax: $f"
      else sh -n "$f" || err "shell syntax: $f"; fi ;;
    *)
      shebang="$(head -n1 "$f")"
      if printf '%s\n' "$shebang" | grep -qE '^#!.*(/|env[[:space:]]+)bash([[:space:]]|$)'; then
        bash -n "$f" || err "shell syntax: $f"
      elif printf '%s\n' "$shebang" | grep -qE '^#!.*(/|env[[:space:]]+)(sh|dash)([[:space:]]|$)'; then
        sh -n "$f" || err "shell syntax: $f"
      else
        note "skipping non-shell script: $f ($shebang)"
      fi ;;
  esac
done < <({ git ls-files '*.sh'; git ls-files -s | awk '$1=="100755"{print $4}'; } | sort -u)

if ! python3 - "$ROOT" <<'PY'
import os, re, subprocess, sys
root = sys.argv[1]
os.chdir(root)
def files():
    a = subprocess.check_output(['git','ls-files'], text=True).splitlines()
    b = subprocess.check_output(['git','ls-files','--others','--exclude-standard'], text=True).splitlines()
    return [x for x in dict.fromkeys(a+b) if os.path.isfile(x)]
def text(path):
    try:
        with open(path, 'rb') as f:
            data = f.read()
        if b'\x00' in data: return None
        return data.decode('utf-8')
    except Exception:
        return None
# Build sensitive patterns from fragments so this script itself does not
# contain the forbidden terms as literal text.
frag = [
    ('ec','oe','vo'), ('ame','-00','6'), ('ame','005'), ('wp','11'),
    ('gold','en','backup'), ('word','pre','ss'), ('io','nos'), ('ng','in','x'),
    ('kv','m'), ('/ho','me/','corcor'), ('open','code-','server'),
    ('cor','cor-','hosting'), ('su','do-','pass'), ('io','nos-','root'),
    ('io','nos-','mcp'), ('tail','sca','le'),
    ('192.','16','8.'), ('100.','10','9.'),
]
pat = re.compile('|'.join(re.escape(''.join(parts)) for parts in frag), re.I)
bad = []
for path in files():
    s = text(path)
    if s is None: continue
    # test fixture intentionally emulates a non-English locale; documented.
    if path == 'tests/test-corbian-update.sh': continue
    for i, line in enumerate(s.splitlines(), 1):
        # The Milk-V Duo S USB gadget default subnet 192.168.42.0/24 is a
        # documented public convention; other private addresses stay banned.
        scan_line = line.replace('192.168.42.', '')
        if pat.search(scan_line):
            bad.append(f'{path}:{i}: forbidden reference')
        # non-ASCII characters are not used in English repository text
        # Localized README translations and the multilingual installer guide intentionally contain non-English text.
        if path not in ('README.de.md', 'README.zh.md', 'README.fr.md', 'README.es.md', 'README.ru.md', 'docs/INSTALLER-WINDOWS-LINUX-MACOS.md', 'packaging/corbian-platform/files/etc/profile.d/corbian-motd.sh') and any(ord(c) > 127 for c in line):
            bad.append(f'{path}:{i}: non-ASCII character')
        # Brand spelling: only CorBian, lowercase corbian (URLs/commands/
        # packages) and uppercase CORBIAN identifiers/labels are allowed.
        for m in re.finditer(r'(?i)(?<![A-Za-z])cor[ _-]*bian(?![A-Za-z])', line):
            if m.group(0) not in ('CorBian', 'corbian', 'CORBIAN'):
                bad.append(f'{path}:{i}: non-standard CorBian spelling: {m.group(0)!r}')
if bad:
    print('\n'.join(bad[:80]), file=sys.stderr)
    if len(bad) > 80: print(f'... {len(bad)-80} more', file=sys.stderr)
    sys.exit(1)
# Markdown local link check
import glob
for f in ['README.md'] + glob.glob('docs/*.md'):
    s = open(f).read()
    for m in re.finditer(r'\[[^\]]+\]\(([^)]+)\)', s):
        t = m.group(1)
        if t.startswith('http') or t.startswith('#'): continue
        p = os.path.normpath(os.path.join(os.path.dirname(f), t.split('#')[0]))
        if not os.path.exists(p):
            print(f'{f}: dead local link: {t}', file=sys.stderr)
            sys.exit(1)
print('repo-check python: OK')
PY
then fail=1; fi

if ! python3 - "$ROOT" <<'PY'
import json, os, sys
root = sys.argv[1]
os.chdir(root)
base = 'docs/metadata'
def load(name):
    with open(os.path.join(base, name), encoding='utf-8') as f:
        return json.load(f)
try:
    rel = load('release.json')
    ver = load('version.json')
    hw = load('hardware-status.json')
except Exception as exc:
    print(f'metadata JSON error: {exc}', file=sys.stderr)
    sys.exit(1)
errors = []
for doc, name in ((rel, 'release'), (ver, 'version'), (hw, 'hardware-status')):
    if doc.get('schema_version') != '1.0' or doc.get('document') != name:
        errors.append(f'{name}: bad schema_version/document')
def check(cond, msg):
    if not cond:
        errors.append(msg)
check(ver.get('canonical', {}).get('release_tag') == rel.get('current', {}).get('tag'), 'version/release tag mismatch')
check(ver.get('canonical', {}).get('project_version') == rel.get('current', {}).get('project_version'), 'version/release project_version mismatch')
check(ver.get('canonical', {}).get('build_label') == rel.get('current', {}).get('build_label'), 'version/release build_label mismatch')
check(ver.get('canonical', {}).get('prerelease') == rel.get('current', {}).get('prerelease'), 'version/release prerelease mismatch')
check(ver.get('apt', {}).get('public_snapshot', {}).get('versions') == rel.get('apt', {}).get('public', {}).get('packages'), 'version/release apt packages mismatch')
check(ver.get('apt', {}).get('staged_local_candidates', {}).get('main') == rel.get('apt', {}).get('staged_local', {}).get('candidate_versions', {}).get('main'), 'version/release staged candidates mismatch')
check(hw.get('current_public', {}).get('release_tag') == rel.get('current', {}).get('tag'), 'hardware-status/release tag mismatch')
check(hw.get('current_public', {}).get('build_label') == rel.get('current', {}).get('build_label'), 'hardware-status/release build_label mismatch')
check(hw.get('current_public', {}).get('overall_validation') == rel.get('validation', {}).get('overall'), 'hardware-status/release validation mismatch')
label = rel.get('current', {}).get('build_label')
cur = [b for b in hw.get('builds', []) if b.get('build_label') == label]
check(len(cur) == 1, 'hardware-status: current build not found uniquely')
if len(cur) == 1:
    for fw, med in (('emmc_fip', 'emmc'), ('sd_fip', 'sd')):
        check(rel.get('firmware', {}).get(fw, {}).get('hardware_validation') == cur[0].get('media', {}).get(med, {}).get('c906l_heartbeat_validation'), f'hardware-status/release {fw} validation mismatch')
for path in ('docs/metadata/release.json', 'docs/metadata/version.json', 'docs/metadata/hardware-status.json'):
    s = open(path, encoding='utf-8').read()
    if 'https://corbian.corcor.org/release.json' in s or 'https://corbian.corcor.org/hardware-status.json' in s:
        errors.append(f'{path}: dead website metadata URL reference')
if errors:
    print('\n'.join('metadata: ' + e for e in errors), file=sys.stderr)
    sys.exit(1)
print('repo-check metadata: OK')
PY
then fail=1; fi

if [ "$fail" -ne 0 ]; then
  echo "repo-check: FAILED" >&2
  exit 1
fi
echo "repo-check: OK"
