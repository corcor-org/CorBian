#!/bin/sh
# SPDX-License-Identifier: LicenseRef-CPUL-1.0
# CorBian hardware smoke test runner (schema corbian-hw-smoke/1).
# Opt-in and read-only (non-destructive): runs diagnostic checks only, makes
# no system changes, starts/stops no services, runs no apt update and writes
# only the JSON report plus the optional text log.
# Explicit opt-in is required via --run or CORBIAN_HW_SMOKE=1.
set -eu

SCHEMA="corbian-hw-smoke/1"
SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
BOOTDIR="${CORBIAN_BOOT_DIR:-/boot}"
MEDIUM_FILE="${CORBIAN_IMAGE_MEDIUM_FILE:-/etc/corbian/image-medium}"

ALL_CHECKS='boot.id system.uname pkg.verify system.failed_units services.core net.usb_gadget apt.reach boot.contents medium.layout hw.c906l_mailbox hw.tpu'

usage_text() {
  cat <<'EOF'
Usage: corbian-hw-smoke.sh --run [options]
Opt-in, read-only hardware smoke test (non-destructive). Writes only the
JSON report (and the optional text log).

  --run             enable the opt-in (or set CORBIAN_HW_SMOKE=1)
  --report <path>   JSON report path (default /var/log/corbian/hw-smoke-<UTC>.json)
  --check <id>      run only this check (repeatable)
  --list            list check IDs and exit
  --json            print only the JSON document on stdout
  --log <path>      write the human-readable lines to this file
  -h, --help        show this help

Exit status: 0 no FAIL (WARN/SKIP allowed), 1 FAIL, 2 usage/opt-in error.
EOF
}

usage() {
  usage_text >&2
  exit 2
}

list_checks() {
  printf '%-20s %s\n' 'boot.id' 'boot_id plus uptime and boot timestamp'
  printf '%-20s %s\n' 'system.uname' 'kernel release and machine (expects riscv64)'
  printf '%-20s %s\n' 'pkg.verify' 'dpkg -V file verification (read-only)'
  printf '%-20s %s\n' 'system.failed_units' 'systemctl --failed list'
  printf '%-20s %s\n' 'services.core' 'sshd/ssh and systemd-networkd active state'
  printf '%-20s %s\n' 'net.usb_gadget' 'usb0 interface and IPv4 address'
  printf '%-20s %s\n' 'apt.reach' 'HEAD request against the CorBian apt InRelease'
  printf '%-20s %s\n' 'boot.contents' 'expected /boot files and fip.bin sha256'
  printf '%-20s %s\n' 'medium.layout' 'image medium value and mount layout'
  printf '%-20s %s\n' 'hw.c906l_mailbox' 'optional c906l mailbox ping tool'
  printf '%-20s %s\n' 'hw.tpu' 'optional /dev/cvi-tpu0 device node'
}

opt_in=0
json_only=0
list_only=0
report=""
logfile=""
selected=""

while [ $# -gt 0 ]; do
  case "$1" in
    --run) opt_in=1; shift ;;
    --json) json_only=1; shift ;;
    --list) list_only=1; shift ;;
    -h|--help) usage_text; exit 0 ;;
    --report)
      [ $# -ge 2 ] || usage
      report=$2; shift 2 ;;
    --log)
      [ $# -ge 2 ] || usage
      logfile=$2; shift 2 ;;
    --check)
      [ $# -ge 2 ] || usage
      cid=$2
      case " $ALL_CHECKS " in
        *" $cid "*) ;;
        *) printf 'unknown check: %s\n' "$cid" >&2; exit 2 ;;
      esac
      selected="$selected $cid"
      shift 2 ;;
    *) printf 'unknown argument: %s\n' "$1" >&2; usage ;;
  esac
done

if [ "$list_only" -eq 1 ]; then
  list_checks
  exit 0
fi

if [ "$opt_in" -ne 1 ] && [ "${CORBIAN_HW_SMOKE:-0}" != "1" ]; then
  printf 'error: opt-in required (use --run or CORBIAN_HW_SMOKE=1); the runner is read-only and non-destructive\n' >&2
  usage
fi

TO=""
if command -v timeout >/dev/null 2>&1; then
  TO=1
fi
to_run() {
  if [ -n "$TO" ]; then
    timeout 10 "$@"
  else
    "$@"
  fi
}

parse_medium() {
  mf=$1
  mv="unknown"
  if [ -r "$mf" ]; then
    raw=$(sed -n 's/^[[:space:]]*medium[[:space:]]*=[[:space:]]*//p' "$mf" 2>/dev/null | head -n 1 | tr -d '"\r' | sed 's/[[:space:]]*$//') || raw=""
    case "$raw" in
      sd|emmc) mv=$raw ;;
    esac
  fi
  printf '%s' "$mv"
}

