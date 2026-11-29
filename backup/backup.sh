#!/data/data/com.termux/files/usr/bin/bash
# Config Backup/Restore for Termux VPN Plugin
# Supports: Local, GitHub Gist, Google Drive, S3, Rclone

set -e

PLUGIN_NAME="termux-vpn-plugin"
HOME_DIR="/data/data/com.termux/files/home"
CONFIG_ROOT="${HOME_DIR}/.config/${PLUGIN_NAME}"
BACKUP_DIR="${HOME_DIR}/.backup/${PLUGIN_NAME}"
DATE=$(date +"%Y%m%d_%H%M%S")
BACKUP_NAME="${PLUGIN_NAME}_backup_${DATE}"

mkdir -p "${BACKUP_DIR}"

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

print_header() {
    echo -e "${BLUE}╔══════════════════════════════════════════════════════════════╗${NC}"
    echo -e "${BLUE}║${NC}  ${GREEN}Termux VPN Plugin - Config Backup/Restore${NC}              ${BLUE}║${NC}"
    echo -e "${BLUE}╚══════════════════════════════════════════════════════════════╝${NC}"
    echo
}

create_local_backup() {
    local output_file="${BACKUP_DIR}/${BACKUP_NAME}.tar.gz"
    
    echo -e "${YELLOW}Creating local backup...${NC}"
    tar -czf "${output_file}" -C "${HOME_DIR}" .config/${PLUGIN_NAME} 2>/dev/null
    
    # Also backup scripts
    tar -rf "${output_file%.gz}" -C "${HOME_DIR}" start-vpn.sh stop-vpn.sh wg-*.sh 2>/dev/null || true
    gzip -f "${output_file%.gz}"
    
    echo -e "${GREEN}Backup created: ${output_file}${NC}"
    echo "${output_file}"
}

create_github_gist() {
    local backup_file=$(create_local_backup)
    local token="${GITHUB_TOKEN:-}"
    
    if [ -z "${token}" ]; then
        echo -e "${RED}GITHUB_TOKEN not set${NC}"
        echo "Set it with: export GITHUB_TOKEN=your_token"
        echo "Or create a token at: https://github.com/settings/tokens"
        return 1
    fi
    
    echo -e "${YELLOW}Uploading to GitHub Gist...${NC}"
    
    # Encode backup as base64
    local content=$(base64 -w0 "${backup_file}")
    
    # Create gist
    local response=$(curl -s -X POST \
        -H "Authorization: token ${token}" \
        -H "Accept: application/vnd.github.v3+json" \
        -d "$(jq -n \
            --arg desc "Termux VPN Plugin Backup - $(date)" \
            --arg filename "${BACKUP_NAME}.tar.gz" \
            --arg content "${content}" \
            '{
                description: $desc,
                public: false,
                files: {($filename): {content: $content}}
            }')" \
        https://api.github.com/gists)
    
    local gist_url=$(echo "${response}" | jq -r '.html_url')
    local gist_id=$(echo "${response}" | jq -r '.id')
    
    if [ "${gist_url}" != "null" ] && [ -n "${gist_url}" ]; then
        echo -e "${GREEN}Backup uploaded to GitHub Gist!${NC}"
        echo "URL: ${gist_url}"
        echo "Gist ID: ${gist_id}"
        
        # Save gist ID for future updates
        echo "${gist_id}" > "${BACKUP_DIR}/.last_gist_id"
    else
        echo -e "${RED}Failed to create gist${NC}"
        echo "${response}"
        return 1
    fi
}

update_github_gist() {
    local backup_file=$(create_local_backup)
    local token="${GITHUB_TOKEN:-}"
    local gist_id=$(cat "${BACKUP_DIR}/.last_gist_id" 2>/dev/null || echo "")
    
    if [ -z "${token}" ] || [ -z "${gist_id}" ]; then
        echo -e "${RED}GITHUB_TOKEN or gist ID not available${NC}"
        return 1
    fi
    
    local content=$(base64 -w0 "${backup_file}")
    
    local response=$(curl -s -X PATCH \
        -H "Authorization: token ${token}" \
        -H "Accept: application/vnd.github.v3+json" \
        -d "$(jq -n \
            --arg filename "${BACKUP_NAME}.tar.gz" \
            --arg content "${content}" \
            '{
                files: {($filename): {content: $content}}
            }')" \
        "https://api.github.com/gists/${gist_id}")
    
    local gist_url=$(echo "${response}" | jq -r '.html_url')
    
    if [ "${gist_url}" != "null" ]; then
        echo -e "${GREEN}Gist updated!${NC}"
        echo "URL: ${gist_url}"
    else
        echo -e "${RED}Failed to update gist${NC}"
        echo "${response}"
        return 1
    fi
}

