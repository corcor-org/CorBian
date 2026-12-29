#!/bin/sh
# SPDX-License-Identifier: LicenseRef-CPUL-1.0
# CorBian dynamic login MOTD: brand wordmark and live system values.
case $- in *i*) ;; *) return 0 2>/dev/null || exit 0 ;; esac
[ -t 1 ] || return 0 2>/dev/null || exit 0

ESC=$(printf '\033')
RESET="${ESC}[0m"
BOLD="${ESC}[1m"

RED="${ESC}[31m"
GREEN="${ESC}[32m"
YELLOW="${ESC}[33m"
BLUE="${ESC}[34m"
MAGENTA="${ESC}[35m"
CYAN="${ESC}[36m"
WHITE="${ESC}[97m"
GRAY="${ESC}[90m"
LOGO_COR="${ESC}[1;38;2;240;240;240m"
LOGO_BIAN="${ESC}[1;38;2;205;20;55m"

CORBIAN_VERSION="0.2.0-rc"
[ -r /etc/corbian-release ] && . /etc/corbian-release

HOST="$(uname -n 2>/dev/null || echo corbian)"
OS_NAME="$(. /etc/os-release 2>/dev/null; printf '%s' "${PRETTY_NAME:-Debian GNU/Linux 13 (trixie)}")"
KERNEL="$(uname -r 2>/dev/null)"
CHANNEL="stable"
case "$KERNEL" in *xtheadvector*) CHANNEL="experimental XTheadVector" ;; esac
KPKG="$(awk '{print $2" "$3}' /var/lib/corbian/active-image 2>/dev/null || true)"
[ -n "$KPKG" ] || KPKG="$KERNEL"
UPTIME_VALUE="$(uptime -p 2>/dev/null | sed 's/^up //')"
[ -n "$UPTIME_VALUE" ] || UPTIME_VALUE="$(cut -d. -f1 /proc/uptime 2>/dev/null || echo 0)s"
MEMORY_VALUE="$(free -m 2>/dev/null | awk '/^Mem:/ {printf "%s / %s MiB", $3, $2}')"
[ -n "$MEMORY_VALUE" ] || MEMORY_VALUE="n/a"
DISK_VALUE="$(df -h / 2>/dev/null | awk 'NR==2 {printf "%s / %s (%s)", $3, $2, $5}')"
[ -n "$DISK_VALUE" ] || DISK_VALUE="n/a"
IPV4_VALUE="$(ip -4 addr show scope global 2>/dev/null | awk '/inet / {print $2}' | cut -d/ -f1 | paste -sd ',' - | sed 's/,/, /g')"
[ -n "$IPV4_VALUE" ] || IPV4_VALUE="none"
CPU_TEMP="$(awk '{printf "%.0f C", $1 / 1000}' /sys/class/thermal/thermal_zone0/temp 2>/dev/null)"
[ -n "$CPU_TEMP" ] || CPU_TEMP="n/a"

# Per-CPU utilisation from two /proc/stat samples (0.25 s apart).
CPU_PCT=""
_tmp_cpu="$(mktemp -d 2>/dev/null || true)"
if [ -n "$_tmp_cpu" ]; then
    awk '/^cpu[0-9]+ /{tot=$2+$3+$4+$5+$6+$7+$8+$9; idle=$5+$6; print $1, tot, idle}' /proc/stat > "$_tmp_cpu/a" 2>/dev/null || true
    sleep 0.25
    awk '/^cpu[0-9]+ /{tot=$2+$3+$4+$5+$6+$7+$8+$9; idle=$5+$6; print $1, tot, idle}' /proc/stat > "$_tmp_cpu/b" 2>/dev/null || true
    if [ -s "$_tmp_cpu/a" ] && [ -s "$_tmp_cpu/b" ]; then
        CPU_PCT="$(join "$_tmp_cpu/a" "$_tmp_cpu/b" 2>/dev/null | awk '{dt=$4-$2; di=$5-$3; pct=(dt>0)?int(100*(dt-di)/dt):0; printf "%s %d%%  ", toupper($1), pct}')"
        CPU_PCT="${CPU_PCT%  }"
    fi
    rm -rf "$_tmp_cpu"