host_boot_id=""
if [ -r /proc/sys/kernel/random/boot_id ]; then
  host_boot_id=$(tr -d ' \n\r' < /proc/sys/kernel/random/boot_id 2>/dev/null) || host_boot_id=""
fi
host_uname=$(to_run uname -srm 2>/dev/null) || host_uname="unknown"
host_medium=$(parse_medium "$MEDIUM_FILE")

je() {
  printf '%s' "$1" | tr -d '\000-\010\013\014\016-\037' | awk '{ gsub(/\\/, "\\\\"); gsub(/"/, "\\\""); printf "%s", $0 }'
}

nl='
'
pcount=0
wcount=0
fcount=0
scount=0
human=""
checks_json=""
jsep=""

record() {
  rid=$1
  rstatus=$2
  rdetail=$3
  rdetail=$(printf '%s' "$rdetail" | tr '\n\r\t' '   ' | tr -d '\001-\010\013-\037')
  case "$rstatus" in
    pass) pcount=$((pcount + 1)) ;;
    warn) wcount=$((wcount + 1)) ;;
    fail) fcount=$((fcount + 1)) ;;
    skip) scount=$((scount + 1)) ;;
  esac
  rup=$(printf '%s' "$rstatus" | tr 'a-z' 'A-Z')
  human="${human}${rup} ${rid} ${rdetail}${nl}"
  checks_json="${checks_json}${jsep}{\"id\":\"$(je "$rid")\",\"status\":\"${rstatus}\",\"detail\":\"$(je "$rdetail")\"}"
  jsep=","
}

