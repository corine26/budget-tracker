#!/usr/bin/env bash
# Restore the Laboratory 11 backup into a SEPARATE, EMPTY database.
# Usage: bash ops/lab11-restore.sh <mysql_user> <restore_database> <source_database>
# The password is typed at a hidden prompt. It is never stored in this file.

DB_USER="${1:?Usage: bash ops/lab11-restore.sh <mysql_user> <restore_database> <source_database>}"
RESTORE_DB="${2:?Usage: bash ops/lab11-restore.sh <mysql_user> <restore_database> <source_database>}"
SRC_DB="${3:?Usage: bash ops/lab11-restore.sh <mysql_user> <restore_database> <source_database>}"
BACKUP_DIR="${BACKUP_DIR:-$HOME/lab11-budget-backups}"
FILE="$BACKUP_DIR/lab11_backup.sql"

if [ "$RESTORE_DB" = "$SRC_DB" ]; then
  echo "REFUSED: the restore database must differ from the source database."
  exit 1
fi
if [ ! -f "$FILE" ]; then
  echo "REFUSED: backup file not found: $FILE"
  exit 1
fi

if [ -z "${MYSQL_PWD:-}" ]; then
  read -rsp "MySQL password for $DB_USER: " MYSQL_PWD
  echo
  export MYSQL_PWD
fi

if ! ( cd "$BACKUP_DIR" && sha256sum -c lab11_backup.sha256 ); then
  echo "REFUSED: checksum mismatch. The backup file was changed."
  exit 1
fi

EXISTS=$(mysql -u "$DB_USER" -N -B -e "SELECT COUNT(*) FROM information_schema.schemata WHERE schema_name='${RESTORE_DB}'")
if [ "$EXISTS" != "1" ]; then
  echo "REFUSED: database ${RESTORE_DB} does not exist. Create it first."
  exit 1
fi

TABLES=$(mysql -u "$DB_USER" -N -B -e "SELECT COUNT(*) FROM information_schema.tables WHERE table_schema='${RESTORE_DB}'")
if [ "$TABLES" != "0" ]; then
  echo "REFUSED: ${RESTORE_DB} is not empty (${TABLES} tables)."
  exit 1
fi

START_HUMAN=$(date "+%Y-%m-%d %H:%M:%S")
START_EPOCH=$(date +%s)
echo "$START_EPOCH" > "$BACKUP_DIR/restore-start.epoch"
echo "$START_HUMAN" > "$BACKUP_DIR/restore-start.txt"
echo "RECOVERY TIMER STARTED: $START_HUMAN"

if mysql -u "$DB_USER" "$RESTORE_DB" < "$FILE"; then
  RESULT="SUCCESS"
else
  RESULT="FAILED"
fi

END_HUMAN=$(date "+%Y-%m-%d %H:%M:%S")
END_EPOCH=$(date +%s)
echo "Restore command finished: $END_HUMAN"
echo "Restore command took:     $((END_EPOCH - START_EPOCH)) seconds"
echo "Result:                   $RESULT"

[ "$RESULT" = "SUCCESS" ]