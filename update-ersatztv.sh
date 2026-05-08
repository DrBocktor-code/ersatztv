#!/bin/bash

# --- Configuration ---
INSTALL_DIR="/opt/ersatztv"
SERVICE_USER="ersatztv"
SERVICE_NAME="ersatztv"
BACKUP_DIR="/opt/ersatztv_backups"

set -e

echo "=========================================="
echo "   ErsatzTV Legacy Update Script"
echo "=========================================="

# 1. Check Permissions
if [ "$EUID" -ne 0 ]; then
  echo "Please run as root (sudo ./update-ersatztv.sh)"
  exit 1
fi

# 2. Stop the Service
echo "[1/6] Stopping ErsatzTV Legacy service..."
systemctl stop "$SERVICE_NAME"

# 3. Backup Current Data
DATA_DIR=$(eval echo "~$SERVICE_USER/.local/share/ersatztv")

echo "[2/6] Backing up database and config to $BACKUP_DIR..."
mkdir -p "$BACKUP_DIR"
TIMESTAMP=$(date +"%Y%m%d_%H%M%S")
BACKUP_FILE="$BACKUP_DIR/ersatztv_legacy_backup_$TIMESTAMP.tar.gz"

if [ -d "$DATA_DIR" ]; then
    tar -czf "$BACKUP_FILE" -C "$(dirname "$DATA_DIR")" "$(basename "$DATA_DIR")"
    echo "      Backup created: $BACKUP_FILE"
else
    echo "      [WARNING] Could not find data directory at $DATA_DIR. Skipping backup."
fi

# 4. Download Latest ErsatzTV Legacy Release
echo "[3/6] Fetching latest ErsatzTV Legacy release URL..."

DOWNLOAD_URL=$(curl -s https://api.github.com/repos/ErsatzTV/legacy/releases/latest \
  | jq -r '.assets[]
           | select(
               (.name // "") 
               | contains("ErsatzTV-Legacy")
                 and contains("linux-x64")
                 and (contains("musl") | not)
             )
           | .browser_download_url')

if [ -z "$DOWNLOAD_URL" ] || [ "$DOWNLOAD_URL" == "null" ]; then
    echo "[ERROR] Could not find ErsatzTV Legacy linux-x64 asset in latest release."
    exit 1
fi

echo "      Downloading: $DOWNLOAD_URL"
curl -L -o /tmp/ersatztv_legacy_update.tar.gz "$DOWNLOAD_URL"

# 5. Extract and Replace Files
echo "[4/6] Installing new version..."
TEMP_EXTRACT=$(mktemp -d)
tar -xzf /tmp/ersatztv_legacy_update.tar.gz -C "$TEMP_EXTRACT"

# The tarball contains the binaries at the top level; just copy everything over
SOURCE_PATH="$TEMP_EXTRACT"

# Sanity check: ensure ersatztv binary exists
if ! find "$SOURCE_PATH" -maxdepth 2 -type f -name "ErsatzTV" >/dev/null 2>&1; then
    echo "[WARNING] Could not find 'ErsatzTV' binary in extracted files; copying anyway."
fi

cp -r "$SOURCE_PATH"/* "$INSTALL_DIR/"

rm /tmp/ersatztv_legacy_update.tar.gz
rm -rf "$TEMP_EXTRACT"

# 6. Fix Permissions
echo "[5/6] Re-applying permissions..."
chown -R "$SERVICE_USER:$SERVICE_USER" "$INSTALL_DIR"

# 7. Start Service
echo "[6/6] Restarting service..."
systemctl start "$SERVICE_NAME"

echo "=========================================="
echo "   Update Complete!"
echo "   Verify at: http://$(hostname -I | awk '{print $1}'):8409"
echo "=========================================="
