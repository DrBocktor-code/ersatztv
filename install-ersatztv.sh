#!/bin/bash

# Exit immediately if a command exits with a non-zero status
set -e

# --- Configuration ---
INSTALL_DIR="/opt/ersatztv"
SERVICE_USER="ersatztv"
FFMPEG_PPA="ppa:ubuntuhandbook1/ffmpeg7"

echo "========================================================"
echo "   ErsatzTV & FFmpeg 7.1.1 Installer for Ubuntu"
echo "========================================================"

# 1. Check for Root
if [ "$EUID" -ne 0 ]; then
  echo "Please run as root (use sudo)."
  exit 1
fi

# 2. Install Prerequisites & FFmpeg 7.1.1
echo "[+] Updating system and installing prerequisites..."
apt-get update -q
apt-get install -y -q curl jq tar software-properties-common

echo "[+] Adding FFmpeg 7 PPA (for FFmpeg 7.1.1)..."
# This PPA is maintained by a reputable community member (ubuntuhandbook) 
# and is the standard way to get specific newer FFmpeg versions on Ubuntu.
add-apt-repository -y $FFMPEG_PPA
apt-get update -q

echo "[+] Installing FFmpeg and Hardware Acceleration drivers..."
# va-driver-all and others help with hardware transcoding (Intel/AMD)
apt-get install -y -q ffmpeg va-driver-all i965-va-driver-shaders libva-drm2 libva-x11-2

# Verify FFmpeg version
INSTALLED_FFMPEG=$(ffmpeg -version | head -n 1)
echo "[INFO] Installed FFmpeg version: $INSTALLED_FFMPEG"

if [[ "$INSTALLED_FFMPEG" != *"7.1"* ]]; then
    echo "[WARNING] It looks like FFmpeg 7.1.x was not installed correctly."
    echo "          Please check your PPA settings or apt output."
    # We continue, but warn the user.
fi

# 3. Create User and Directory
echo "[+] Setting up user and directories..."
if ! id -u $SERVICE_USER >/dev/null 2>&1; then
    useradd -r -s /bin/false -d $INSTALL_DIR $SERVICE_USER
    echo "    User '$SERVICE_USER' created."
else
    echo "    User '$SERVICE_USER' already exists."
fi

mkdir -p $INSTALL_DIR
# Create config directory usually expected in local app data or standard path
mkdir -p /home/$SERVICE_USER/.config/ersatztv

# 4. Download and Install ErsatzTV
echo "[+] Fetching latest ErsatzTV release URL..."
# Uses GitHub API to find the browser_download_url for the linux-x64 tarball
DOWNLOAD_URL=$(curl -s https://api.github.com/repos/ErsatzTV/ErsatzTV/releases/latest | jq -r '.assets[] | select(.name | contains("linux-x64.tar.gz") and (contains("musl") | not)) | .browser_download_url')

if [ -z "$DOWNLOAD_URL" ] || [ "$DOWNLOAD_URL" == "null" ]; then
    echo "[ERROR] Could not find download URL for linux-x64. Please check internet connection."
    exit 1
fi

echo "    Downloading from: $DOWNLOAD_URL"
curl -L -o /tmp/ersatztv.tar.gz "$DOWNLOAD_URL"

echo "[+] Extracting ErsatzTV..."
# Extract to temp location first to handle directory structure safely
TEMP_EXTRACT=$(mktemp -d)
tar -xzf /tmp/ersatztv.tar.gz -C "$TEMP_EXTRACT"

# Move contents to INSTALL_DIR (handling potential subfolder in tarball)
# Find the binary 'ErsatzTV' and move that folder's content
SOURCE_PATH=$(find "$TEMP_EXTRACT" -name "ErsatzTV" -type f | xargs dirname)
cp -r "$SOURCE_PATH"/* "$INSTALL_DIR/"

# Set Permissions
chown -R $SERVICE_USER:$SERVICE_USER $INSTALL_DIR
chown -R $SERVICE_USER:$SERVICE_USER /home/$SERVICE_USER

# Cleanup
rm /tmp/ersatztv.tar.gz
rm -rf "$TEMP_EXTRACT"

# 5. Create Systemd Service
echo "[+] Creating systemd service file..."
cat <<EOF > /etc/systemd/system/ersatztv.service
[Unit]
Description=ErsatzTV Service
After=network.target

[Service]
User=$SERVICE_USER
Group=$SERVICE_USER
WorkingDirectory=$INSTALL_DIR
# Point to the executable extracted
ExecStart=$INSTALL_DIR/ErsatzTV
Restart=on-failure
RestartSec=5
# Optional: Hardware acceleration access (video group)
SupplementaryGroups=video render

[Install]
WantedBy=multi-user.target
EOF

# 6. Enable and Start
echo "[+] Enabling and starting ErsatzTV service..."
systemctl daemon-reload
systemctl enable ersatztv
systemctl start ersatztv

echo "========================================================"
echo "   Installation Complete!"
echo "========================================================"
echo "1. Service Status: sudo systemctl status ersatztv"
echo "2. Access UI at:   http://$(hostname -I | awk '{print $1}'):8409"
echo "3. Logs:           journalctl -u ersatztv -f"
echo "========================================================"