fi
[ -n "$CPU_PCT" ] || CPU_PCT="n/a"

if [ -e /dev/cvi-tpu0 ]; then TPU_STATUS="${GREEN}online${RESET}"; else TPU_STATUS="${RED}offline${RESET}"; fi
if [ -e /dev/cvi-rtos-cmdqu ]; then MAILBOX_STATUS="${GREEN}online${RESET}"; else MAILBOX_STATUS="${RED}offline${RESET}"; fi
if ip link show wlan0 >/dev/null 2>&1; then WLAN_STATUS="${GREEN}available${RESET}"; else WLAN_STATUS="${YELLOW}unavailable${RESET}"; fi
EXT="$(tr -d '\000' < /proc/device-tree/cpus/cpu@0/riscv,isa-extensions 2>/dev/null || true)"
case "$EXT" in *xtheadvector*) XTV_STATUS="${GREEN}active (VLEN 128)${RESET}" ;; *) XTV_STATUS="${YELLOW}opt-in${RESET}" ;; esac

row() {
    printf '    %s%-12s%s %s%s%s\n' "$GRAY" "$1" "$RESET" "$3" "$2" "$RESET"
}
heading() {
    printf '\n  %s%s%s%s\n' "$BLUE" "$BOLD" "$1" "$RESET"
}

printf '\n'
while IFS= read -r _logo_line; do
    [ -n "$_logo_line" ] || continue
    _logo_cor=$(printf '%s' "$_logo_line" | cut -c1-14)
    _logo_bian=$(printf '%s' "$_logo_line" | cut -c16-32)
    printf '  %s%s%s %s%s%s\n' "$LOGO_COR" "$_logo_cor" "$RESET" "$LOGO_BIAN" "$_logo_bian" "$RESET"
done <<'LOGO'
  ___           ___ _           
 / __|___ _ _  | _ |_)__ _ _ _  
| (__/ _ \ '_| | _ \ / _` | ' \ 
 \___\___/_|   |___/_\__,_|_||_|
LOGO
printf '  %sDebian 13 (trixie) · Milk-V Duo S · RISC-V 64-bit · %s%s%s\n' "$WHITE" "$YELLOW" "$CORBIAN_VERSION" "$RESET"
printf '  %sapt@corcor.org%s  %s·%s  %shttps://github.com/corcor-org/CorBian%s\n' "$GREEN" "$RESET" "$GRAY" "$RESET" "$CYAN" "$RESET"

heading SYSTEM
row Host "$HOST" "$WHITE"
row OS "$OS_NAME" "$WHITE"
row Kernel "$KERNEL" "$GREEN"
row Uptime "$UPTIME_VALUE" "$WHITE"
row IPv4 "$IPV4_VALUE" "$GREEN"
row WLAN "$WLAN_STATUS" ""

heading HARDWARE
row TPU "$TPU_STATUS" ""
row C906L "$MAILBOX_STATUS" ""
row XTheadVec "$XTV_STATUS" ""
row Memory "$MEMORY_VALUE" "$WHITE"
row "Boot pkg" "$KPKG" "$YELLOW"

heading PERFORMANCE
row CPU "$CPU_PCT  (CPU temp $CPU_TEMP)" "$GREEN"
row Disk "$DISK_VALUE" "$WHITE"
row Channel "$CHANNEL" "$MAGENTA"

heading COMMANDS
row "Update" "corbian-update check" "$CYAN"
row "Kernel" "apt-cache policy corbian-linux-image-$KERNEL" "$CYAN"

printf '\n  %sCorBian - clean Debian 13 for the Milk-V Duo S%s\n\n' "$GRAY" "$RESET"
