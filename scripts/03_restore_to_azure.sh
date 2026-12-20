#!/usr/bin/env bash
# Step 5: restore the backup into the Azure database.
# Ownership and grants are skipped: on Azure the admin user is not a superuser
# and the on-premise "postgres" role does not exist.
# pg_restore must be at least the version that made the backup (17 for the file in Database/).
source "$(dirname "$0")/common.sh"

: "${AZ_ADMIN_PASSWORD:?Export AZ_ADMIN_PASSWORD before running this script}"
export PGPASSWORD="$AZ_ADMIN_PASSWORD"

log "pg_restore $BACKUP_FILE -> $DB_NAME@$AZ_HOST"
pg_restore --dbname="$AZ_CONN" --no-owner --no-privileges --exit-on-error "$BACKUP_PATH"
log "Restore finished"