download_github_gist() {
    local token="${GITHUB_TOKEN:-}"
    local gist_id="${1:-$(cat "${BACKUP_DIR}/.last_gist_id" 2>/dev/null)}"
    
    if [ -z "${token}" ] || [ -z "${gist_id}" ]; then
        echo -e "${RED}GITHUB_TOKEN or gist ID not provided${NC}"
        echo "Usage: $0 restore-gist [gist_id]"
        return 1
    fi
    
    echo -e "${YELLOW}Downloading from GitHub Gist...${NC}"
    
    local response=$(curl -s -H "Authorization: token ${token}" \
        "https://api.github.com/gists/${gist_id}")
    
    local filename=$(echo "${response}" | jq -r '.files | keys[0]')
    local content=$(echo "${response}" | jq -r ".files.\"${filename}\".content")
    
    if [ "${content}" = "null" ] || [ -z "${content}" ]; then
        echo -e "${RED}No content found in gist${NC}"
        return 1
    fi
    
    local restore_file="${BACKUP_DIR}/${filename}"
    echo "${content}" | base64 -d > "${restore_file}"
    
    echo -e "${GREEN}Downloaded: ${restore_file}${NC}"
    restore_from_file "${restore_file}"
}

create_google_drive() {
    # Requires rclone configured with 'gdrive' remote
    local backup_file=$(create_local_backup)
    
    if ! command -v rclone >/dev/null 2>&1; then
        echo -e "${RED}rclone not installed${NC}"
        echo "Install: pkg install rclone"
        return 1
    fi
    
    echo -e "${YELLOW}Uploading to Google Drive...${NC}"
    rclone copy "${backup_file}" gdrive:termux-vpn-backups/ --progress
    
    if [ $? -eq 0 ]; then
        echo -e "${GREEN}Backup uploaded to Google Drive!${NC}"
    else
        echo -e "${RED}Upload failed${NC}"
        return 1
    fi
}

download_google_drive() {
    if ! command -v rclone >/dev/null 2>&1; then
        echo -e "${RED}rclone not installed${NC}"
        return 1
    fi
    
    echo -e "${YELLOW}Listing backups on Google Drive...${NC}"
    rclone lsf gdrive:termux-vpn-backups/ --format "p"
    
    read -p "Enter filename to restore: " filename
    if [ -z "${filename}" ]; then
        return 1
    fi
    
    local restore_file="${BACKUP_DIR}/${filename}"
    rclone copy "gdrive:termux-vpn-backups/${filename}" "${BACKUP_DIR}/" --progress
    
    restore_from_file "${restore_file}"
}

create_s3() {
    local backup_file=$(create_local_backup)
    
    if ! command -v aws >/dev/null 2>&1; then
        echo -e "${RED}awscli not installed${NC}"
        return 1
    fi
    
    local bucket="${S3_BUCKET:-}"
    local prefix="${S3_PREFIX:-termux-vpn-backups/}"
    
    if [ -z "${bucket}" ]; then
        echo -e "${RED}S3_BUCKET not set${NC}"
        return 1
    fi
    
    echo -e "${YELLOW}Uploading to S3...${NC}"
    aws s3 cp "${backup_file}" "s3://${bucket}/${prefix}${BACKUP_NAME}.tar.gz"
    
    if [ $? -eq 0 ]; then
        echo -e "${GREEN}Backup uploaded to S3!${NC}"
    else
        echo -e "${RED}Upload failed${NC}"
        return 1
    fi
}

download_s3() {
    if ! command -v aws >/dev/null 2>&1; then
        echo -e "${RED}awscli not installed${NC}"
        return 1
    fi
    
    local bucket="${S3_BUCKET:-}"
    local prefix="${S3_PREFIX:-termux-vpn-backups/}"
    
    if [ -z "${bucket}" ]; then
        echo -e "${RED}S3_BUCKET not set${NC}"
        return 1
    fi
    
    echo -e "${YELLOW}Listing backups on S3...${NC}"
    aws s3 ls "s3://${bucket}/${prefix}"
    
    read -p "Enter filename to restore: " filename
    if [ -z "${filename}" ]; then
        return 1
    fi
    
    local restore_file="${BACKUP_DIR}/${filename}"
    aws s3 cp "s3://${bucket}/${prefix}${filename}" "${restore_file}"
    
    restore_from_file "${restore_file}"
}

