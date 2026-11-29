#!/data/data/com.termux/files/usr/bin/bash
# Termux VPN Plugin - One-line installer
# Usage: curl -fsSL https://github.com/termux-vpn-plugin/termux-vpn-plugin/releases/latest/download/install.sh | bash

set -e

REPO="termux-vpn-plugin/termux-vpn-plugin"
PLUGIN_NAME="termux-vpn-plugin"
INSTALL_DIR="/data/data/com.termux/files/usr/lib/${PLUGIN_NAME}"
BIN_DIR="/data/data/com.termux/files/usr/bin"

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
NC='\033[0m'

print_header() {
    echo -e "${CYAN}========================================${NC}"
    echo -e "${CYAN}  Termux VPN Plugin Installer${NC}"
    echo -e "${CYAN}  ${YELLOW}Created by vEditzzz${NC}"
    echo -e "${CYAN}========================================${NC}"
    echo
}

check_termux() {
    if [ ! -d "/data/data/com.termux" ]; then
        echo -e "${RED}ERROR: This script must run inside Termux!${NC}"
        echo "Install Termux from F-Droid: https://f-droid.org/packages/com.termux/"
        exit 1
    fi
    
    # Check architecture
    ARCH=$(uname -m)
    case $ARCH in
        aarch64) TERMUX_ARCH="aarch64" ;;
        armv7l|armv8l) TERMUX_ARCH="arm" ;;
        x86_64) TERMUX_ARCH="x86_64" ;;
        i686) TERMUX_ARCH="i686" ;;
        *) 
            echo -e "${RED}Unsupported architecture: $ARCH${NC}"
            exit 1
            ;;
    esac
    echo -e "${GREEN}Detected architecture: ${TERMUX_ARCH}${NC}"
}

download_latest_release() {
    echo -e "${BLUE}Fetching latest release...${NC}"
    
    # Get latest release info
    RELEASE_INFO=$(curl -s "https://api.github.com/repos/${REPO}/releases/latest")
    VERSION=$(echo "$RELEASE_INFO" | grep '"tag_name"' | cut -d'"' -f4)
    
    if [ -z "$VERSION" ]; then
        echo -e "${RED}Failed to fetch release info${NC}"
        exit 1
    fi
    
    echo -e "${GREEN}Latest version: ${VERSION}${NC}"
    
    # Find asset for our architecture
    DEB_NAME="${PLUGIN_NAME}_${VERSION#v}_${TERMUX_ARCH}.deb"
    DOWNLOAD_URL="https://github.com/${REPO}/releases/download/${VERSION}/${DEB_NAME}"
    
    echo -e "${BLUE}Downloading ${DEB_NAME}...${NC}"
    curl -fsSL -o "/tmp/${DEB_NAME}" "${DOWNLOAD_URL}"
    
    if [ ! -f "/tmp/${DEB_NAME}" ]; then
        echo -e "${RED}Download failed${NC}"
        exit 1
    fi
    
    echo -e "${GREEN}Downloaded successfully${NC}"
}

install_deb() {
    echo -e "${BLUE}Installing package...${NC}"
    dpkg -i "/tmp/${DEB_NAME}"
    rm "/tmp/${DEB_NAME}"
    echo -e "${GREEN}Package installed${NC}"
}

create_symlinks() {
    ln -sf "${BIN_DIR}/${PLUGIN_NAME}" "${BIN_DIR}/vpn"
    echo -e "${GREEN}Created 'vpn' command symlink${NC}"
}

main() {
    print_header
    check_termux
    download_latest_release
    install_deb
    create_symlinks
    
    echo
    echo -e "${CYAN}========================================${NC}"
    echo -e "${CYAN}  Installation complete!${NC}"
    echo -e "${CYAN}========================================${NC}"
    echo
    echo "Run the installer to set up VPN components:"
    echo -e "  ${YELLOW}vpn install${NC}"
    echo
    echo "After installation, use:"
    echo -e "  ${YELLOW}vpn menu${NC}      # Interactive menu"
    echo -e "  ${YELLOW}vpn start${NC}     # Start services"
    echo -e "  ${YELLOW}vpn web${NC}       # Web UI on port 8081"
    echo -e "  ${YELLOW}vpn wg gen-client${NC}  # Generate WireGuard client"
    echo
    echo "For auto-start on boot, install Termux:Boot and Termux:API from F-Droid"
}

main "$@"
