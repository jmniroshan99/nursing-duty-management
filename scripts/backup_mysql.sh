#!/usr/bin/env bash
# Nursing Duty Management System MySQL Backup - Linux/macOS
set -euo pipefail

DB_NAME="nursing_duty_management"
DB_USER="root"
DB_PASS=""
BACKUP_DIR="$(cd "$(dirname "$0")/.." && pwd)/storage/backups"
mkdir -p "$BACKUP_DIR"
FILE="$BACKUP_DIR/nursing-duty-backup-$(date +%Y%m%d-%H%M%S).sql"

if [ -z "$DB_PASS" ]; then
  mysqldump -u "$DB_USER" --single-transaction --routines --triggers "$DB_NAME" > "$FILE"
else
  mysqldump -u "$DB_USER" -p"$DB_PASS" --single-transaction --routines --triggers "$DB_NAME" > "$FILE"
fi

echo "Backup saved to $FILE"
