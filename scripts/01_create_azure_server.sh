#!/usr/bin/env bash
# Step 1-2: create the Azure Database for PostgreSQL Flexible Server, the target
# database and a firewall rule for this machine's public IP.
# Requires: Azure CLI logged in (az login).
source "$(dirname "$0")/common.sh"

: "${AZ_ADMIN_PASSWORD:?Export AZ_ADMIN_PASSWORD before running this script}"

log "Resource group $RESOURCE_GROUP ($LOCATION)"
az group create --name "$RESOURCE_GROUP" --location "$LOCATION" --output none

log "Flexible Server $AZ_SERVER (PostgreSQL $PG_VERSION, $SKU)"
az postgres flexible-server create \
  --resource-group "$RESOURCE_GROUP" \
  --name "$AZ_SERVER" \
  --location "$LOCATION" \
  --version "$PG_VERSION" \
  --tier "$TIER" \
  --sku-name "$SKU" \
  --storage-size "$STORAGE_GB" \
  --admin-user "$AZ_ADMIN_USER" \
  --admin-password "$AZ_ADMIN_PASSWORD" \
  --public-access None \
  --yes --output none

MY_IP="$(curl -fsS https://api.ipify.org)"
log "Firewall rule for $MY_IP"
az postgres flexible-server firewall-rule create \
  --resource-group "$RESOURCE_GROUP" \
  --name "$AZ_SERVER" \
  --rule-name allow-migration-client \
  --start-ip-address "$MY_IP" \
  --end-ip-address "$MY_IP" \
  --output none

log "Database $DB_NAME"
az postgres flexible-server db create \
  --resource-group "$RESOURCE_GROUP" \
  --server-name "$AZ_SERVER" \
  --database-name "$DB_NAME" \
  --output none

log "Done: $AZ_HOST"
