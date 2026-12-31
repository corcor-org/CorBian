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
FIPFW_DIR="${CORBIAN_FIP_FIRMWARE_DIR:-/usr/lib/corbian/firmware}"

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

Environment:
  CORBIAN_HW_SMOKE=1                opt-in without --run
  CORBIAN_HW_SMOKE_TIMEOUT=<sec>    default per-command timeout (10)
  CORBIAN_HW_SMOKE_PKG_TIMEOUT=<s>  dpkg -V timeout in seconds (60)
  CORBIAN_HW_SMOKE_DIR=<dir>        default report directory (/var/log/corbian)
  CORBIAN_BOOT_DIR=<dir>            boot directory (default /boot)
  CORBIAN_IMAGE_MEDIUM_FILE=<path>  image-medium file
  CORBIAN_FIP_FIRMWARE_DIR=<dir>    fip hash directory (/usr/lib/corbian/firmware)

Timeout handling: a command that exits 124 (timeout) is reported as WARN with
"timeout" in the detail. If the timeout binary itself is missing, all
command-based checks are reported as SKIP (boot.id and hw.tpu still run).

Exit status: 0 no FAIL (WARN/SKIP allowed), 1 FAIL, 2 usage/opt-in error,
3 report write error (a log write error is only a warning).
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
  printf '%-20s %s\n' 'boot.contents' 'non-empty /boot files plus fip.bin hash check'
  printf '%-20s %s\n' 'medium.layout' 'image-medium keys vs mounts, env and storage'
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
sanitize_timeout() {
  case "$1" in
    ''|*[!0-9]*|0) printf '%s' "$2" ;;
    *) printf '%s' "$1" ;;
  esac
}
TMO_DEFAULT=$(sanitize_timeout "${CORBIAN_HW_SMOKE_TIMEOUT:-}" 10)
TMO_PKG=$(sanitize_timeout "${CORBIAN_HW_SMOKE_PKG_TIMEOUT:-}" 60)
check_timeout() {
  case "$1" in
    pkg.verify) printf '%s' "$TMO_PKG" ;;
    *) printf '%s' "$TMO_DEFAULT" ;;
  esac
}
to_run() {
  tr_tmo=$1
  shift
  if [ -n "$TO" ]; then
    timeout "$tr_tmo" "$@"
  else
    "$@"
  fi
}

# Parse /etc/corbian/image-medium (medium, root_uuid, boot_fat_uuid,
# fip_medium) into im_* globals. Missing/unreadable file sets im_ok=0.
im_ok=0
im_medium="unknown"
im_root=""
im_fat=""
im_fip=""
parse_image_medium() {
  im_ok=0
  im_medium="unknown"
  im_root=""
  im_fat=""
  im_fip=""
  [ -r "$MEDIUM_FILE" ] || return 0
  im_ok=1
  while IFS= read -r line || [ -n "$line" ]; do
    line=$(printf '%s' "$line" | tr -d '"\r')
    key=$(printf '%s' "${line%%=*}" | sed 's/^[[:space:]]*//; s/[[:space:]]*$//')
    val=$(printf '%s' "${line#*=}" | sed 's/^[[:space:]]*//; s/[[:space:]]*$//')
    case "$key" in
      medium) im_medium=$val ;;
      root_uuid) im_root=$val ;;
      boot_fat_uuid) im_fat=$val ;;
      fip_medium) im_fip=$val ;;
    esac
  done < "$MEDIUM_FILE"
  case "$im_medium" in
    sd|emmc) ;;
    *) im_medium="unknown" ;;
  esac
}

host_boot_id=""
if [ -r /proc/sys/kernel/random/boot_id ]; then
  host_boot_id=$(tr -d ' \n\r' < /proc/sys/kernel/random/boot_id 2>/dev/null) || host_boot_id=""
fi
if [ -n "$TO" ]; then
  host_uname=$(to_run "$TMO_DEFAULT" uname -srm 2>/dev/null) || host_uname="unknown"
else
  host_uname="unknown"
fi
parse_image_medium
host_medium=$im_medium

