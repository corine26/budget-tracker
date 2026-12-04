#!/usr/bin/env bash
# Source this file at the start of EVERY Git Bash window, from ~/budget-tracker:
#   source ops/lab11-env.sh
# It sets nonsecret variables, defines two query helpers and asks for the MySQL password.

if ! command -v mysql >/dev/null 2>&1; then
  export PATH="$PATH:/c/xampp/mysql/bin"
fi

export BACKUP_DIR="${BACKUP_DIR:-$HOME/lab11-budget-backups}"
mkdir -p "$BACKUP_DIR"

DBU=$(grep '^DB_USERNAME=' .env | cut -d= -f2 | tr -d '"\r')
SRC=$(grep '^DB_DATABASE=' .env | cut -d= -f2 | tr -d '"\r')
RST=budget_lab11_restore
export DBU SRC RST

if [ "$SRC" = "$RST" ]; then
  echo "WARNING: the source and restore names are the same. Source this file from ~/budget-tracker, not the restored copy."
fi

# counts <database>: row counts and money totals, one value per line (for exact comparison)
counts() {
  mysql -u "$DBU" -N -B -e "SELECT 'users', CAST(COUNT(*) AS CHAR) FROM users UNION ALL SELECT 'requests', CAST(COUNT(*) AS CHAR) FROM requests UNION ALL SELECT 'budget_entries', CAST(COUNT(*) AS CHAR) FROM budget_entries UNION ALL SELECT 'income_total', CAST(COALESCE(SUM(amount),0) AS CHAR) FROM budget_entries WHERE type='income' UNION ALL SELECT 'expense_total', CAST(COALESCE(SUM(amount),0) AS CHAR) FROM budget_entries WHERE type='expense';" "$1"
}

# record <database>: the BACKUP-LAB-11 request (id, owner id, owner email, status)
record() {
  mysql -u "$DBU" -N -B -e "SELECT r.id, r.user_id, u.email, r.status FROM requests r JOIN users u ON u.id = r.user_id WHERE r.purpose = 'BACKUP-LAB-11';" "$1"
}

if [ -z "${MYSQL_PWD:-}" ]; then
  read -rsp "MySQL password for $DBU: " MYSQL_PWD
  echo
  export MYSQL_PWD
fi

echo "user=$DBU  source=$SRC  restore=$RST  backups=$BACKUP_DIR"