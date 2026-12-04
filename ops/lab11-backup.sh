#!/usr/bin/env bash
# Consistent logical backup of the LOCAL source database (Laboratory 11).
# Usage: bash ops/lab11-backup.sh <mysql_user> <source_database>
# The password is typed at a hidden prompt. It is never stored in this file.

DB_USER="${1:?Usage: bash ops/lab11-backup.sh <mysql_user> <source_database>}"
SRC_DB="${2:?Usage: bash ops/lab11-backup.sh <mysql_user> <source_database>}"
BACKUP_DIR="${BACKUP_DIR:-$HOME/lab11-budget-backups}"   # outside the Git repository
OUT="$BACKUP_DIR/lab11_backup.sql"
TMP="$OUT.partial"   # written first, so a failed run never replaces a good backup

mkdir -p "$BACKUP_DIR"
chmod 700 "$BACKUP_DIR" 2>/dev/null

if [ -z "${MYSQL_PWD:-}" ]; then
  read -rsp "MySQL password for $DB_USER: " MYSQL_PWD
  echo
  export MYSQL_PWD
fi

POINT_HUMAN=$(date "+%Y-%m-%d %H:%M:%S")
POINT_EPOCH=$(date +%s)
echo "Backup started (recovery point): $POINT_HUMAN"

# DUMP_EXTRA is optional, for example DUMP_EXTRA=--no-tablespaces
# shellcheck disable=SC2086
if ! mysqldump --single-transaction --quick ${DUMP_EXTRA:-} -u "$DB_USER" "$SRC_DB" > "$TMP"; then
  echo "BACKUP FAILED: mysqldump returned an error"
  rm -f "$TMP"
  exit 1
fi

if ! tail -n 3 "$TMP" | grep -q "Dump completed"; then
  echo "BACKUP FAILED: the dump file looks incomplete"
  rm -f "$TMP"
  exit 1
fi

mv "$TMP" "$OUT"
chmod 600 "$OUT" 2>/dev/null
echo "$POINT_EPOCH" > "$BACKUP_DIR/backup-point.epoch"
echo "$POINT_HUMAN" > "$BACKUP_DIR/backup-point.txt"
( cd "$BACKUP_DIR" && sha256sum lab11_backup.sql > lab11_backup.sha256 )

DONE_HUMAN=$(date "+%Y-%m-%d %H:%M:%S")
SIZE=$(wc -c < "$OUT" | tr -d ' ')

echo "Backup completed:  $DONE_HUMAN"
echo "File:              $OUT"
echo "Size:              $SIZE bytes"
echo "SHA-256:           $(cut -d' ' -f1 "$BACKUP_DIR/lab11_backup.sha256")"
echo "Result:            SUCCESS"