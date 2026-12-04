#!/usr/bin/env bash
# Repeated readiness checker for the local Laravel app (Laboratory 10).
# Usage:   bash monitor/check-health.sh [URL] [COUNT] [INTERVAL_SECONDS]
# Example: bash monitor/check-health.sh http://localhost:8000/health/ready 20 5

URL="${1:-http://localhost:8000/health/ready}"
COUNT="${2:-20}"
INTERVAL="${3:-5}"

TIMEOUT=5            # curl --max-time, in seconds
SLO_SUCCESS=95       # % of checks that must return HTTP 200
SLO_LATENCY=0.5      # seconds
SLO_FAST_PCT=95      # % of successful checks that must be at or under SLO_LATENCY
ALERT_AFTER=2        # consecutive failures before a notification is sent
SERVICE="budget-tracker-local"
RESPONDER="${RESPONDER:-[assigned responder]}"

mkdir -p monitor
OUT="monitor/results-$(date +%Y%m%d-%H%M%S).log"

total=0; ok=0; fast=0; consecutive=0; alerted=0

echo "Checking $URL ($COUNT checks, every ${INTERVAL}s, timeout ${TIMEOUT}s)" | tee "$OUT"

for ((i = 1; i <= COUNT; i++)); do
  ts=$(date "+%Y-%m-%d %H:%M:%S")
  result=$(curl --max-time "$TIMEOUT" -s -o /dev/null -w "%{http_code} %{time_total}" "$URL")
  code=${result%% *}
  secs=${result##* }
  [ -z "$code" ] && code="000"
  [ -z "$secs" ] && secs="0"
  total=$((total + 1))

  if [ "$code" = "200" ]; then
    ok=$((ok + 1))
    if awk -v t="$secs" -v l="$SLO_LATENCY" 'BEGIN { exit !(t <= l) }'; then
      fast=$((fast + 1))
    fi
    status="OK"
    consecutive=0
    printf "%s | HTTP %s | Time %ss | %s\n" "$ts" "$code" "$secs" "$status" | tee -a "$OUT"
    if [ "$alerted" = "1" ]; then
      echo "[$ts] RECOVERED: $SERVICE readiness is HTTP 200 again" | tee -a "$OUT"
      alerted=0
    fi
  else
    status="FAIL"
    consecutive=$((consecutive + 1))
    printf "%s | HTTP %s | Time %ss | %s\n" "$ts" "$code" "$secs" "$status" | tee -a "$OUT"
  fi

  # One notification per outage: no duplicates until the condition changes.
  if [ "$consecutive" -ge "$ALERT_AFTER" ] && [ "$alerted" = "0" ]; then
    echo "[$ts] ALERT: service=$SERVICE failure=readiness returned HTTP $code ($consecutive consecutive failures) responder=$RESPONDER" | tee -a "$OUT"
    alerted=1
  fi

  if [ "$i" -lt "$COUNT" ]; then sleep "$INTERVAL"; fi
done

success_pct=$(awk -v a="$ok" -v b="$total" 'BEGIN { printf "%.1f", (b ? a * 100 / b : 0) }')
fast_pct=$(awk -v a="$fast" -v b="$ok" 'BEGIN { printf "%.1f", (b ? a * 100 / b : 0) }')

{
  echo "----------------------------------------"
  echo "Total checks: $total   Successful: $ok   Success rate: ${success_pct}% (SLO >= ${SLO_SUCCESS}%)"
  echo "Successes at or under ${SLO_LATENCY}s: $fast of $ok = ${fast_pct}% (SLO >= ${SLO_FAST_PCT}%)"
} | tee -a "$OUT"

if awk -v s="$success_pct" -v f="$fast_pct" -v a="$SLO_SUCCESS" -v b="$SLO_FAST_PCT" 'BEGIN { exit !(s >= a && f >= b) }'; then
  echo "SLO RESULT: PASS" | tee -a "$OUT"
  exit 0
fi
echo "SLO RESULT: FAIL" | tee -a "$OUT"
exit 1