#!/bin/sh
# SPDX-License-Identifier: LicenseRef-CPUL-1.0
# CorBian interactive login banner: logo and live system values.
case $- in *i*) ;; *) return 0 2>/dev/null || exit 0 ;; esac
[ -t 1 ] || return 0 2>/dev/null || exit 0

esc=$(printf '\033')
crimson="${esc}[1;38;5;125m"
ink="${esc}[1;37m"
dim="${esc}[2;37m"
reset="${esc}[0m"

host="$(uname -n 2>/dev/null || cat /etc/hostname 2>/dev/null || echo corbian)"
kern="$(uname -r 2>/dev/null)"
arch="$(uname -m 2>/dev/null)"
osname="Debian GNU/Linux 13 (trixie)"
if [ -r /etc/os-release ]; then
    osname="$(. /etc/os-release 2>/dev/null; printf '%s' "${PRETTY_NAME:-$osname}")"
fi
build=""
if [ -r /etc/corbian/image-build ]; then
    build="$(. /etc/corbian/image-build 2>/dev/null; printf '%s' "${build_label:-}")"
fi
up_sec="$(cut -d. -f1 /proc/uptime 2>/dev/null || echo 0)"
ups="${up_sec:-0}"
days=$((ups / 86400)); hours=$(((ups % 86400) / 3600)); mins=$(((ups % 3600) / 60))
if [ "$days" -gt 0 ]; then uptime_txt="${days}d ${hours}h ${mins}m"
elif [ "$hours" -gt 0 ]; then uptime_txt="${hours}h ${mins}m"
else uptime_txt="${mins}m"
fi
mem_total=$(awk '/^MemTotal:/{print $2}' /proc/meminfo 2>/dev/null || echo 0)
mem_avail=$(awk '/^MemAvailable:/{print $2}' /proc/meminfo 2>/dev/null || echo 0)
mem_used_mib=$(( ( ${mem_total:-0} - ${mem_avail:-0} ) / 1024 ))
mem_total_mib=$(( ${mem_total:-0} / 1024 ))
disk="$(df -Pm / 2>/dev/null | awk 'NR==2{printf "%s/%s MiB (%s)", $3, $2, $5}')"
load="$(cut -d" " -f1-3 /proc/loadavg 2>/dev/null)"
ips="$(ip -4 -br addr show scope global 2>/dev/null | awk '{printf "%s=%s ", $1, $3}')"
[ -n "$ips" ] || ips="none"
temp=""
if [ -r /sys/class/thermal/thermal_zone0/temp ]; then
    t=$(cat /sys/class/thermal/thermal_zone0/temp 2>/dev/null || true)
    case "$t" in ''|*[!0-9]*) ;; *) temp="   Temp: $((t / 1000)) C" ;; esac
fi

printf '\n%s' "$crimson"
cat <<'LOGO'
  ____            ____  _
 / ___|___  _ __ | __ )(_) __ _ _ __
| |   / _ \| '__||  _ \| |/ _` | '_ \
| |__| (_) | |   | |_) | | (_| | | | |
 \____\___/|_|   |____/|_|\__,_|_| |_|
LOGO
printf '%s\n' "$reset"
printf '  %sCorBian%s  %s  |  %s%s%s\n' "$ink" "$reset" "$osname" "$ink" "$host" "$reset"
printf '  %sKernel%s   %s (%s)\n' "$dim" "$reset" "$kern" "$arch"
printf '  %sUptime%s   %s   %sLoad%s %s%s\n' "$dim" "$reset" "$uptime_txt" "$dim" "$reset" "${load:-n/a}" "$temp"
printf '  %sMemory%s   %s/%s MiB   %sDisk /%s %s\n' "$dim" "$reset" "$mem_used_mib" "$mem_total_mib" "$dim" "$reset" "${disk:-n/a}"
printf '  %sNetwork%s  %s\n' "$dim" "$reset" "$(printf '%s' "$ips" | sed 's/ $//')"
[ -n "$build" ] && printf '  %sBuild%s    %s\n' "$dim" "$reset" "$build"
printf '\n'
