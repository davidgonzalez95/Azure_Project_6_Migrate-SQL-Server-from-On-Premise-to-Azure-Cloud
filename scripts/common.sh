# Shared settings for the migration scripts. Sourced, not executed.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CONFIG="${CONFIG:-$ROOT/scripts/config.env}"
if [[ ! -f "$CONFIG" ]]; then
  echo "Missing $CONFIG (copy scripts/config.env.example and fill it in)." >&2
  exit 1
fi
# shellcheck source=/dev/null
source "$CONFIG"

AZ_HOST="${AZ_HOST:-$AZ_SERVER.postgres.database.azure.com}"
[[ "$BACKUP_FILE" = /* ]] && BACKUP_PATH="$BACKUP_FILE" || BACKUP_PATH="$ROOT/$BACKUP_FILE"

# Connection strings. Azure only accepts TLS connections.
SRC_CONN="host=$SRC_HOST port=$SRC_PORT user=$SRC_USER dbname=$DB_NAME"
AZ_CONN="host=$AZ_HOST port=${AZ_PORT:-5432} user=$AZ_ADMIN_USER dbname=$DB_NAME sslmode=${AZ_SSLMODE:-require}"

log() { printf '\n==> %s\n' "$*"; }
