#!/usr/bin/env bash
# Health check: disk, memory, CPU and the app's /health endpoint.
# Logs every result with a timestamp and warns when a threshold is crossed.
# Exit code: 0 = all OK, 1 = at least one warning or failure.
set -uo pipefail

DISK_THRESHOLD="${DISK_THRESHOLD:-80}"
MEM_THRESHOLD="${MEM_THRESHOLD:-80}"
CPU_THRESHOLD="${CPU_THRESHOLD:-80}"
HEALTH_URL="${HEALTH_URL:-http://localhost/health}"
LOG_FILE="${LOG_FILE:-$HOME/webapp_health.log}"
ISSUES=0

log() {
    local level="$1"; shift
    local line
    line="$(date '+%Y-%m-%d %H:%M:%S') [$level] $*"
    echo "$line"
    echo "$line" >> "$LOG_FILE" 2>/dev/null || true
}

check_metric() {
    local name="$1" value="$2" threshold="$3"
    if [ "$value" -ge "$threshold" ]; then
        log WARNING "$name usage ${value}% >= threshold ${threshold}%"
        ISSUES=$((ISSUES + 1))
    else
        log INFO "$name usage ${value}% (threshold ${threshold}%)"
    fi
}

cpu_usage() {
    local u1 n1 s1 i1 w1 q1 sq1 st1 u2 n2 s2 i2 w2 q2 sq2 st2
    read -r _ u1 n1 s1 i1 w1 q1 sq1 st1 _ < /proc/stat
    sleep 1
    read -r _ u2 n2 s2 i2 w2 q2 sq2 st2 _ < /proc/stat
    local total=$(( (u2+n2+s2+i2+w2+q2+sq2+st2) - (u1+n1+s1+i1+w1+q1+sq1+st1) ))
    local idle=$(( (i2+w2) - (i1+w1) ))
    if [ "$total" -le 0 ]; then echo 0; else echo $(( 100 * (total - idle) / total )); fi
}

for cmd in curl df free awk; do
    command -v "$cmd" > /dev/null || { echo "ERROR: required command '$cmd' not found" >&2; exit 2; }
done

disk=$(df --output=pcent / | tail -1 | tr -dc '0-9')
mem=$(free | awk '/^Mem:/ {printf "%d", $3 / $2 * 100}')
cpu=$(cpu_usage)

check_metric "Disk" "$disk" "$DISK_THRESHOLD"
check_metric "Memory" "$mem" "$MEM_THRESHOLD"
check_metric "CPU" "$cpu" "$CPU_THRESHOLD"

code=$(curl -s -o /dev/null -m 5 -w '%{http_code}' "$HEALTH_URL") || code="000"
if [ "$code" = "200" ]; then
    log INFO "App responded on $HEALTH_URL (HTTP $code)"
else
    log CRITICAL "App NOT healthy on $HEALTH_URL (HTTP $code)"
    ISSUES=$((ISSUES + 1))
fi

[ "$ISSUES" -eq 0 ] && exit 0 || exit 1
