#!/bin/bash

# --- Configuration ---
SERVICE_NAME="ersatztv"
SERVICE_USER="ersatztv"
INSTALL_DIR="/opt/ersatztv"

# Exit immediately if a command exits with a non-zero status
set -e

echo "========================================================"
echo "   ErsatzTV Uninstaller"
echo "========================================================"

# 1. Check for Root
if [ "$EUID" -ne 0 ]; then
  echo "Please run as root (sudo ./uninstall_ersatztv.sh)"
  exit 1
fi

echo "[1/4] Stopping and removing system service..."
# Stop the service if running
if systemctl is-active --quiet $SERVICE_NAME; then
    systemctl stop $SERVICE_NAME
    echo "      Service stopped."
else
    echo "      Service was not running."
fi

# Disable and remove service file
systemctl disable $SERVICE_NAME 2>/dev/null || true
if [ -f "/etc/systemd/system/$SERVICE_NAME.service" ]; then
    rm "/etc/systemd/system/$SERVICE_NAME.service"
    systemctl daemon-reload
    echo "      Service file removed."
else
    echo "      Service file not found."
fi

echo "[2/4] Removing application binaries..."
if [ -d "$INSTALL_DIR" ]; then
    rm -rf "$INSTALL_DIR"
    echo "      Removed $INSTALL_DIR"
else
    echo "      Directory $INSTALL_DIR not found."
fi

# 3. Interactive Data Removal
echo "========================================================"
echo "   (!) DATA REMOVAL WARNING"
echo "   ErsatzTV stores its database, channels, and metadata"
echo "   in the '$SERVICE_USER' user's home directory."
echo "========================================================"
read -p "Do you want to PERMANENTLY DELETE all database and config files? (y/N): " CONFIRM

if [[ "$CONFIRM" =~ ^[Yy]$ ]]; then
    echo "[3/4] Removing user and ALL data..."
    # deluser --remove-home deletes the user AND /home/ersatztv
    if id "$SERVICE_USER" &>/dev/null; then
        deluser --remove-home $SERVICE_USER
        echo "      User '$SERVICE_USER' and home directory deleted."
    else
        echo "      User '$SERVICE_USER' not found."
    fi
else
    echo "[3/4] Removing user only (Keeping Data)..."
    # deluser (without flags) deletes the user but leaves /home/ersatztv
    if id "$SERVICE_USER" &>/dev/null; then
        deluser $SERVICE_USER
        echo "      User '$SERVICE_USER' deleted."
        echo "      [NOTE] Data files remain in /home/$SERVICE_USER"
        echo "      (Files are now owned by a numeric ID. If you reinstall,"
        echo "       you must chown them to the new user)."
    else
        echo "      User '$SERVICE_USER' not found."
    fi
fi

echo "[4/4] Cleanup complete."
echo "========================================================"
echo "   ErsatzTV has been removed."
echo "========================================================"