# Deterministic JSON string escaper (POSIX awk, byte-wise): escapes backslash,
# double quote, TAB/CR/LF and control bytes < 0x20 / 0x7f as \uXXXX.
je() {
  printf '%s' "$1" | LC_ALL=C awk '
    BEGIN {
      for (i = 1; i <= 255; i++) ord[sprintf("%c", i)] = i
      out = ""
      first = 1
    }
    {
      if (!first) out = out "\\n"
      first = 0
      line = $0
      n = length(line)
      for (i = 1; i <= n; i++) {
        c = substr(line, i, 1)
        o = ord[c]
        if (c == "\\") out = out "\\\\"
        else if (c == "\"") out = out "\\\""
        else if (o == 9) out = out "\\t"
        else if (o == 13) out = out "\\r"
        else if (o != "" && (o < 32 || o == 127)) out = out sprintf("\\u%04x", o)
        else out = out c
      }
    }
    END { printf "%s", out }
  '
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
  cto=$(check_timeout "$cid")
  case "$cid" in
    boot.id|hw.tpu) ;;
    *)
      if [ -z "$TO" ]; then
        record "$cid" "skip" "timeout binary not found; check not run"
        return 0
      fi ;;
  esac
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
      rel=$(to_run "$cto" uname -r 2>/dev/null) || rel=""
      mach=$(to_run "$cto" uname -m 2>/dev/null) || mach=""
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
        out=$(to_run "$cto" dpkg -V 2>&1) || rc=$?
        cnt=$(printf '%s\n' "$out" | awk 'NF{n++} END{print n+0}')
        if [ "$rc" -eq 124 ]; then
          st=warn
          dt="timeout after ${cto}s (dpkg -V exit 124)"
        elif [ "$rc" -eq 0 ] && [ "$cnt" -eq 0 ]; then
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
        out=$(to_run "$cto" systemctl --failed --no-legend --plain 2>/dev/null) || rc=$?
        cnt=$(printf '%s\n' "$out" | awk 'NF{n++} END{print n+0}')
        if [ "$rc" -eq 124 ]; then
          st=warn
          dt="timeout after ${cto}s (systemctl --failed exit 124)"
        elif [ "$cnt" -gt 0 ]; then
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
          urc=0
          s=$(to_run "$cto" systemctl is-active "$u" 2>/dev/null) || urc=$?
          if [ "$urc" -eq 124 ]; then s="timeout"; fi
          if [ "$s" != "active" ] && [ "$u" = "ssh.service" ]; then
            s2rc=0
            s2=$(to_run "$cto" systemctl is-active sshd.service 2>/dev/null) || s2rc=$?
            if [ "$s2rc" -eq 124 ]; then s2="timeout"; fi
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
          out=$(to_run "$cto" ip -4 addr show usb0 2>/dev/null) || rc=$?
          addr=$(printf '%s\n' "$out" | awk '/inet /{print $2; exit}')
          if [ "$rc" -eq 124 ]; then
            st=warn
            dt="timeout after ${cto}s (ip addr show usb0 exit 124)"
          elif [ -n "$addr" ]; then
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
        code=$(to_run "$cto" curl -sI --max-time 5 -o /dev/null -w '%{http_code}' https://corbian.corcor.org/apt/dists/trixie/InRelease 2>/dev/null) || rc=$?
        if [ "$code" = "200" ]; then
          st=pass
          dt="HTTP 200"
        elif [ "$rc" -eq 124 ]; then
          st=warn
          dt="timeout after ${cto}s (curl exit 124)"
        else
          st=warn
          dt="HTTP ${code:-000} (exit $rc) offline or unreachable"
        fi
      else
        st=skip
        dt="curl not found"
      fi
      record "$cid" "$st" "$dt" ;;
    # Boot payload list: uInitrd boot.scr boot.cmd corbian.env fip.bin
    # dtb/sophgo/sg2000-milkv-duo-s.dtb sophgo-storage.txt, plus at least one
    # non-empty kernel image (Image or vmlinuz*). Every listed file must exist
    # and be non-empty. fip.bin is checked against the packaged hash file
    # fip-duos-<fip_medium>.sha256 when present.
    boot.contents)
      bmnt=""
      brc=0
      if command -v findmnt >/dev/null 2>&1; then
        bmnt=$(to_run "$cto" findmnt -no SOURCE "$BOOTDIR" 2>/dev/null) || brc=$?
      else
        brc=127
      fi
      if [ "$brc" -eq 124 ]; then
        st=warn
        dt="timeout after ${cto}s (findmnt $BOOTDIR exit 124)"
      elif [ "$brc" -eq 127 ]; then
        st=skip
        dt="findmnt not found"
      elif [ -z "$bmnt" ]; then
        st=skip
        dt="$BOOTDIR not a mount point (findmnt)"
      else
        missing=""
        empty=""
        for bf in uInitrd boot.scr boot.cmd corbian.env fip.bin dtb/sophgo/sg2000-milkv-duo-s.dtb sophgo-storage.txt; do
          if [ ! -f "$BOOTDIR/$bf" ]; then
            missing="$missing $bf"
          elif [ ! -s "$BOOTDIR/$bf" ]; then
            empty="$empty $bf"
          fi
        done
        kfound=0
        kempty=0
        for kf in "$BOOTDIR/Image" "$BOOTDIR"/vmlinuz*; do
          if [ -f "$kf" ]; then
            if [ -s "$kf" ]; then kfound=1; else kempty=1; fi
          fi
        done
        if [ "$kfound" -ne 1 ]; then
          if [ "$kempty" -eq 1 ]; then
            empty="$empty Image"
          else
            missing="$missing Image"
          fi
        fi
        sha=""
        if [ -s "$BOOTDIR/fip.bin" ] && command -v sha256sum >/dev/null 2>&1; then
          sharaw=$(to_run "$cto" sha256sum "$BOOTDIR/fip.bin" 2>/dev/null) || sharaw=""
          sha=$(printf '%s' "$sharaw" | awk '{print $1}')
        fi
        hfail=""
        hwarn=""
        hok=""
        if [ -s "$BOOTDIR/fip.bin" ]; then
          if [ -z "$sha" ]; then
            hwarn="fip.bin sha256 unavailable"
          else
            fipmed=$im_fip
            if [ -z "$fipmed" ]; then fipmed=$host_medium; fi
            case "$fipmed" in
              sd|emmc)
                hsrc=""
                for hf in "$FIPFW_DIR/fip-duos-$fipmed.sha256" "$FIPFW_DIR/fip-duos-$fipmed.bin.sha256"; do
                  if [ -f "$hf" ]; then hsrc=$hf; break; fi
                done
                if [ -z "$hsrc" ]; then
                  hwarn="fip hash source missing for $fipmed"
                else
                  exp=$(awk 'NF{print tolower($1); exit}' "$hsrc" 2>/dev/null) || exp=""
                  if [ -z "$exp" ]; then
                    hwarn="fip hash source empty: $hsrc"
                  elif [ "$exp" != "$sha" ]; then
                    hfail="fip.bin sha256 mismatch (got $sha expected $exp)"
                  else
                    hok="fip.bin hash ok ($hsrc)"
                  fi
                fi ;;
              *)
                hwarn="fip_medium unknown; fip.bin hash not verified" ;;
            esac
          fi
        fi
        dt=""
        if [ -n "$missing" ]; then dt="missing:$missing"; fi
        if [ -n "$empty" ]; then dt="${dt:+$dt }empty:$empty"; fi
        if [ -n "$hfail" ]; then dt="${dt:+$dt }$hfail"; fi
        if [ -n "$hwarn" ]; then dt="${dt:+$dt }$hwarn"; fi
        if [ -n "$hok" ]; then dt="${dt:+$dt }$hok"; fi
        if [ -n "$sha" ]; then dt="${dt:+$dt }fip.bin_sha256=$sha"; fi
        if [ -n "$missing" ] || [ -n "$empty" ] || [ -n "$hfail" ]; then
          st=fail
        elif [ -n "$hwarn" ]; then
          st=warn
        else
          st=pass
          dt="all boot files present; $dt"
        fi
      fi
      record "$cid" "$st" "$dt" ;;
    # image-medium keys (medium, root_uuid, boot_fat_uuid, fip_medium) are
    # checked against the live root and /boot mounts, /boot/corbian.env
    # (rootdev=UUID=...) and /boot/sophgo-storage.txt. Any contradiction
    # (UUID or medium mismatch, duplicate UUID) is FAIL. Missing image-medium,
    # an unreadable helper file or /boot not being a separate mount is WARN.
    medium.layout)
      if ! command -v findmnt >/dev/null 2>&1; then
        st=warn
        dt="findmnt not found (medium=$host_medium)"
      else
        rrc=0
        root_line=$(to_run "$cto" findmnt -rn -o SOURCE,TARGET,FSTYPE,UUID / 2>/dev/null) || rrc=$?
        if [ "$rrc" -eq 124 ]; then root_line=""; fi
        mrc=0
        boot_line=$(to_run "$cto" findmnt -rn -o SOURCE,TARGET,FSTYPE,UUID --mountpoint "$BOOTDIR" 2>/dev/null) || mrc=$?
        if [ "$mrc" -eq 124 ]; then boot_line=""; fi
        if [ "$rrc" -eq 124 ]; then
          st=warn
          dt="findmnt timeout after ${cto}s for / (medium=$host_medium)"
        elif [ -z "$root_line" ]; then
          st=warn
          dt="findmnt unavailable for / (medium=$host_medium)"
        else
          r_uuid=$(printf '%s' "$root_line" | awk '{print $4}')
          boot_mounted=0
          b_uuid=""
          if [ "$mrc" -eq 124 ]; then
            boot_to=1
          else
            boot_to=0
            if [ -n "$boot_line" ]; then
              boot_mounted=1
              b_uuid=$(printf '%s' "$boot_line" | awk '{print $4}')
            fi
          fi
          m_fail=""
          m_warn=""
          if [ "$boot_to" -eq 1 ]; then
            m_warn="${m_warn:+$m_warn; }findmnt timeout for $BOOTDIR"
          elif [ "$boot_mounted" -eq 0 ]; then
            m_warn="${m_warn:+$m_warn; }$BOOTDIR not a separate mount, boot_fat_uuid not verified"
          fi
          if [ -z "$r_uuid" ]; then
            m_warn="${m_warn:+$m_warn; }root UUID unavailable"
          fi
          if [ "$im_ok" -eq 0 ]; then
            m_warn="${m_warn:+$m_warn; }image-medium unreadable"
          else
            if [ "$im_medium" = "unknown" ]; then
              m_warn="${m_warn:+$m_warn; }image-medium medium unknown"
            fi
            if [ -z "$im_root" ] || [ -z "$im_fat" ] || [ -z "$im_fip" ]; then
              m_warn="${m_warn:+$m_warn; }image-medium keys incomplete"
            fi
            if [ "$im_medium" != "unknown" ] && [ "$im_fip" != "$im_medium" ]; then
              m_fail="${m_fail:+$m_fail; }fip_medium '$im_fip' != medium '$im_medium'"
            fi
            if [ -n "$im_root" ] && [ -n "$r_uuid" ] && [ "$im_root" != "$r_uuid" ]; then
              m_fail="${m_fail:+$m_fail; }root_uuid mismatch (image=$im_root actual=$r_uuid)"
            fi
            if [ "$boot_mounted" -eq 1 ]; then
              if [ -n "$im_fat" ] && [ "$im_fat" != "$b_uuid" ]; then
                m_fail="${m_fail:+$m_fail; }boot_fat_uuid mismatch (image=$im_fat actual=$b_uuid)"
              fi
              if [ -n "$b_uuid" ] && [ "$b_uuid" = "$r_uuid" ]; then
                m_fail="${m_fail:+$m_fail; }duplicate_uuid=$r_uuid"
              fi
            fi
          fi
          if [ ! -r "$BOOTDIR/corbian.env" ]; then
            m_warn="${m_warn:+$m_warn; }$BOOTDIR/corbian.env unreadable"
          else
            rdev=$(sed -n 's/^[[:space:]]*rootdev=UUID=//p' "$BOOTDIR/corbian.env" 2>/dev/null | head -n 1 | tr -d '"\r' | sed 's/[[:space:]]*$//')
            if [ -z "$rdev" ]; then
              m_warn="${m_warn:+$m_warn; }corbian.env rootdev missing"
            elif [ -n "$r_uuid" ] && [ "$rdev" != "$r_uuid" ]; then
              m_fail="${m_fail:+$m_fail; }corbian.env rootdev mismatch (env=$rdev actual=$r_uuid)"
            fi
          fi
          if [ ! -r "$BOOTDIR/sophgo-storage.txt" ]; then
            m_warn="${m_warn:+$m_warn; }$BOOTDIR/sophgo-storage.txt unreadable"
          else
            stmed=$(tr -d '\r\n' < "$BOOTDIR/sophgo-storage.txt" 2>/dev/null | sed 's/^[[:space:]]*//; s/[[:space:]]*$//')
            if [ -z "$stmed" ]; then
              m_warn="${m_warn:+$m_warn; }sophgo-storage.txt empty"
            elif [ "$im_medium" != "unknown" ] && [ "$stmed" != "$im_medium" ]; then
              m_fail="${m_fail:+$m_fail; }sophgo-storage '$stmed' != medium '$im_medium'"
            fi
          fi
          dt="medium=$host_medium root='$root_line' boot='${boot_line:-none}'"
          if [ -n "$m_fail" ]; then
            st=fail
            dt="$dt FAIL: $m_fail"
          elif [ -n "$m_warn" ]; then
            st=warn
            dt="$dt WARN: $m_warn"
          else
            st=pass
            dt="$dt image-medium matches mounts"
          fi
          if [ -n "$m_fail" ] && [ -n "$m_warn" ]; then
            dt="$dt; WARN: $m_warn"
          fi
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
        out=$(to_run "$cto" "$pingcmd" 2>&1) || rc=$?
        first=$(printf '%s\n' "$out" | awk 'NF{print; exit}')
        if [ "$rc" -eq 124 ]; then
          st=warn
          dt="timeout after ${cto}s (corbian-mailbox-ping exit 124)"
        elif [ "$rc" -eq 0 ]; then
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
  exit 3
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
