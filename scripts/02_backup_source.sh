#!/usr/bin/env bash
# Step 4: back up the on-premise database (same tar format pgAdmin produces).
source "$(dirname "$0")/common.sh"

mkdir -p "$(dirname "$BACKUP_PATH")"
log "pg_dump $DB_NAME@$SRC_HOST -> $BACKUP_FILE"
pg_dump "$SRC_CONN" --format=tar --no-owner --no-privileges --file="$BACKUP_PATH"
ls -lh "$BACKUP_PATH"