run_check() {
  cid=$1
  st=skip
  dt=""
  case "$cid" in
    boot.id)
      if [ -n "$host_boot_id" ]; then
        uptime_s=$(awk '{print int($1)}' /proc/uptime 2>/dev/null) || uptime_s="?"
        btime=$(awk '$1=="btime"{print $2}' /proc/stat 2>/dev/null) || btime=""
        st=pass
        dt="boot_id=$host_boot_id uptime=${uptime_s}s btime=${btime:-unknown}"
      else
        st=fail
        dt="boot_id empty or unreadable"
      fi
      record "$cid" "$st" "$dt" ;;
    system.uname)
      rel=$(to_run uname -r 2>/dev/null) || rel=""
      mach=$(to_run uname -m 2>/dev/null) || mach=""
      if [ "$mach" = "riscv64" ]; then
        st=pass
        dt="kernel=$rel machine=$mach ($host_uname)"
      else
        st=warn
        dt="unexpected machine '$mach' kernel='$rel' ($host_uname)"
      fi
      record "$cid" "$st" "$dt" ;;
    pkg.verify)
      if command -v dpkg >/dev/null 2>&1; then
        rc=0
        out=$(to_run dpkg -V 2>&1) || rc=$?
        cnt=$(printf '%s\n' "$out" | awk 'NF{n++} END{print n+0}')
        if [ "$rc" -eq 0 ] && [ "$cnt" -eq 0 ]; then
          st=pass
          dt="dpkg -V clean"
        else
          st=warn
          dt="dpkg -V exit=$rc lines=$cnt: $(printf '%s\n' "$out" | awk 'NF' | awk 'NR<=3' | tr '\n' ';')"
        fi
      else
        st=skip
        dt="dpkg not found"
      fi
      record "$cid" "$st" "$dt" ;;
    system.failed_units)
      if command -v systemctl >/dev/null 2>&1; then
        rc=0
        out=$(to_run systemctl --failed --no-legend --plain 2>/dev/null) || rc=$?
        cnt=$(printf '%s\n' "$out" | awk 'NF{n++} END{print n+0}')
        if [ "$cnt" -gt 0 ]; then
          st=fail
          dt="$cnt failed unit(s): $(printf '%s\n' "$out" | awk 'NF{print $1}' | awk 'NR<=6' | tr '\n' ' ')"
        elif [ "$rc" -ne 0 ]; then
          st=skip
          dt="systemctl not operational (exit $rc)"
        else
          st=pass
          dt="no failed units"
        fi
      else
        st=skip
        dt="systemctl not found"
      fi
      record "$cid" "$st" "$dt" ;;
    services.core)
      if command -v systemctl >/dev/null 2>&1; then
        inactive=""
        details=""
        for u in ssh.service systemd-networkd.service; do
          s=$(to_run systemctl is-active "$u" 2>/dev/null) || true
          if [ "$s" != "active" ] && [ "$u" = "ssh.service" ]; then
            s2=$(to_run systemctl is-active sshd.service 2>/dev/null) || true
            if [ "$s2" = "active" ]; then
              s="active"
              u="sshd.service"
            fi
          fi
          if [ -z "$s" ]; then s="unknown"; fi
          details="$details $u=$s"
          if [ "$s" != "active" ]; then
            inactive="$inactive $u"
          fi
        done
        if [ -z "$inactive" ]; then
          st=pass
          dt="units active:$details"
        else
          st=warn
          dt="inactive:$inactive (${details# })"
        fi
      else
        st=skip
        dt="systemctl not found"
      fi
      record "$cid" "$st" "$dt" ;;
    net.usb_gadget)
      if [ -e /sys/class/net/usb0 ]; then
        if command -v ip >/dev/null 2>&1; then
          rc=0
          out=$(to_run ip -4 addr show usb0 2>/dev/null) || rc=$?
          addr=$(printf '%s\n' "$out" | awk '/inet /{print $2; exit}')
          if [ -n "$addr" ]; then
            st=pass
            dt="usb0 present IPv4=$addr"
          else
            st=warn
            dt="usb0 present but no IPv4 address (exit $rc)"
          fi
        else
          st=warn
          dt="usb0 present but ip command missing"
        fi
      else
        st=warn
        dt="/sys/class/net/usb0 missing"
      fi
      record "$cid" "$st" "$dt" ;;
    apt.reach)
      if command -v curl >/dev/null 2>&1; then
        rc=0
        code=$(to_run curl -sI --max-time 5 -o /dev/null -w '%{http_code}' https://corbian.corcor.org/apt/dists/trixie/InRelease 2>/dev/null) || rc=$?
        if [ "$code" = "200" ]; then
          st=pass
          dt="HTTP 200"
        else
          st=warn
          dt="HTTP ${code:-000} (exit $rc) offline or unreachable"
        fi
      else
        st=skip
        dt="curl not found"
      fi
      record "$cid" "$st" "$dt" ;;
    boot.contents)
      bmnt=""
      if command -v findmnt >/dev/null 2>&1; then
        bmnt=$(to_run findmnt -no SOURCE "$BOOTDIR" 2>/dev/null) || bmnt=""
      fi
      if [ -z "$bmnt" ]; then
        st=skip
        dt="$BOOTDIR not a mount point (findmnt)"
      else
        missing=""
        for bf in uInitrd boot.scr boot.cmd corbian.env fip.bin dtb/sophgo/sg2000-milkv-duo-s.dtb sophgo-storage.txt; do
          if [ ! -f "$BOOTDIR/$bf" ]; then
            missing="$missing $bf"
          fi
        done
        found=0
        for kf in "$BOOTDIR/Image" "$BOOTDIR"/vmlinuz*; do
          if [ -f "$kf" ]; then found=1; fi
        done
        if [ "$found" -ne 1 ]; then
          missing="$missing Image"
        fi
        sha=""
        if [ -f "$BOOTDIR/fip.bin" ] && command -v sha256sum >/dev/null 2>&1; then
          sha=$(sha256sum "$BOOTDIR/fip.bin" 2>/dev/null | awk '{print $1}') || sha=""
        fi
        if [ -n "$missing" ]; then
          st=warn
          dt="missing:$missing${sha:+ fip.bin_sha256=$sha}"
        else
          st=pass
          dt="all boot files present fip.bin_sha256=$sha"
        fi
      fi
      record "$cid" "$st" "$dt" ;;
    medium.layout)
      if command -v findmnt >/dev/null 2>&1; then
        root_info=$(to_run findmnt -no SOURCE,FSTYPE,UUID / 2>/dev/null) || root_info=""
        boot_info=$(to_run findmnt -no SOURCE,FSTYPE,UUID "$BOOTDIR" 2>/dev/null) || boot_info=""
      else
        root_info=""
        boot_info=""
      fi
      if [ -z "$root_info" ]; then
        st=warn
        dt="findmnt unavailable for / (medium=$host_medium)"
      else
        r_uuid=$(printf '%s' "$root_info" | awk '{print $3}')
        b_uuid=$(printf '%s' "$boot_info" | awk '{print $3}')
        dup=""
        if [ -n "$r_uuid" ] && [ -n "$b_uuid" ] && [ "$r_uuid" = "$b_uuid" ]; then
          dup=" duplicate_uuid=$r_uuid"
        fi
        dt="medium=$host_medium root='$root_info' boot='${boot_info:-none}'"
        if [ -n "$dup" ]; then
          st=warn
          dt="$dt$dup"
        elif [ "$host_medium" = "unknown" ]; then
          st=warn
          dt="$dt image-medium unknown"
        else
          st=pass
        fi
      fi
      record "$cid" "$st" "$dt" ;;
    hw.c906l_mailbox)
      pingcmd="${CORBIAN_MAILBOX_PING:-}"
      if [ -z "$pingcmd" ]; then
        if command -v corbian-mailbox-ping >/dev/null 2>&1; then
          pingcmd=$(command -v corbian-mailbox-ping)
        elif [ -x "$SCRIPT_DIR/corbian-mailbox-ping" ]; then
          pingcmd="$SCRIPT_DIR/corbian-mailbox-ping"
        fi
      fi
      if [ -z "$pingcmd" ]; then
        st=skip
        dt="corbian-mailbox-ping not found"
      elif [ ! -x "$pingcmd" ]; then
        st=skip
        dt="corbian-mailbox-ping not executable: $pingcmd"
      else
        rc=0
        out=$(to_run "$pingcmd" 2>&1) || rc=$?
        first=$(printf '%s\n' "$out" | awk 'NF{print; exit}')
        if [ "$rc" -eq 0 ]; then
          st=pass
          dt="exit 0${first:+: $first}"
        else
          st=warn
          dt="exit $rc${first:+: $first}"
        fi
      fi
      record "$cid" "$st" "$dt" ;;
    hw.tpu)
      if [ -e /dev/cvi-tpu0 ]; then
        st=pass
        dt="/dev/cvi-tpu0 present"
      else
        st=skip
        dt="optional /dev/cvi-tpu0 missing"
      fi
      record "$cid" "$st" "$dt" ;;
    *)
      record "$cid" "skip" "unknown check" ;;
  esac
}

