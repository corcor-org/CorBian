#!/bin/sh
# SPDX-License-Identifier: LicenseRef-CPUL-1.0
# Rebrand the board login experience to CorBian and show standard system stats
# (raw 1/5/15-minute load averages instead of a percentage).
# Run as root on the board. Backs up all modified files first.
set -eu

if [ "${1:-}" != "--i-understand" ]; then
  echo "ABORT: requires --i-understand (modifies /etc on the board)." >&2
  exit 2
fi
[ "$(id -u)" = 0 ] || { echo "must run as root" >&2; exit 1; }

TS="$(date -u +%Y%m%dT%H%M%SZ)"
BK="/root/backup-corbian-branding-$TS"
mkdir -p "$BK/motd.d" "$BK/apt-sources"
for f in /etc/os-release /etc/issue /etc/issue.net /etc/default/armbian-motd /etc/motd; do
  [ -e "$f" ] && cp -a "$f" "$BK/" || true
done
[ -d /etc/update-motd.d ] && cp -a /etc/update-motd.d/. "$BK/motd.d/" 2>/dev/null || true
[ -d /etc/apt/sources.list.d ] && cp -a /etc/apt/sources.list.d/. "$BK/apt-sources/" 2>/dev/null || true

cat > /etc/corbian-release <<'EOF'
CORBIAN_VERSION="0.2.0-rc"
CORBIAN_BASE="Debian 13 (trixie)"
CORBIAN_TARGET="Milk-V Duo S (Sophgo SG2000, RISC-V 64-bit)"
EOF
chmod 0644 /etc/corbian-release

# CorBian login banner and system summary
cat > /etc/update-motd.d/50-corbian <<'EOS'
#!/bin/sh
# CorBian dynamic login message.
[ -r /etc/corbian-release ] && . /etc/corbian-release
: "${CORBIAN_VERSION:=0.2.0-rc}"
C_RED='\033[38;2;152;0;32m'
C_BOLD='\033[1m'
C_GREEN='\033[0;92m'
C_YELLOW='\033[1;33m'
C_DIM='\033[0;90m'
C_RESET='\033[0m'

printf '%b' "$C_RED"
if command -v figlet >/dev/null 2>&1; then
  figlet -f small " CorBian" 2>/dev/null || printf ' CorBian\n'
else
  printf ' CorBian\n'
fi
printf '%b\n' "$C_RESET"

KNAME="$(uname -r)"
CHANNEL="stable"
case "$KNAME" in *xtheadvector*) CHANNEL="experimental XTheadVector (opt-in)" ;; esac
KPKG="$(awk '{print $2" "$3}' /var/lib/corbian/active-image 2>/dev/null || true)"
[ -n "$KPKG" ] || KPKG="$KNAME"

AKERNEL="$(awk '{print $2}' /var/lib/corbian/active-image 2>/dev/null || true)"
REBOOT_NOTE=""
[ -n "$AKERNEL" ] && [ "$AKERNEL" != "$KNAME" ] && REBOOT_NOTE=" - reboot pending"

printf ' %bCorBian %s%b - Debian 13 (trixie) - Milk-V Duo S (SG2000, riscv64)\n' "$C_BOLD" "$CORBIAN_VERSION" "$C_RESET"
printf ' Kernel:    %b%s%b  (%s)%s\n' "$C_GREEN" "$KNAME" "$C_RESET" "$CHANNEL" "$REBOOT_NOTE"
printf ' Boot pkg:  %s\n' "$KPKG"

HW=""
EXT="$(tr -d '\000' < /proc/device-tree/cpus/cpu@0/riscv,isa-extensions 2>/dev/null || true)"
case "$EXT" in *xtheadvector*) HW="$HW XTheadVector(VLEN 128)" ;; esac
[ -c /dev/cvi-tpu0 ] && HW="$HW TPU(/dev/cvi-tpu0)"
[ -c /dev/cvi-rtos-cmdqu ] && HW="$HW C906L-mailbox(/dev/cvi-rtos-cmdqu)"
[ -d /sys/class/net/wlan0 ] && HW="$HW WLAN(wlan0)"
[ -n "$HW" ] && printf ' Hardware:  %s\n' "${HW# }"

set -- $(cat /proc/loadavg)
L1="$1"; L5="$2"; L15="$3"
CPUS="$(nproc 2>/dev/null || getconf _NPROCESSORS_ONLN 2>/dev/null || echo 1)"
UP_S="$(cut -d. -f1 /proc/uptime)"
D=$((UP_S / 86400)); H=$(((UP_S % 86400) / 3600)); M=$(((UP_S % 3600) / 60))
if [ "$D" -gt 0 ]; then UP="${D}d ${H}h ${M}m"; elif [ "$H" -gt 0 ]; then UP="${H}h ${M}m"; else UP="${M}m"; fi

MEM_TOTAL="$(awk '/^MemTotal:/{print $2}' /proc/meminfo)"
MEM_AVAIL="$(awk '/^MemAvailable:/{print $2}' /proc/meminfo)"
MEM_PCT=0
[ -n "$MEM_TOTAL" ] && [ "$MEM_TOTAL" -gt 0 ] && MEM_PCT=$(((MEM_TOTAL - MEM_AVAIL) * 100 / MEM_TOTAL))
MEM_MIB=$((MEM_TOTAL / 1024))

