#!/usr/bin/env bash
# health_check.sh — one-shot server health report: RAID + SMART + optical.
# Exit 0 = all healthy, non-zero = at least one FAIL. (DCO Project 1)
#
# Usage:
#   sudo ./health_check.sh [disk] [dom_file]
#   sudo ./health_check.sh /dev/sda mock_dom.txt
set -uo pipefail

DISK="${1:-/dev/sda}"
DOM="${2:-mock_dom.txt}"
FAIL=0
hr(){ printf '%s\n' "----------------------------------------"; }

# ---------- 1. RAID / mdadm ----------
check_raid(){
  echo "[1] RAID (mdadm)"
  shopt -s nullglob
  local found=0
  for md in /dev/md*; do
    [ -b "$md" ] || continue
    found=1
    local detail state failed
    detail=$(sudo mdadm --detail "$md" 2>/dev/null)
    state=$(echo "$detail"  | awk -F':' '/State :/        {sub(/^ +/,"",$2); print $2; exit}')
    failed=$(echo "$detail" | awk -F':' '/Failed Devices/ {gsub(/ /,"",$2);  print $2; exit}')
    if echo "$state" | grep -qi degraded || [ "${failed:-0}" -gt 0 ]; then
      echo "  FAIL $md -> DEGRADED (state:$state failed:$failed)"; FAIL=1
    else
      echo "  OK   $md -> $state"
    fi
  done
  [ "$found" -eq 1 ] || echo "  (no md arrays present)"
}

# ---------- 2. SMART / disk ----------
check_smart(){
  echo "[2] SMART ($DISK)"
  local res
  res=$(sudo smartctl -H "$DISK" 2>/dev/null | grep -i 'overall-health')
  if echo "$res" | grep -qi PASSED; then
    echo "  OK   $DISK -> PASSED"
  else
    echo "  FAIL $DISK -> ${res:-no SMART data}"; FAIL=1
  fi
}

# ---------- 3. Optical / DOM ----------
# Thresholds (dBm): ALARM <=-18 (LOS) or >=+1 ; WARN <-9 or >-1 ; else OK
check_optical(){
  echo "[3] Optical (Rx power)"
  local src rx verdict
  if [ -f "$DOM" ]; then src="$DOM (mock)"; rx=$(grep -i 'Rcvr signal avg optical power' "$DOM" | grep -oE '\-?[0-9]+\.[0-9]+ dBm' | grep -oE '\-?[0-9]+\.[0-9]+' | head -1)
  else echo "  (no DOM source $DOM)"; return; fi
  [ -n "${rx:-}" ] || { echo "  FAIL $src -> no Rx reading"; FAIL=1; return; }
  verdict=$(awk -v r="$rx" 'BEGIN{ if(r<=-18||r>=1)print"ALARM"; else if(r<-9||r>-1)print"WARN"; else print"OK" }')
  case "$verdict" in
    OK)    echo "  OK   $src -> Rx ${rx} dBm";;
    WARN)  echo "  WARN $src -> Rx ${rx} dBm (out of normal -9..-1)"; FAIL=1;;
    ALARM) echo "  FAIL $src -> Rx ${rx} dBm (ALARM / possible LOS)"; FAIL=1;;
  esac
}

echo "==== SERVER HEALTH CHECK $(date '+%F %T') ===="
hr; check_raid
hr; check_smart
hr; check_optical
hr
if [ "$FAIL" -eq 0 ]; then echo "RESULT: ALL HEALTHY"; else echo "RESULT: ATTENTION NEEDED"; fi
exit "$FAIL"
