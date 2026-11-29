#!/data/data/com.termux/files/usr/bin/bash
# Quick restore script for Termux VPN Plugin
# Usage: restore.sh [backup_file]

set -e

PLUGIN_NAME="termux-vpn-plugin"
HOME_DIR="/data/data/com.termux/files/home"
BACKUP_DIR="${HOME_DIR}/.backup/${PLUGIN_NAME}"

if [ $# -eq 0 ]; then
    echo "Available backups:"
    ls -1 "${BACKUP_DIR}"/*.tar.gz 2>/dev/null | xargs -n1 basename | nl
    echo
    read -p "Enter backup number or filename: " input
    
    if [[ "$input" =~ ^[0-9]+$ ]]; then
        BACKUP_FILE=$(ls -1 "${BACKUP_DIR}"/*.tar.gz 2>/dev/null | sed -n "${input}p")
    else
        BACKUP_FILE="${BACKUP_DIR}/${input}"
    fi
else
    BACKUP_FILE="${1}"
    if [[ ! "$BACKUP_FILE" = /* ]]; then
        BACKUP_FILE="${BACKUP_DIR}/${BACKUP_FILE}"
    fi
fi

if [ ! -f "${BACKUP_FILE}" ]; then
    echo "Backup file not found: ${BACKUP_FILE}"
    exit 1
fi

echo "Restoring from: ${BACKUP_FILE}"

# Stop services
if command -v vpn >/dev/null 2>&1; then
    echo "Stopping VPN services..."
    vpn stop 2>/dev/null || true
fi

# Extract
echo "Extracting backup..."
tar -xzf "${BACKUP_FILE}" -C "${HOME_DIR}"

echo "Restore complete!"
echo "Run 'vpn start' to start services with restored config"