ROOT_PCT="$(df -P / 2>/dev/null | awk 'NR==2{gsub("%","",$5); print $5}')"
ROOT_TOTAL="$(df -Ph / 2>/dev/null | awk 'NR==2{print $2}')"
TEMP="n/a"
for z in /sys/class/thermal/thermal_zone*/temp; do
  [ -r "$z" ] || continue
  v="$(cat "$z" 2>/dev/null || true)"
  case "$v" in ''|*[!0-9]*) continue ;; esac
  if [ "$TEMP" = "n/a" ] || [ "$((v / 1000))" -gt "$TEMP" ]; then TEMP="$((v / 1000))"; fi
done

IP4="$(ip -4 -o addr show scope global 2>/dev/null | awk '{print $4}' | head -1 | cut -d/ -f1)"
printf '\n %bPerformance:%b\n' "$C_BOLD" "$C_RESET"
printf ' Load average:  %b%s, %s, %s%b (%s CPU; 1/5/15 min)\n' "$C_GREEN" "$L1" "$L5" "$L15" "$C_RESET" "$CPUS"
printf ' Uptime:        %b%s%b    CPU temp: %s C\n' "$C_GREEN" "$UP" "$C_RESET" "$TEMP"
printf ' Memory:        %b%s%%%b of %s MiB    Disk /: %b%s%%%b of %s\n' "$C_GREEN" "$MEM_PCT" "$C_RESET" "$MEM_MIB" "$C_GREEN" "${ROOT_PCT:-?}" "$C_RESET" "${ROOT_TOTAL:-?}"
[ -n "$IP4" ] && printf ' IPv4:          %b%s%b\n' "$C_GREEN" "$IP4" "$C_RESET"

printf '\n %bCommands:%b\n\n' "$C_DIM" "$C_RESET"
if command -v corbian-update >/dev/null 2>&1; then
  printf '  Update check   : %bsudo corbian-update check%b\n' "$C_YELLOW" "$C_RESET"
fi
printf '  Active kernel  : %bcat /var/lib/corbian/active-image%b\n' "$C_YELLOW" "$C_RESET"
printf '  APT repository : %bapt-cache policy corbian-linux-image-%s%b\n' "$C_YELLOW" "$KNAME" "$C_RESET"
EOS
chmod 0755 /etc/update-motd.d/50-corbian

# Disable all previous (Armbian / other) MOTD fragments; keep backups.
mkdir -p "$BK/motd-disabled"
for f in /etc/update-motd.d/*; do
  [ -e "$f" ] || continue
  case "$f" in */50-corbian) continue ;; esac
  mv "$f" "$BK/motd-disabled/" 2>/dev/null || true
done
if [ -f /etc/default/armbian-motd ]; then
  DISABLE_LIST='MOTD_DISABLE="clear header ap-info ip-info containers-info sysinfo tips commands kernel-switch luks-rekey autoreboot-warn"'
  if grep -q '^MOTD_DISABLE=' /etc/default/armbian-motd; then
    sed -i "s|^MOTD_DISABLE=.*|$DISABLE_LIST|" /etc/default/armbian-motd
  else
    printf '\n%s\n' "$DISABLE_LIST" >> /etc/default/armbian-motd
  fi
fi

# Identity files
DVER="$(cat /etc/debian_version 2>/dev/null || echo 13.8)"
cat > /etc/os-release <<EOF
PRETTY_NAME="CorBian 0.2.0-rc (Debian 13 trixie)"
NAME="CorBian"
VERSION_ID="13"
VERSION="13 (trixie)"
VERSION_CODENAME=trixie
ID=debian
ID_LIKE=debian
DEBIAN_VERSION_FULL="$DVER"
HOME_URL="https://corbian.corcor.org/"
SUPPORT_URL="https://github.com/corcor-org/CorBian/issues"
BUG_REPORT_URL="https://github.com/corcor-org/CorBian/issues"
EOF
chmod 0644 /etc/os-release
cat > /etc/issue <<'EOF'
CorBian 0.2.0-rc (Debian 13 trixie) \l
EOF
printf 'CorBian 0.2.0-rc (Debian 13 trixie)\n' > /etc/issue.net
chmod 0644 /etc/issue /etc/issue.net

# Disable Armbian package repositories on the CorBian board (backed up above).
for s in /etc/apt/sources.list.d/armbian.sources /etc/apt/sources.list.d/armbian-config.sources; do
  if [ -f "$s" ]; then
    mv "$s" "$BK/$(basename "$s").disabled"
  fi
done

# Refresh the dynamic MOTD now and verify.
if [ -x /usr/sbin/update-motd ]; then
  /usr/sbin/update-motd 2>/dev/null || /etc/update-motd.d/50-corbian > /run/motd.dynamic
else
  /etc/update-motd.d/50-corbian > /run/motd.dynamic
fi
chmod 0644 /run/motd.dynamic

echo "CorBian branding installed. Backup: $BK"
echo "--- MOTD preview ---"
cat /run/motd.dynamic
