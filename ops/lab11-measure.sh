#!/usr/bin/env bash
# Stops the recovery timer and compares the results with the RTO and RPO targets (Laboratory 11).
# Usage: bash ops/lab11-measure.sh
# Needs the files written by lab11-backup.sh, lab11-restore.sh and the incident step.

BACKUP_DIR="${BACKUP_DIR:-$HOME/lab11-budget-backups}"
RTO_SECONDS=900      # 15 minutes
RPO_SECONDS=86400    # 24 hours

for f in backup-point.epoch incident.epoch restore-start.epoch; do
  if [ ! -f "$BACKUP_DIR/$f" ]; then
    echo "Missing $BACKUP_DIR/$f. Run the earlier steps first."
    exit 1
  fi
done

BACKUP=$(cat "$BACKUP_DIR/backup-point.epoch")
INCIDENT=$(cat "$BACKUP_DIR/incident.epoch")
START=$(cat "$BACKUP_DIR/restore-start.epoch")
END=$(date +%s)

RECOVERY=$((END - START))
LOSS=$((INCIDENT - BACKUP))

echo "Service checks passed at:      $(date "+%Y-%m-%d %H:%M:%S")"
echo "Backup recovery point:         $(cat "$BACKUP_DIR/backup-point.txt")"
echo "Simulated incident time:       $(cat "$BACKUP_DIR/incident.txt" | sed 's/^SIMULATED INCIDENT //')"
echo "Restoration start:             $(cat "$BACKUP_DIR/restore-start.txt")"
echo "----------------------------------------"
echo "Recovery interval:             $((RECOVERY / 60)) min $((RECOVERY % 60)) s  (target RTO 15 min)"
echo "Potential data-loss window:    $((LOSS / 3600)) h $(((LOSS % 3600) / 60)) min $((LOSS % 60)) s  (target RPO 24 h)"

if [ "$RECOVERY" -le "$RTO_SECONDS" ]; then echo "RTO: MET"; else echo "RTO: NOT MET"; fi
if [ "$LOSS" -le "$RPO_SECONDS" ]; then echo "RPO: MET"; else echo "RPO: NOT MET"; fi