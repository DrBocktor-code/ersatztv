#!/bin/bash

# --- Configuration ---
SERVICE_USER="ersatztv"
BACKUP_DEST="/var/backups/ersatztv"
DATA_DIR="/home/$SERVICE_USER/.local/share/ersatztv"
TIMESTAMP=$(date +"%Y-%m-%d_%H%M%S")
FILENAME="ersatztv_backup_$TIMESTAMP.tar.gz"

# 1. Create backup directory
if [ ! -d "$BACKUP_DEST" ]; then
    mkdir -p "$BACKUP_DEST"
    chown root:root "$BACKUP_DEST"
fi

echo "--- Starting ErsatzTV Backup ---"

# 2. Verify Data Directory exists
if [ ! -d "$DATA_DIR" ]; then
    echo "[ERROR] Could not find data directory at $DATA_DIR"
    exit 1
fi

# 3. Create the archive
# We use --absolute-names to avoid 'removing leading /' warnings
# or we cd into the directory to keep the structure clean.
echo "[+] Compressing database and config files..."
tar -czf "$BACKUP_DEST/$FILENAME" -C "/home/$SERVICE_USER/.local/share" ersatztv

echo "--- Backup Completed Successfully ---"
echo "Location: $BACKUP_DEST/$FILENAME"
echo "Size: $(du -h "$BACKUP_DEST/$FILENAME" | cut -f1)"