restore_from_file() {
    local backup_file="${1}"
    
    if [ ! -f "${backup_file}" ]; then
        echo -e "${RED}Backup file not found: ${backup_file}${NC}"
        return 1
    fi
    
    echo -e "${YELLOW}Restoring from ${backup_file}...${NC}"
    
    # Stop services first
    if command -v vpn >/dev/null 2>&1; then
        vpn stop 2>/dev/null || true
    fi
    
    # Extract backup
    tar -xzf "${backup_file}" -C "${HOME_DIR}"
    
    echo -e "${GREEN}Restore complete!${NC}"
    echo "Run 'vpn start' to start services with restored config"
}

list_local_backups() {
    echo -e "${YELLOW}Local backups:${NC}"
    ls -lh "${BACKUP_DIR}"/*.tar.gz 2>/dev/null | awk '{print $9, $5, $6, $7, $8}' || echo "No local backups found"
}

interactive_menu() {
    while true; do
        print_header
        echo -e "${CYAN}┌─ Backup/Restore Menu ──────────────────────────────────────┐${NC}"
        echo -e "│ ${YELLOW}1${NC}  Create Local Backup"
        echo -e "│ ${YELLOW}2${NC}  List Local Backups"
        echo -e "│ ${YELLOW}3${NC}  Restore from Local File"
        echo -e "│ ${YELLOW}4${NC}  Backup to GitHub Gist"
        echo -e "│ ${YELLOW}5${NC}  Update GitHub Gist"
        echo -e "│ ${YELLOW}6${NC}  Restore from GitHub Gist"
        echo -e "│ ${YELLOW}7${NC}  Backup to Google Drive (rclone)"
        echo -e "│ ${YELLOW}8${NC}  Restore from Google Drive"
        echo -e "│ ${YELLOW}9${NC}  Backup to S3 (awscli)"
        echo -e "│ ${YELLOW}10${NC} Restore from S3"
        echo -e "│ ${YELLOW}0${NC}  Exit"
        echo -e "${CYAN}└────────────────────────────────────────────────────────────┘${NC}"
        echo
        read -p "Select option [0-10]: " choice
        
        case $choice in
            1) create_local_backup ;;
            2) list_local_backups ;;
            3) 
                list_local_backups
                read -p "Enter backup filename: " fname
                restore_from_file "${BACKUP_DIR}/${fname}"
                ;;
            4) create_github_gist ;;
            5) update_github_gist ;;
            6) download_github_gist ;;
            7) create_google_drive ;;
            8) download_google_drive ;;
            9) create_s3 ;;
            10) download_s3 ;;
            0) exit 0 ;;
            *) echo -e "${RED}Invalid option${NC}" ;;
        esac
        echo
        read -p "Press Enter to continue..."
    done
}

case "${1:-}" in
    backup) create_local_backup ;;
    list) list_local_backups ;;
    restore) restore_from_file "${BACKUP_DIR}/${2}" ;;
    gist-backup) create_github_gist ;;
    gist-update) update_github_gist ;;
    gist-restore) download_github_gist "${2}" ;;
    gdrive-backup) create_google_drive ;;
    gdrive-restore) download_google_drive ;;
    s3-backup) create_s3 ;;
    s3-restore) download_s3 ;;
    menu) interactive_menu ;;
    *) 
        print_header
        echo "Usage: $0 {backup|list|restore <file>|gist-backup|gist-update|gist-restore [gist_id]|gdrive-backup|gdrive-restore|s3-backup|s3-restore|menu}"
        echo
        echo "Environment variables:"
        echo "  GITHUB_TOKEN  - GitHub personal access token (for gist backup)"
        echo "  S3_BUCKET     - S3 bucket name (for S3 backup)"
        echo "  S3_PREFIX     - S3 key prefix (default: termux-vpn-backups/)"
        echo
        echo "Prerequisites:"
        echo "  GitHub Gist:  export GITHUB_TOKEN=xxx"
        echo "  Google Drive: rclone config (name: gdrive)"
        echo "  S3:           aws configure"
        ;;
esac