for cid in $ALL_CHECKS; do
  if [ -z "$selected" ]; then
    run_check "$cid"
  else
    case " $selected " in
      *" $cid "*) run_check "$cid" ;;
    esac
  fi
done

utc_stamp=$(date -u +%Y%m%dT%H%M%SZ)
gen_at=$(date -u +%Y-%m-%dT%H:%M:%SZ)
default_dir="${CORBIAN_HW_SMOKE_DIR:-/var/log/corbian}"

if [ -z "$report" ]; then
  fallback="${TMPDIR:-/tmp}"
  if [ -d "$default_dir" ] && [ -w "$default_dir" ]; then
    report="$default_dir/hw-smoke-$utc_stamp.json"
  elif [ -d "$fallback" ] && [ -w "$fallback" ]; then
    report="$fallback/hw-smoke-$utc_stamp.json"
  else
    mkdir -p "$default_dir" 2>/dev/null || true
    if [ -d "$default_dir" ] && [ -w "$default_dir" ]; then
      report="$default_dir/hw-smoke-$utc_stamp.json"
    else
      report="$fallback/hw-smoke-$utc_stamp.json"
    fi
  fi
fi

json=$(printf '{"schema":"%s","generated_at":"%s","host":{"boot_id":"%s","uname":"%s","medium":"%s"},"opt_in":true,"destructive":false,"summary":{"pass":%d,"warn":%d,"fail":%d,"skip":%d},"checks":[%s]}' \
  "$SCHEMA" "$(je "$gen_at")" "$(je "$host_boot_id")" "$(je "$host_uname")" "$(je "$host_medium")" \
  "$pcount" "$wcount" "$fcount" "$scount" "$checks_json")

if command -v jq >/dev/null 2>&1; then
  jq_out=$(printf '%s' "$json" | jq -c . 2>/dev/null) || jq_out=""
  if [ -n "$jq_out" ]; then
    json=$jq_out
  fi
fi

report_dir=$(dirname -- "$report")
if [ ! -d "$report_dir" ]; then
  mkdir -p "$report_dir" 2>/dev/null || true
fi
if ! printf '%s\n' "$json" > "$report" 2>/dev/null; then
  printf 'error: cannot write report: %s\n' "$report" >&2
  exit 1
fi

if [ -n "$logfile" ]; then
  if ! printf '%s' "$human" > "$logfile" 2>/dev/null; then
    printf 'warning: cannot write log: %s\n' "$logfile" >&2
  fi
fi

if [ "$json_only" -eq 1 ]; then
  printf '%s\n' "$json"
else
  printf '%s' "$human"
  printf 'Summary: pass=%d warn=%d fail=%d skip=%d\n' "$pcount" "$wcount" "$fcount" "$scount"
  printf 'Report: %s\n' "$report"
  if [ -n "$logfile" ]; then
    printf 'Log: %s\n' "$logfile"
  fi
fi

if [ "$fcount" -ne 0 ]; then
  exit 1
fi
exit 0
