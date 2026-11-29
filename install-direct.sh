#!/data/data/com.termux/files/usr/bin/bash
# Termux VPN Plugin - Direct install from main branch (no release needed)
# Usage: curl -fsSL https://raw.githubusercontent.com/vEditzzz1/termux-vpn-plugin/main/install-direct.sh | bash

set -e

REPO="vEditzzz1/termux-vpn-plugin"
BRANCH="main"
BASE_URL="https://raw.githubusercontent.com/${REPO}/${BRANCH}"

PLUGIN_NAME="termux-vpn-plugin"
BIN_DIR="/data/data/com.termux/files/usr/bin"
LIB_DIR="/data/data/com.termux/files/usr/lib/${PLUGIN_NAME}"

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
NC='\033[0m'

print_header() {
    echo -e "${CYAN}========================================${NC}"
    echo -e "${CYAN}  Termux VPN Plugin - Direct Install${NC}"
    echo -e "${CYAN}  ${YELLOW}Created by vEditzzz${NC}"
    echo -e "${CYAN}========================================${NC}"
    echo
}

check_termux() {
    if [ ! -d "/data/data/com.termux" ]; then
        echo -e "${RED}ERROR: Run this inside Termux (from F-Droid)!${NC}"
        exit 1
    fi
    
    ARCH=$(uname -m)
    case $ARCH in
        aarch64) echo -e "${GREEN}Architecture: ARM64 ✓${NC}" ;;
        armv7l|armv8l) echo -e "${GREEN}Architecture: ARM32 ✓${NC}" ;;
        x86_64) echo -e "${GREEN}Architecture: x86_64 ✓${NC}" ;;
        i686) echo -e "${GREEN}Architecture: x86 ✓${NC}" ;;
        *) echo -e "${RED}Unsupported: $ARCH${NC}"; exit 1 ;;
    esac
}

download_file() {
    local url="$1"
    local dest="$2"
    echo -e "${BLUE}Downloading ${dest##*/}...${NC}"
    curl -fsSL "$url" -o "$dest" || { echo -e "${RED}Failed: $url${NC}"; exit 1; }
}

main() {
    print_header
    check_termux
    
    echo -e "${YELLOW}Installing plugin files...${NC}"
    
    # Main plugin script
    download_file "${BASE_URL}/termux-vpn-plugin.sh" "${BIN_DIR}/vpn"
    chmod +x "${BIN_DIR}/vpn"
    
    # Create directories
    mkdir -p "${LIB_DIR}/protocols"
    mkdir -p "${LIB_DIR}/backup"
    mkdir -p "${LIB_DIR}/web-ui/static"
    mkdir -p "${LIB_DIR}/boot"
    
    # Protocol scripts
    for f in shadowsocks.sh hysteria.sh trojan.sh; do
        download_file "${BASE_URL}/protocols/${f}" "${LIB_DIR}/protocols/${f}"
        chmod +x "${LIB_DIR}/protocols/${f}"
    done
    
    # Backup scripts
    for f in backup.sh restore.sh; do
        download_file "${BASE_URL}/backup/${f}" "${LIB_DIR}/backup/${f}"
        chmod +x "${LIB_DIR}/backup/${f}"
    done
    
    # Web UI
    download_file "${BASE_URL}/web-ui/server.py" "${LIB_DIR}/web-ui/server.py"
    download_file "${BASE_URL}/web-ui/static/index.html" "${LIB_DIR}/web-ui/static/index.html"
    
    # Boot script
    download_file "${BASE_URL}/termux-boot/start-vpn" "${LIB_DIR}/boot/start-vpn"
    chmod +x "${LIB_DIR}/boot/start-vpn"
    
    echo
    echo -e "${GREEN}Plugin files installed!${NC}"
    echo
    echo -e "${YELLOW}Now run:${NC}"
    echo -e "  ${CYAN}vpn install${NC}"
    echo
    echo "This will download ARM64 binaries for all 7 protocols and configure everything."
}

main "$@"
