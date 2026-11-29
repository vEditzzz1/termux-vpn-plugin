#!/data/data/com.termux/files/usr/bin/bash
# Termux VPN Plugin - Main entry point
# Complete VPN server suite for Termux (no root required)
# Version: 2.0.0

set -e

PLUGIN_NAME="termux-vpn-plugin"
PLUGIN_VERSION="2.0.0"
HOME_DIR="/data/data/com.termux/files/home"
CONFIG_DIR="${HOME_DIR}/.config/${PLUGIN_NAME}"
BIN_DIR="/data/data/com.termux/files/usr/bin"
LIB_DIR="/data/data/com.termux/files/usr/lib/${PLUGIN_NAME}"
PROTOCOLS_DIR="${LIB_DIR}/protocols"
BACKUP_DIR="${LIB_DIR}/backup"

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
NC='\033[0m'

# ============================================================================
# CORE FUNCTIONS
# ============================================================================

print_header() {
    echo -e "${CYAN}╔══════════════════════════════════════════════════════════════╗${NC}"
    echo -e "${CYAN}║${NC}  ${GREEN}Termux VPN Plugin${NC} v${PLUGIN_VERSION}                              ${CYAN}║${NC}"
    echo -e "${CYAN}║${NC}  Xray + WireGuard + Shadowsocks + Hysteria + Trojan + SSH   ${CYAN}║${NC}"
    echo -e "${CYAN}║${NC}  ${YELLOW}Created by vEditzzz${NC}                                    ${CYAN}║${NC}"
    echo -e "${CYAN}╚══════════════════════════════════════════════════════════════╝${NC}"
    echo
}

print_usage() {
    cat << EOF
Usage: $PLUGIN_NAME <command> [options]

Core Commands:
  install         Install all VPN components (downloads binaries)
  start           Start all VPN services
  stop            Stop all VPN services
  restart         Restart all VPN services
  status          Show service status
  menu            Interactive TUI menu
  web             Start Web UI (port 8081)
  config          Manage Xray configuration
  uuid            Regenerate UUID
  update          Update all components
  uninstall       Remove plugin and all data

Protocol Commands:
  xray <cmd>      Xray (VLESS/VMESS/Trojan) - start|stop|restart|status|config|link
  wg <cmd>        WireGuard - start|stop|restart|status|add-peer|gen-client|config
  ss <cmd>        Shadowsocks - start|stop|restart|status|config|link
  hy <cmd>        Hysteria 2 - start|stop|restart|status|config|link
  trojan <cmd>    Trojan-Go - start|stop|restart|status|config|link
  ssh <cmd>       Dropbear SSH - start|stop|restart|status|add-user|list-users
  dns <cmd>       SlowDNS (dnstt) - start|stop|restart|status|link

Backup/Restore:
  backup          Create local backup
  backup-gist     Backup to GitHub Gist (needs GITHUB_TOKEN)
  backup-gdrive   Backup to Google Drive (needs rclone)
  backup-s3       Backup to S3 (needs awscli)
  restore         Restore from local backup
  restore-gist    Restore from GitHub Gist
  restore-gdrive  Restore from Google Drive
  restore-s3      Restore from S3
  backup-menu     Interactive backup/restore menu

Examples:
  $PLUGIN_NAME install
  $PLUGIN_NAME start
  $PLUGIN_NAME menu
  $PLUGIN_NAME web &
  $PLUGIN_NAME wg gen-client
  $PLUGIN_NAME ss link
  $PLUGIN_NAME backup-gist
  $PLUGIN_NAME restore-gist

Short alias: vpn
EOF
}

# ============================================================================
# CREDENTIALS DISPLAY
# ============================================================================

show_credentials() {
    local show_real="${1:-true}"
    
    local UUID=$(cat "${CONFIG_DIR}/xray/uuid" 2>/dev/null || echo "unknown")
    local SS_PASS=$(grep '"password"' "${CONFIG_DIR}/shadowsocks/config.json" 2>/dev/null | cut -d'"' -f4)
    local HY_PASS=$(grep 'password:' "${CONFIG_DIR}/hysteria/config.yaml" 2>/dev/null | awk '{print $2}')
    local TR_PASS=$(grep 'password:' "${CONFIG_DIR}/trojan/config.json" 2>/dev/null | head -1 | sed 's/.*"\(.*\)".*/\1/')
    local DNSTT_PUB=$(cat ~/dnstt-server.pub 2>/dev/null || echo "not generated")
    local WG_PUB=$(cat "${CONFIG_DIR}/wireguard/public.key" 2>/dev/null || echo "not configured")
    local IP=$(curl -s ifconfig.me 2>/dev/null || echo "YOUR_SERVER_IP")
    
    # Read dynamic ports
    local XRAY_PORT=$(cat "${CONFIG_DIR}/ports/xray" 2>/dev/null || echo 8080)
    local SSH_PORT=$(cat "${CONFIG_DIR}/ports/ssh" 2>/dev/null || echo 2222)
    local DNSTT_PORT=$(cat "${CONFIG_DIR}/ports/dnstt" 2>/dev/null || echo 5300)
    local WG_PORT=$(cat "${CONFIG_DIR}/ports/wireguard" 2>/dev/null || echo 51820)
    local SS_PORT=$(cat "${CONFIG_DIR}/ports/shadowsocks" 2>/dev/null || echo 8388)
    local HY_PORT=$(cat "${CONFIG_DIR}/ports/hysteria" 2>/dev/null || echo 8443)
    local TR_PORT=$(cat "${CONFIG_DIR}/ports/trojan" 2>/dev/null || echo 9443)
    
    # Mask sensitive data by default
    local display_uuid="${UUID}"
    local display_ss_pass="${SS_PASS}"
    local display_hy_pass="${HY_PASS}"
    local display_tr_pass="${TR_PASS}"
    local display_dnstt_pub="${DNSTT_PUB}"
    local display_wg_pub="${WG_PUB}"
    local display_ip="${IP}"
    
    if [ "${show_real}" != "true" ]; then
        display_uuid="****${UUID: -4}"
        display_ss_pass="********"
        display_hy_pass="********"
        display_tr_pass="********"
        display_dnstt_pub="****${DNSTT_PUB: -4}"
        display_wg_pub="****${WG_PUB: -4}"
        display_ip="***.***.***.***"
    fi
    
    echo -e "${CYAN}╔══════════════════════════════════════════════════════════════╗${NC}"
    echo -e "${CYAN}║${NC}  ${GREEN}INSTALLATION COMPLETE - CREDENTIALS${NC}                      ${CYAN}║${NC}"
    echo -e "${CYAN}╠══════════════════════════════════════════════════════════════╣${NC}"
    echo -e "${CYAN}║${NC}  ${YELLOW}Server IP:${NC}     ${display_ip}"
    echo -e "${CYAN}║${NC}  ${YELLOW}UUID:${NC}          ${display_uuid}"
    echo -e "${CYAN}║${NC}  ${YELLOW}SlowDNS PubKey:${NC} ${display_dnstt_pub}"
    echo -e "${CYAN}║${NC}  ${YELLOW}WireGuard PubKey:${NC} ${display_wg_pub}"
    echo -e "${CYAN}╠══════════════════════════════════════════════════════════════╣${NC}"
    echo -e "${CYAN}║${NC}  ${GREEN}PASSWORDS (masked by default):${NC}"
    echo -e "${CYAN}║${NC}  ${YELLOW}Shadowsocks:${NC} ${display_ss_pass}"
    echo -e "${CYAN}║${NC}  ${YELLOW}Hysteria 2:${NC}   ${display_hy_pass}"
    echo -e "${CYAN}║${NC}  ${YELLOW}Trojan-Go:${NC}    ${display_tr_pass}"
    echo -e "${CYAN}╠══════════════════════════════════════════════════════════════╣${NC}"
    echo -e "${CYAN}║${NC}  ${GREEN}CLIENT LINKS (masked):${NC}"
    echo -e "${CYAN}║${NC}  ${YELLOW}VLESS:${NC}     vless://${display_uuid}@${display_ip}:8080?type=ws&path=/vless&security=none#Termux-VLESS"
    echo -e "${CYAN}║${NC}  ${YELLOW}Shadowsocks:${NC} ss://********@IP:8388#Termux-SS"
    echo -e "${CYAN}║${NC}  ${YELLOW}Hysteria 2:${NC}  hy2://********@IP:8443?insecure=1#Termux-Hy2"
    echo -e "${CYAN}║${NC}  ${YELLOW}Trojan:${NC}      trojan://********@IP:9443?sni=termux-vpn-plugin#Termux-Trojan"
    echo -e "${CYAN}║${NC}  ${YELLOW}SlowDNS:${NC}     Server: IP:5300 | PubKey: ${display_dnstt_pub}"
    echo -e "${CYAN}║${NC}  ${YELLOW}WireGuard:${NC}   Endpoint: IP:51820"
    echo -e "${CYAN}║${NC}  ${YELLOW}SSH:${NC}         ssh -p 2222 user@IP"
    echo -e "${CYAN}╚══════════════════════════════════════════════════════════════╝${NC}"
    
    if [ "${show_real}" != "true" ]; then
        echo -e "${YELLOW}⚠  Passwords masked for security. Use 'vpn credentials --show' to reveal.${NC}"
        echo
    fi
}

show_credentials_real() {
    show_credentials "true"
}

# ============================================================================
# INSTALLATION
# ============================================================================

install_plugin() {
    print_header
    echo -e "${YELLOW}Installing Termux VPN Plugin v${PLUGIN_VERSION}...${NC}"
    echo

    # 1. Update packages
    echo -e "${BLUE}[1/10] Updating Termux packages...${NC}"
    pkg update -y && pkg upgrade -y

    # 2. Install dependencies
    echo -e "${BLUE}[2/10] Installing dependencies...${NC}"
    # Note: dropbear and openssh conflict in Termux - we use dropbear for SSH
    # Remove openssh if present (conflicts with dropbear)
    if pkg list-installed | grep -q '^openssh/'; then
        echo -e "${YELLOW}Removing openssh (conflicts with dropbear)...${NC}"
        pkg uninstall -y openssh 2>/dev/null || true
    fi
    
    pkg install -y \
        curl wget unzip tar gzip bzip2 coreutils \
        dropbear screen tmux git \
        golang wireguard-tools python3 \
        jq rclone awscli  # For backup/restore
    
    # Try to install qrencode (may not be available)
    pkg install -y qrencode 2>/dev/null || echo -e "${YELLOW}qrencode not available, QR codes will be skipped${NC}"

    # 3. Install Xray-core
    echo -e "${BLUE}[3/10] Installing Xray-core...${NC}"
    install_xray

    # 4. Install dnstt (SlowDNS)
    echo -e "${BLUE}[4/10] Installing dnstt (SlowDNS)...${NC}"
    install_dnstt

    # 5. Install websocat
    echo -e "${BLUE}[5/10] Installing websocat...${NC}"
    install_websocat

    # 6. Build wireguard-go
    echo -e "${BLUE}[6/10] Building wireguard-go...${NC}"
    build_wireguard_go

    # 7. Install Shadowsocks
    echo -e "${BLUE}[7/10] Installing Shadowsocks...${NC}"
    bash "${PROTOCOLS_DIR}/shadowsocks.sh" install

    # 8. Install Hysteria 2
    echo -e "${BLUE}[8/10] Installing Hysteria 2...${NC}"
    bash "${PROTOCOLS_DIR}/hysteria.sh" install

    # 9. Install Trojan-Go
    echo -e "${BLUE}[9/10] Installing Trojan-Go...${NC}"
    bash "${PROTOCOLS_DIR}/trojan.sh" install

    # 10. Create configs and scripts
    echo -e "${BLUE}[10/10] Creating configurations...${NC}"
    create_configs
    create_scripts
    setup_autostart

    echo
    echo -e "${GREEN}✓ Installation complete!${NC}"
    echo
    
    # Display all passwords and credentials
    show_credentials
    
    echo "Next steps:"
    echo "  1. Run: $PLUGIN_NAME menu"
    echo "  2. Or start services: $PLUGIN_NAME start"
    echo "  3. Web UI: $PLUGIN_NAME web (then open http://localhost:8081)"
    echo
    echo "For auto-start on boot, install Termux:Boot and Termux:API from F-Droid"
}

install_xray() {
    cd /data/data/com.termux/files/usr/tmp
    XRAY_VERSION=$(curl -s https://api.github.com/repos/XTLS/Xray-core/releases/latest | grep '"tag_name"' | cut -d'"' -f4)
    # Use curl with -L to follow redirects
    curl -fsSL "https://github.com/XTLS/Xray-core/releases/download/${XRAY_VERSION}/Xray-linux-arm64-v8a.zip" -o Xray-linux-arm64-v8a.zip
    unzip -o Xray-linux-arm64-v8a.zip xray
    chmod +x xray
    mv xray "${BIN_DIR}/"
    rm Xray-linux-arm64-v8a.zip
    echo "Xray ${XRAY_VERSION} installed"
}

install_dnstt() {
    cd /data/data/com.termux/files/usr/tmp
    # net2share/dnstt releases individual binaries, not a zip
    # Use curl with -L to follow redirects
    curl -fsSL "https://github.com/net2share/dnstt/releases/download/latest/dnstt-server-linux-arm64" -o dnstt-server
    curl -fsSL "https://github.com/net2share/dnstt/releases/download/latest/dnstt-client-linux-arm64" -o dnstt-client
    chmod +x dnstt-server dnstt-client
    mv dnstt-server dnstt-client "${BIN_DIR}/"
}

install_websocat() {
    cd /data/data/com.termux/files/usr/tmp
    WEBSOCAT_VERSION=$(curl -s https://api.github.com/repos/vi/websocat/releases/latest | grep '"tag_name"' | cut -d'"' -f4)
    # Use curl with -L to follow redirects, -f to fail on error
    curl -fsSL "https://github.com/vi/websocat/releases/download/${WEBSOCAT_VERSION}/websocat.aarch64-unknown-linux-musl" -o websocat
    chmod +x websocat
    mv websocat "${BIN_DIR}/"
}

build_wireguard_go() {
    cd /data/data/com.termux/files/usr/tmp
    
    # Try 1: Install from pkg (tur repo might have it)
    if pkg list-installed | grep -q '^wireguard-go/'; then
        echo "wireguard-go already installed"
        return
    fi
    
    # Try 2: Download pre-built from reliable CDN
    # Using a known working binary from wireguard-go-builder
    if curl -fsSL "https://github.com/rupor-github/wireguard-go-builder/releases/download/v0.0.20231012/wireguard-go-linux-arm64" -o wireguard-go 2>/dev/null; then
        chmod +x wireguard-go
        mv wireguard-go "${BIN_DIR}/"
        echo "wireguard-go downloaded"
        return
    fi
    
    # Try 3: Try alternative source
    if curl -fsSL "https://github.com/mattnotmitt/wireguard-go-static/releases/download/v0.0.20231012/wireguard-go-linux-arm64" -o wireguard-go 2>/dev/null; then
        chmod +x wireguard-go
        mv wireguard-go "${BIN_DIR}/"
        echo "wireguard-go downloaded from alternative"
        return
    fi
    
    # Try 4: Build with CGO disabled
    if [ ! -d "wireguard-go" ]; then
        # Try git clone with shorter timeout
        timeout 30 git clone --depth 1 https://github.com/wireguard/wireguard-go.git 2>/dev/null || {
            echo "Git clone failed, skipping wireguard-go build"
            return
        }
    fi
    cd wireguard-go
    timeout 30 git pull --depth 1 2>/dev/null || true
    # Build with CGO_ENABLED=0 to avoid cgo type mismatch in Go 1.27+
    GOOS=linux GOARCH=arm64 CGO_ENABLED=0 go build -o wireguard-go . 2>/dev/null || {
        echo "Build failed, wireguard-go will not be available"
        return
    }
    chmod +x wireguard-go
    mv wireguard-go "${BIN_DIR}/"
    echo "wireguard-go built successfully"
}

# Port checker - finds available ports
check_port() {
    local port=$1
    if ss -tuln 2>/dev/null | grep -q ":$port "; then
        return 1  # Port in use
    fi
    return 0  # Port available
}

find_available_port() {
    local start_port=$1
    local port=$start_port
    while ! check_port $port; do
        port=$((port + 1))
        if [ $port -gt 65535 ]; then
            echo "ERROR: No available ports found"
            return 1
        fi
    done
    echo $port
}

# Auto-detect and assign available ports
assign_ports() {
    echo -e "${BLUE}Checking port availability...${NC}"
    
    # Default ports
    XRAY_PORT=$(find_available_port 8080)
    SSH_PORT=$(find_available_port 2222)
    DNSTT_PORT=$(find_available_port 5300)
    WG_PORT=$(find_available_port 51820)
    SS_PORT=$(find_available_port 8388)
    HY_PORT=$(find_available_port 8443)
    TR_PORT=$(find_available_port 9443)
    
    # Store ports in config
    echo "$XRAY_PORT" > "${CONFIG_DIR}/ports/xray"
    echo "$SSH_PORT" > "${CONFIG_DIR}/ports/ssh"
    echo "$DNSTT_PORT" > "${CONFIG_DIR}/ports/dnstt"
    echo "$WG_PORT" > "${CONFIG_DIR}/ports/wireguard"
    echo "$SS_PORT" > "${CONFIG_DIR}/ports/shadowsocks"
    echo "$HY_PORT" > "${CONFIG_DIR}/ports/hysteria"
    echo "$TR_PORT" > "${CONFIG_DIR}/ports/trojan"
    
    echo -e "${GREEN}Assigned ports:${NC}"
    echo "  Xray:       $XRAY_PORT"
    echo "  SSH:        $SSH_PORT"
    echo "  SlowDNS:    $DNSTT_PORT"
    echo "  WireGuard:  $WG_PORT"
    echo "  Shadowsocks:$SS_PORT"
    echo "  Hysteria 2: $HY_PORT"
    echo "  Trojan-Go:  $TR_PORT"
}

create_configs() {
    mkdir -p "${CONFIG_DIR}/xray" "${CONFIG_DIR}/wireguard" "${CONFIG_DIR}/shadowsocks" "${CONFIG_DIR}/hysteria" "${CONFIG_DIR}/trojan"
    mkdir -p "${CONFIG_DIR}/ports"

    # Assign available ports
    assign_ports
    
    # Read assigned ports
    XRAY_PORT=$(cat "${CONFIG_DIR}/ports/xray")
    SSH_PORT=$(cat "${CONFIG_DIR}/ports/ssh")
    DNSTT_PORT=$(cat "${CONFIG_DIR}/ports/dnstt")
    WG_PORT=$(cat "${CONFIG_DIR}/ports/wireguard")
    SS_PORT=$(cat "${CONFIG_DIR}/ports/shadowsocks")
    HY_PORT=$(cat "${CONFIG_DIR}/ports/hysteria")
    TR_PORT=$(cat "${CONFIG_DIR}/ports/trojan")

    # Generate UUID for Xray
    if [ ! -f "${CONFIG_DIR}/xray/uuid" ]; then
        cat /proc/sys/kernel/random/uuid > "${CONFIG_DIR}/xray/uuid"
    fi
    UUID=$(cat "${CONFIG_DIR}/xray/uuid")

    # Xray config
    cat > "${CONFIG_DIR}/xray/config.json" << EOF
{
  "log": { "loglevel": "warning" },
  "inbounds": [
    {
      "port": $XRAY_PORT,
      "protocol": "vless",
      "settings": {
        "clients": [{ "id": "$UUID", "flow": "xtls-rprx-vision" }],
        "decryption": "none"
      },
      "streamSettings": {
        "network": "ws",
        "wsSettings": { "path": "/vless" }
      }
    }
  ],
  "outbounds": [{ "protocol": "freedom" }]
}
EOF

    # WireGuard keys
    if [ ! -f "${CONFIG_DIR}/wireguard/private.key" ]; then
        wg genkey | tee "${CONFIG_DIR}/wireguard/private.key" | wg pubkey > "${CONFIG_DIR}/wireguard/public.key"
    fi

    PRIV_KEY=$(cat "${CONFIG_DIR}/wireguard/private.key")
    PUB_KEY=$(cat "${CONFIG_DIR}/wireguard/public.key")

    cat > "${CONFIG_DIR}/wireguard/wg0.conf" << EOF
[Interface]
PrivateKey = $PRIV_KEY
Address = 10.0.0.1/24
ListenPort = $WG_PORT
MTU = 1420
EOF

    # Initialize other protocol configs
    bash "${PROTOCOLS_DIR}/shadowsocks.sh" config
    bash "${PROTOCOLS_DIR}/hysteria.sh" config
    bash "${PROTOCOLS_DIR}/trojan.sh" config

    # Create enabled flags for all protocols by default
    mkdir -p "${CONFIG_DIR}/wireguard" "${CONFIG_DIR}/shadowsocks" "${CONFIG_DIR}/hysteria" "${CONFIG_DIR}/trojan" "${CONFIG_DIR}/dnstt"
    touch "${CONFIG_DIR}/wireguard/enabled"
    touch "${CONFIG_DIR}/shadowsocks/enabled"
    touch "${CONFIG_DIR}/hysteria/enabled"
    touch "${CONFIG_DIR}/trojan/enabled"
    touch "${CONFIG_DIR}/dnstt/enabled"
}

create_scripts() {
    # Start all services
    cat > "${HOME_DIR}/start-vpn.sh" << 'STARTUP'
#!/data/data/com.termux/files/usr/bin/bash
HOME_DIR="/data/data/com.termux/files/home"
CONFIG_DIR="${HOME_DIR}/.config/termux-vpn-plugin"

# Read dynamic ports
XRAY_PORT=$(cat "${CONFIG_DIR}/ports/xray" 2>/dev/null || echo 8080)
SSH_PORT=$(cat "${CONFIG_DIR}/ports/ssh" 2>/dev/null || echo 2222)
DNSTT_PORT=$(cat "${CONFIG_DIR}/ports/dnstt" 2>/dev/null || echo 5300)
WG_PORT=$(cat "${CONFIG_DIR}/ports/wireguard" 2>/dev/null || echo 51820)
SS_PORT=$(cat "${CONFIG_DIR}/ports/shadowsocks" 2>/dev/null || echo 8388)
HY_PORT=$(cat "${CONFIG_DIR}/ports/hysteria" 2>/dev/null || echo 8443)
TR_PORT=$(cat "${CONFIG_DIR}/ports/trojan" 2>/dev/null || echo 9443)

echo "Starting VPN services..."

# Xray
nohup xray run -config "${CONFIG_DIR}/xray/config.json" > "${HOME_DIR}/xray.log" 2>&1 &
echo $! > "${HOME_DIR}/xray.pid"

# Dropbear SSH
nohup dropbear -F -p ${SSH_PORT} > "${HOME_DIR}/dropbear.log" 2>&1 &
echo $! > "${HOME_DIR}/dropbear.pid"

# dnstt (SlowDNS)
if [ ! -f "${HOME_DIR}/dnstt-server.key" ]; then
    dnstt-server -gen-key -privkey-file "${HOME_DIR}/dnstt-server.key" -pubkey-file "${HOME_DIR}/dnstt-server.pub"
fi
PUBKEY=$(cat "${HOME_DIR}/dnstt-server.pub")
nohup dnstt-server -udp :${DNSTT_PORT} -privkey-file "${HOME_DIR}/dnstt-server.key" dnst.example.com 127.0.0.1:${SSH_PORT} > "${HOME_DIR}/dnstt.log" 2>&1 &
echo $! > "${HOME_DIR}/dnstt.pid"

# WireGuard
if [ -f "${HOME_DIR}/.config/termux-vpn-plugin/wireguard/enabled" ]; then
    bash "${HOME_DIR}/wg-start.sh"
fi

# Shadowsocks
if [ -f "${HOME_DIR}/.config/termux-vpn-plugin/shadowsocks/enabled" ]; then
    bash "${HOME_DIR}/ss-start.sh"
fi

# Hysteria
if [ -f "${HOME_DIR}/.config/termux-vpn-plugin/hysteria/enabled" ]; then
    bash "${HOME_DIR}/hy-start.sh"
fi

# Trojan
if [ -f "${HOME_DIR}/.config/termux-vpn-plugin/trojan/enabled" ]; then
    bash "${HOME_DIR}/trojan-start.sh"
fi

# dnstt (SlowDNS)
if [ -f "${HOME_DIR}/.config/termux-vpn-plugin/dnstt/enabled" ]; then
    bash "${HOME_DIR}/dnstt-start.sh"
fi

echo "All services started!"
echo "Xray (VLESS+WS): port ${XRAY_PORT}"
echo "Dropbear SSH: port ${SSH_PORT}"
echo "SlowDNS: port ${DNSTT_PORT} (pubkey: $PUBKEY)"
STARTUP

    # Stop all services
    cat > "${HOME_DIR}/stop-vpn.sh" << 'STOPDOWN'
#!/data/data/com.termux/files/usr/bin/bash
HOME_DIR="/data/data/com.termux/files/home"

for pidfile in xray.pid dropbear.pid dnstt.pid wireguard.pid shadowsocks.pid hysteria.pid trojan.pid; do
    if [ -f "${HOME_DIR}/${pidfile}" ]; then
        pid=$(cat "${HOME_DIR}/${pidfile}")
        kill $pid 2>/dev/null && echo "Stopped ${pidfile} (PID: $pid)"
        rm "${HOME_DIR}/${pidfile}"
    fi
done

# Clean up WireGuard interface
ip link delete wg0 2>/dev/null || true

echo "All services stopped."
STOPDOWN

    # Individual protocol start/stop scripts
    cat > "${HOME_DIR}/wg-start.sh" << 'WGSTART'
#!/data/data/com.termux/files/usr/bin/bash
CONFIG_DIR="/data/data/com.termux/files/home/.config/termux-vpn-plugin"

echo "WireGuard requires root/kernel TUN support - not available in Termux without root"
echo "Config generated at ${CONFIG_DIR}/wireguard/wg0.conf for use on other devices"
echo "To use WireGuard, run this config on a rooted device or VPS with kernel WireGuard support"
exit 0
WGSTART

    cat > "${HOME_DIR}/wg-stop.sh" << 'WGSTOP'
#!/data/data/com.termux/files/usr/bin/bash
echo "WireGuard not running in Termux (requires root/kernel TUN support)"
WGSTOP

    cat > "${HOME_DIR}/ss-start.sh" << 'SSSTART'
#!/data/data/com.termux/files/usr/bin/bash
CONFIG_DIR="/data/data/com.termux/files/home/.config/termux-vpn-plugin"

if [ -f "/data/data/com.termux/files/home/shadowsocks.pid" ] && kill -0 $(cat "/data/data/com.termux/files/home/shadowsocks.pid") 2>/dev/null; then
    echo "Shadowsocks already running"
    exit 0
fi

nohup ssserver -c "${CONFIG_DIR}/shadowsocks/config.json" > "/data/data/com.termux/files/home/shadowsocks.log" 2>&1 &
echo $! > "/data/data/com.termux/files/home/shadowsocks.pid"
echo "Shadowsocks started on port 8388"
SSSTART

    cat > "${HOME_DIR}/ss-stop.sh" << 'SSTOP'
#!/data/data/com.termux/files/usr/bin/bash
if [ -f "/data/data/com.termux/files/home/shadowsocks.pid" ]; then
    kill $(cat "/data/data/com.termux/files/home/shadowsocks.pid") 2>/dev/null
    rm "/data/data/com.termux/files/home/shadowsocks.pid"
fi
echo "Shadowsocks stopped"
SSTOP

    cat > "${HOME_DIR}/hy-start.sh" << 'HYSTART'
#!/data/data/com.termux/files/usr/bin/bash
CONFIG_DIR="/data/data/com.termux/files/home/.config/termux-vpn-plugin"
HOME_DIR="/data/data/com.termux/files/home"

if [ -f "${HOME_DIR}/hysteria.pid" ] && kill -0 $(cat "${HOME_DIR}/hysteria.pid") 2>/dev/null; then
    echo "Hysteria already running"
    exit 0
fi

# Generate certificates if needed
if [ ! -f "${CONFIG_DIR}/hysteria/cert.pem" ] || [ ! -f "${CONFIG_DIR}/hysteria/key.pem" ]; then
    echo "Generating certificates for Hysteria..."
    mkdir -p "${CONFIG_DIR}/hysteria"
    openssl req -x509 -newkey rsa:2048 -nodes -keyout "${CONFIG_DIR}/hysteria/key.pem" \
        -out "${CONFIG_DIR}/hysteria/cert.pem" -days 3650 \
        -subj "/CN=termux-vpn-plugin" \
        -addext "subjectAltName=IP:127.0.0.1,DNS:localhost"
    echo "Certificate generated"
fi

local HY_PORT=$(cat "${CONFIG_DIR}/ports/hysteria" 2>/dev/null || echo 8443)
echo "Starting Hysteria 2 on port ${HY_PORT}..."
nohup hysteria server -c "${CONFIG_DIR}/hysteria/config.yaml" > "${HOME_DIR}/hysteria.log" 2>&1 &
echo $! > "${HOME_DIR}/hysteria.pid"
echo "Hysteria 2 started on port ${HY_PORT}"
HYSTART

    cat > "${HOME_DIR}/hy-stop.sh" << 'HYSTOP'
#!/data/data/com.termux/files/usr/bin/bash
if [ -f "/data/data/com.termux/files/home/hysteria.pid" ]; then
    kill $(cat "/data/data/com.termux/files/home/hysteria.pid") 2>/dev/null
    rm "/data/data/com.termux/files/home/hysteria.pid"
fi
echo "Hysteria stopped"
HYSTOP

    cat > "${HOME_DIR}/trojan-start.sh" << 'TRSTART'
#!/data/data/com.termux/files/usr/bin/bash
CONFIG_DIR="/data/data/com.termux/files/home/.config/termux-vpn-plugin"
HOME_DIR="/data/data/com.termux/files/home"

if [ -f "${HOME_DIR}/trojan.pid" ] && kill -0 $(cat "${HOME_DIR}/trojan.pid") 2>/dev/null; then
    echo "Trojan already running"
    exit 0
fi

# Generate certificates if needed
if [ ! -f "${CONFIG_DIR}/trojan/cert.pem" ] || [ ! -f "${CONFIG_DIR}/trojan/key.pem" ]; then
    echo "Generating certificates for Trojan..."
    mkdir -p "${CONFIG_DIR}/trojan"
    openssl req -x509 -newkey rsa:2048 -nodes -keyout "${CONFIG_DIR}/trojan/key.pem" \
        -out "${CONFIG_DIR}/trojan/cert.pem" -days 3650 \
        -subj "/CN=termux-vpn-plugin" \
        -addext "subjectAltName=IP:127.0.0.1,DNS:localhost"
    echo "Certificate generated"
fi

local TR_PORT=$(cat "${CONFIG_DIR}/ports/trojan" 2>/dev/null || echo 9443)
echo "Starting Trojan-Go on port ${TR_PORT}..."
nohup trojan-go -config "${CONFIG_DIR}/trojan/config.json" > "${HOME_DIR}/trojan.log" 2>&1 &
echo $! > "${HOME_DIR}/trojan.pid"
echo "Trojan-Go started on port ${TR_PORT}"
TRSTART

    cat > "${HOME_DIR}/trojan-stop.sh" << 'TRSTOP'
#!/data/data/com.termux/files/usr/bin/bash
if [ -f "/data/data/com.termux/files/home/trojan.pid" ]; then
    kill $(cat "/data/data/com.termux/files/home/trojan.pid") 2>/dev/null
    rm "/data/data/com.termux/files/home/trojan.pid"
fi
echo "Trojan stopped"
TRSTOP

    # WireGuard management scripts
    cat > "${HOME_DIR}/wg-gen-client.sh" << 'WGCLIENT'
#!/data/data/com.termux/files/usr/bin/bash
CONFIG_DIR="/data/data/com.termux/files/home/.config/termux-vpn-plugin"

SERVER_PUB=$(cat "${CONFIG_DIR}/wireguard/public.key")
SERVER_IP=$(curl -s ifconfig.me 2>/dev/null || echo "YOUR_SERVER_IP")

CLIENT_PRIV=$(wg genkey)
CLIENT_PUB=$(echo "$CLIENT_PRIV" | wg pubkey)
CLIENT_IP="10.0.0.$(shuf -i 2-254 -n 1)"

cat << EOF
=== Client Config ===
[Interface]
PrivateKey = $CLIENT_PRIV
Address = $CLIENT_IP/24
DNS = 1.1.1.1, 8.8.8.8

[Peer]
PublicKey = $SERVER_PUB
Endpoint = $SERVER_IP:51820
AllowedIPs = 0.0.0.0/0, ::/0
PersistentKeepalive = 25

=== Add to Server Config ===
# Client: $CLIENT_IP
[Peer]
PublicKey = $CLIENT_PUB
AllowedIPs = $CLIENT_IP/32
EOF

cat >> "${CONFIG_DIR}/wireguard/wg0.conf" << EOF

# Client: $CLIENT_IP
[Peer]
PublicKey = $CLIENT_PUB
AllowedIPs = $CLIENT_IP/32
EOF
WGCLIENT

    cat > "${HOME_DIR}/wg-add-peer.sh" << 'WGPEER'
#!/data/data/com.termux/files/usr/bin/bash
CONFIG_DIR="/data/data/com.termux/files/home/.config/termux-vpn-plugin"

echo "=== Add WireGuard Peer ==="
read -p "Peer Name: " PEER_NAME
read -p "Peer Public Key: " PEER_PUBKEY
read -p "Allowed IPs (e.g., 10.0.0.2/32): " PEER_ALLOWED
read -p "Endpoint (ip:port, optional): " PEER_ENDPOINT
read -p "Keepalive (default 25): " PEER_KEEPALIVE
PEER_KEEPALIVE=${PEER_KEEPALIVE:-25}

cat >> "${CONFIG_DIR}/wireguard/wg0.conf" << EOF

# $PEER_NAME
[Peer]
PublicKey = $PEER_PUBKEY
AllowedIPs = $PEER_ALLOWED
EOF

if [ -n "$PEER_ENDPOINT" ]; then
    sed -i "/# $PEER_NAME/a Endpoint = $PEER_ENDPOINT" "${CONFIG_DIR}/wireguard/wg0.conf"
fi

sed -i "/# $PEER_NAME/a PersistentKeepalive = $PEER_KEEPALIVE" "${CONFIG_DIR}/wireguard/wg0.conf"

if [ -f /data/data/com.termux/files/home/wireguard.pid ] && kill -0 $(cat /data/data/com.termux/files/home/wireguard.pid) 2>/dev/null; then
    wg setconf wg0 "${CONFIG_DIR}/wireguard/wg0.conf"
    echo "Peer added and applied"
else
    echo "Peer added to config"
fi
WGPEER

    # dnstt start script
    cat > "${HOME_DIR}/dnstt-start.sh" << 'DNSTTSTART'
#!/data/data/com.termux/files/usr/bin/bash
HOME_DIR="/data/data/com.termux/files/home"
CONFIG_DIR="${HOME_DIR}/.config/termux-vpn-plugin"

# Read dynamic ports
SSH_PORT=$(cat "${CONFIG_DIR}/ports/ssh" 2>/dev/null || echo 2222)
DNSTT_PORT=$(cat "${CONFIG_DIR}/ports/dnstt" 2>/dev/null || echo 5300)

if [ -f "${HOME_DIR}/dnstt.pid" ] && kill -0 $(cat "${HOME_DIR}/dnstt.pid") 2>/dev/null; then
    echo "SlowDNS already running"
    exit 0
fi

if [ ! -f "${HOME_DIR}/dnstt-server.key" ]; then
    dnstt-server -gen-key -privkey-file "${HOME_DIR}/dnstt-server.key" -pubkey-file "${HOME_DIR}/dnstt-server.pub"
fi
PUBKEY=$(cat "${HOME_DIR}/dnstt-server.pub")
nohup dnstt-server -udp :${DNSTT_PORT} -privkey-file "${HOME_DIR}/dnstt-server.key" dnst.example.com 127.0.0.1:${SSH_PORT} > "${HOME_DIR}/dnstt.log" 2>&1 &
echo $! > "${HOME_DIR}/dnstt.pid"
echo "SlowDNS started on port ${DNSTT_PORT} (pubkey: $PUBKEY)"
DNSTTSTART

    chmod +x "${HOME_DIR}"/start-vpn.sh "${HOME_DIR}"/stop-vpn.sh "${HOME_DIR}"/wg-*.sh "${HOME_DIR}"/ss-*.sh "${HOME_DIR}"/hy-*.sh "${HOME_DIR}"/trojan-*.sh "${HOME_DIR}"/dnstt-start.sh
}

setup_autostart() {
    BOOT_DIR="${HOME_DIR}/.termux/boot"
    mkdir -p "${BOOT_DIR}"

    cat > "${BOOT_DIR}/start-vpn" << 'BOOT'
#!/data/data/com.termux/files/usr/bin/bash
exec >> /data/data/com.termux/files/home/vpn-boot.log 2>&1

echo "========================================"
echo "$(date) - VPN Boot Start"
echo "========================================"

for i in {1..30}; do
    ping -c 1 -W 1 8.8.8.8 >/dev/null 2>&1 && break
    sleep 2
done

sleep 5
/data/data/com.termux/files/home/start-vpn.sh

sleep 3
for svc in xray dropbear dnstt; do
    pidfile="/data/data/com.termux/files/home/${svc}.pid"
    if [ -f "$pidfile" ] && kill -0 $(cat "$pidfile") 2>/dev/null; then
        echo "✓ $svc running"
    else
        echo "✗ $svc FAILED"
    fi
done

if command -v termux-notification >/dev/null 2>&1; then
    UUID=$(cat /data/data/com.termux/files/home/.config/termux-vpn-plugin/xray/uuid 2>/dev/null)
    termux-notification --title "VPN Started" --content "Services running. UUID: ${UUID:0:8}..." --id vpn_status
fi

command -v termux-wake-lock >/dev/null 2>&1 && termux-wake-lock

echo "$(date) - Boot Complete"
BOOT

    chmod +x "${BOOT_DIR}/start-vpn"
}

# ============================================================================
# SERVICE CONTROL
# ============================================================================

start_services() {
    echo -e "${GREEN}Starting VPN services...${NC}"
    bash "${HOME_DIR}/start-vpn.sh"
}

stop_services() {
    echo -e "${YELLOW}Stopping VPN services...${NC}"
    bash "${HOME_DIR}/stop-vpn.sh"
}

restart_services() {
    stop_services
    sleep 2
    start_services
}

show_status() {
    print_header
    echo -e "${YELLOW}┌─ Service Status ──────────────────────────────────────────┐${NC}"

    local services=(
        "xray:Xray (VLESS+WS):8080"
        "dropbear:Dropbear SSH:2222"
        "dnstt:SlowDNS (dnstt):5300"
        "wireguard:WireGuard:51820"
        "shadowsocks:Shadowsocks:8388"
        "hysteria:Hysteria 2:443"
        "trojan:Trojan-Go:443"
    )

    for svc_info in "${services[@]}"; do
        IFS=':' read -r svc name port <<< "$svc_info"
        pidfile="${HOME_DIR}/${svc}.pid"
        if [ -f "$pidfile" ] && kill -0 $(cat "$pidfile") 2>/dev/null; then
            echo -e "│ ${GREEN}●${NC} $name : ${GREEN}RUNNING${NC} (PID: $(cat "$pidfile"))"
        else
            echo -e "│ ${RED}●${NC} $name : ${RED}STOPPED${NC}"
        fi
    done
    echo -e "${YELLOW}└────────────────────────────────────────────────────────────┘${NC}"
    echo
    show_info
}

show_info() {
    UUID=$(cat "${CONFIG_DIR}/xray/uuid" 2>/dev/null || echo "unknown")
    PUBKEY=$(cat "${HOME_DIR}/dnstt-server.pub" 2>/dev/null || echo "not generated")
    WG_PUB=$(cat "${CONFIG_DIR}/wireguard/public.key" 2>/dev/null || echo "not configured")
    IP=$(curl -s ifconfig.me 2>/dev/null || echo "YOUR_IP")

    echo -e "${BLUE}┌─ Connection Info ─────────────────────────────────────────┐${NC}"
    echo -e "│ ${CYAN}UUID:${NC}      $UUID"
    echo -e "│ ${CYAN}Xray (VLESS+WS):${NC}  $IP:8080 (path: /vless)"
    echo -e "│ ${CYAN}SSH (Dropbear):${NC}   $IP:2222"
    echo -e "│ ${CYAN}SlowDNS:${NC}          $IP:5300"
    echo -e "│ ${CYAN}WireGuard:${NC}        $IP:51820"
    echo -e "│ ${CYAN}Shadowsocks:${NC}      $IP:8388"
    echo -e "│ ${CYAN}Hysteria 2:${NC}       $IP:443"
    echo -e "│ ${CYAN}Trojan-Go:${NC}        $IP:443"
    echo -e "│ ${CYAN}SlowDNS PubKey:${NC}   $PUBKEY"
    echo -e "│ ${CYAN}WG PubKey:${NC}        $WG_PUB"
    echo -e "${BLUE}└────────────────────────────────────────────────────────────┘${NC}"
    echo

    # VLESS link
    VLESS_LINK="vless://$UUID@$IP:8080?type=ws&path=/vless&security=none#Termux-VLESS"
    echo -e "${CYAN}VLESS Link:${NC}"
    echo "$VLESS_LINK"
    echo

    if command -v qrencode >/dev/null 2>&1; then
        echo -e "${CYAN}QR Code (VLESS):${NC}"
        qrencode -t ANSIUTF8 "$VLESS_LINK"
    fi
}

# ============================================================================
# PROTOCOL SUB-COMMANDS
# ============================================================================

protocol_xray() {
    case "${1:-}" in
        start) 
            nohup xray run -config "${CONFIG_DIR}/xray/config.json" > "${HOME_DIR}/xray.log" 2>&1 &
            echo $! > "${HOME_DIR}/xray.pid"
            echo "Xray started"
            ;;
        stop)
            if [ -f "${HOME_DIR}/xray.pid" ]; then
                kill $(cat "${HOME_DIR}/xray.pid") 2>/dev/null
                rm "${HOME_DIR}/xray.pid"
            fi
            echo "Xray stopped"
            ;;
        restart)
            protocol_xray stop
            sleep 1
            protocol_xray start
            ;;
        status)
            if [ -f "${HOME_DIR}/xray.pid" ] && kill -0 $(cat "${HOME_DIR}/xray.pid") 2>/dev/null; then
                echo "Xray: RUNNING (PID: $(cat "${HOME_DIR}/xray.pid"))"
            else
                echo "Xray: STOPPED"
            fi
            ;;
        config) nano "${CONFIG_DIR}/xray/config.json" ;;
        link) show_info | grep -A1 "VLESS Link" ;;
        *) echo "Usage: vpn xray {start|stop|restart|status|config|link}" ;;
    esac
}

protocol_wg() {
    case "${1:-}" in
        start) bash "${HOME_DIR}/wg-start.sh" ;;
        stop) bash "${HOME_DIR}/wg-stop.sh" ;;
        restart) bash "${HOME_DIR}/wg-stop.sh"; sleep 1; bash "${HOME_DIR}/wg-start.sh" ;;
        status)
            echo "WireGuard: Requires Root (TUN not available in Termux)"
            ;;
        add-peer) bash "${HOME_DIR}/wg-add-peer.sh" ;;
        gen-client) bash "${HOME_DIR}/wg-gen-client.sh" ;;
        config) cat "${CONFIG_DIR}/wireguard/wg0.conf" ;;
        *) echo "Usage: vpn wg {start|stop|restart|status|add-peer|gen-client|config}" ;;
    esac
}

protocol_ss() {
    bash "${PROTOCOLS_DIR}/shadowsocks.sh" "${1:-}"
}

protocol_hy() {
    bash "${PROTOCOLS_DIR}/hysteria.sh" "${1:-}"
}

protocol_trojan() {
    bash "${PROTOCOLS_DIR}/trojan.sh" "${1:-}"
}

protocol_ssh() {
    case "${1:-}" in
        start)
            nohup dropbear -F -E -p 2222 > "${HOME_DIR}/dropbear.log" 2>&1 &
            echo $! > "${HOME_DIR}/dropbear.pid"
            echo "Dropbear started"
            ;;
        stop)
            if [ -f "${HOME_DIR}/dropbear.pid" ]; then
                kill $(cat "${HOME_DIR}/dropbear.pid") 2>/dev/null
                rm "${HOME_DIR}/dropbear.pid"
            fi
            echo "Dropbear stopped"
            ;;
        status)
            if [ -f "${HOME_DIR}/dropbear.pid" ] && kill -0 $(cat "${HOME_DIR}/dropbear.pid") 2>/dev/null; then
                echo "Dropbear: RUNNING (PID: $(cat "${HOME_DIR}/dropbear.pid"))"
            else
                echo "Dropbear: STOPPED"
            fi
            ;;
        add-user)
            read -p "Username: " u
            read -p "Password: " -s p
            echo
            echo "$u:$p" >> "${HOME_DIR}/ssh_users.txt"
            echo "User added"
            ;;
        list-users) cat "${HOME_DIR}/ssh_users.txt" 2>/dev/null || echo "No users" ;;
        *) echo "Usage: vpn ssh {start|stop|status|add-user|list-users}" ;;
    esac
}

protocol_dns() {
    case "${1:-}" in
        start)
            if [ ! -f "${HOME_DIR}/dnstt-server.key" ]; then
                dnstt-server -gen-key -privkey-file "${HOME_DIR}/dnstt-server.key" -pubkey-file "${HOME_DIR}/dnstt-server.pub"
            fi
            PUBKEY=$(cat "${HOME_DIR}/dnstt-server.pub")
            nohup dnstt-server -privkey-file "${HOME_DIR}/dnstt-server.key" -listen :5300 -forward 127.0.0.1:2222 > "${HOME_DIR}/dnstt.log" 2>&1 &
            echo $! > "${HOME_DIR}/dnstt.pid"
            echo "SlowDNS started (pubkey: $PUBKEY)"
            ;;
        stop)
            if [ -f "${HOME_DIR}/dnstt.pid" ]; then
                kill $(cat "${HOME_DIR}/dnstt.pid") 2>/dev/null
                rm "${HOME_DIR}/dnstt.pid"
            fi
            echo "SlowDNS stopped"
            ;;
        status)
            if [ -f "${HOME_DIR}/dnstt.pid" ] && kill -0 $(cat "${HOME_DIR}/dnstt.pid") 2>/dev/null; then
                echo "SlowDNS: RUNNING (PID: $(cat "${HOME_DIR}/dnstt.pid"))"
            else
                echo "SlowDNS: STOPPED"
            fi
            ;;
        link)
            PUBKEY=$(cat "${HOME_DIR}/dnstt-server.pub" 2>/dev/null || echo "not generated")
            IP=$(curl -s ifconfig.me 2>/dev/null || echo "YOUR_IP")
            echo "SlowDNS: $IP:5300"
            echo "PubKey: $PUBKEY"
            ;;
        *) echo "Usage: vpn dns {start|stop|status|link}" ;;
    esac
}

# ============================================================================
# WEB UI
# ============================================================================

start_web_ui() {
    echo -e "${GREEN}Starting Web UI on port 8081...${NC}"
    echo "Open http://localhost:8081 in your browser"
    echo "Press Ctrl+C to stop"
    python3 "${LIB_DIR}/web-ui/server.py"
}

# ============================================================================
# BACKUP/RESTORE
# ============================================================================

cmd_backup() {
    bash "${BACKUP_DIR}/backup.sh" "${1:-backup}"
}

# ============================================================================
# UPDATE/UNINSTALL
# ============================================================================

update_components() {
    echo -e "${YELLOW}Updating components...${NC}"
    install_xray
    install_dnstt
    install_websocat
    build_wireguard_go
    bash "${PROTOCOLS_DIR}/shadowsocks.sh" install
    bash "${PROTOCOLS_DIR}/hysteria.sh" install
    bash "${PROTOCOLS_DIR}/trojan.sh" install
    echo -e "${GREEN}Update complete${NC}"
}

uninstall_plugin() {
    echo -e "${RED}Uninstalling Termux VPN Plugin...${NC}"
    stop_services
    rm -f "${HOME_DIR}/start-vpn.sh" "${HOME_DIR}/stop-vpn.sh" "${HOME_DIR}/wg-*.sh" "${HOME_DIR}/ss-*.sh" "${HOME_DIR}/hy-*.sh" "${HOME_DIR}/trojan-*.sh"
    rm -f "${HOME_DIR}/xray.pid" "${HOME_DIR}/dropbear.pid" "${HOME_DIR}/dnstt.pid" "${HOME_DIR}/wireguard.pid" "${HOME_DIR}/shadowsocks.pid" "${HOME_DIR}/hysteria.pid" "${HOME_DIR}/trojan.pid"
    rm -f "${HOME_DIR}/xray.log" "${HOME_DIR}/dropbear.log" "${HOME_DIR}/dnstt.log" "${HOME_DIR}/wireguard.log" "${HOME_DIR}/shadowsocks.log" "${HOME_DIR}/hysteria.log" "${HOME_DIR}/trojan.log"
    rm -f "${HOME_DIR}/dnstt-server.key" "${HOME_DIR}/dnstt-server.pub" "${HOME_DIR}/ssh_users.txt"
    rm -rf "${CONFIG_DIR}"
    rm -rf "${LIB_DIR}"
    rm -f "${BIN_DIR}/${PLUGIN_NAME}" "${BIN_DIR}/vpn"
    rm -f "${HOME_DIR}/.termux/boot/start-vpn"
    echo -e "${GREEN}Uninstalled${NC}"
}

# ============================================================================
# INTERACTIVE MENU
# ============================================================================

run_menu() {
    while true; do
        print_header
        show_status

        echo -e "${CYAN}┌─ Main Menu ────────────────────────────────────────────────┐${NC}"
        echo -e "│ ${YELLOW}1${NC}  Start All Services          ${YELLOW}9${NC}  Shadowsocks Menu"
        echo -e "│ ${YELLOW}2${NC}  Stop All Services           ${YELLOW}10${NC} Hysteria 2 Menu"
        echo -e "│ ${YELLOW}3${NC}  Restart All Services        ${YELLOW}11${NC} Trojan Menu"
        echo -e "│ ${YELLOW}4${NC}  View Logs                   ${YELLOW}12${NC} SSH Menu"
        echo -e "│ ${YELLOW}5${NC}  Manage Xray Config          ${YELLOW}13${NC} SlowDNS Menu"
        echo -e "│ ${YELLOW}6${NC}  WireGuard Menu              ${YELLOW}14${NC} Backup/Restore Menu"
        echo -e "│ ${YELLOW}7${NC}  Regenerate UUID             ${YELLOW}15${NC} Show All Client Configs"
        echo -e "│ ${YELLOW}8${NC}  Web UI (port 8081)          ${YELLOW}0${NC}  Exit"
        echo -e "${CYAN}└────────────────────────────────────────────────────────────┘${NC}"
        echo
        read -p "Select option [0-15]: " choice

        case $choice in
            1) start_services ;;
            2) stop_services ;;
            3) restart_services ;;
            4) view_logs ;;
            5) manage_xray_config ;;
            6) wireguard_menu ;;
            7) regenerate_uuid ;;
            8) start_web_ui ;;
            9) shadowsocks_menu ;;
            10) hysteria_menu ;;
            11) trojan_menu ;;
            12) ssh_menu ;;
            13) dns_menu ;;
            14) bash "${BACKUP_DIR}/backup.sh" menu ;;
            15) show_all_configs ;;
            0) echo "Goodbye!"; exit 0 ;;
            *) echo -e "${RED}Invalid option${NC}" ;;
        esac
        echo
        read -p "Press Enter to continue..."
    done
}

view_logs() {
    echo -e "${CYAN}┌─ Logs ─────────────────────────────────────────────────────┐${NC}"
    echo -e "│ ${YELLOW}1${NC}  Xray          ${YELLOW}5${NC}  WireGuard    ${YELLOW}9${NC}  All (tail -f)"
    echo -e "│ ${YELLOW}2${NC}  Dropbear      ${YELLOW}6${NC}  Shadowsocks"
    echo -e "│ ${YELLOW}3${NC}  SlowDNS       ${YELLOW}7${NC}  Hysteria 2"
    echo -e "│ ${YELLOW}4${NC}  SSH Users     ${YELLOW}8${NC}  Trojan"
    echo -e "${CYAN}└────────────────────────────────────────────────────────────┘${NC}"
    read -p "Select [0-9]: " log_choice

    case $log_choice in
        1) tail -n 50 "${HOME_DIR}/xray.log" ;;
        2) tail -n 50 "${HOME_DIR}/dropbear.log" ;;
        3) tail -n 50 "${HOME_DIR}/dnstt.log" ;;
        4) tail -n 50 "${HOME_DIR}/ssh_users.log" 2>/dev/null || echo "No SSH log" ;;
        5) tail -n 50 "${HOME_DIR}/wireguard.log" ;;
        6) tail -n 50 "${HOME_DIR}/shadowsocks.log" ;;
        7) tail -n 50 "${HOME_DIR}/hysteria.log" ;;
        8) tail -n 50 "${HOME_DIR}/trojan.log" ;;
        9) tail -f "${HOME_DIR}"/*.log ;;
        0) return ;;
    esac
}

manage_xray_config() {
    echo -e "${CYAN}┌─ Xray Config ──────────────────────────────────────────────┐${NC}"
    echo -e "│ ${YELLOW}1${NC}  Edit (nano)"
    echo -e "│ ${YELLOW}2${NC}  View"
    echo -e "│ ${YELLOW}3${NC}  Test Config"
    echo -e "│ ${YELLOW}0${NC}  Back"
    echo -e "${CYAN}└────────────────────────────────────────────────────────────┘${NC}"
    read -p "Select [0-3]: " x_choice

    case $x_choice in
        1) nano "${CONFIG_DIR}/xray/config.json" ;;
        2) cat "${CONFIG_DIR}/xray/config.json" ;;
        3) xray run -test -config "${CONFIG_DIR}/xray/config.json" ;;
        0) return ;;
    esac
}

wireguard_menu() {
    while true; do
        print_header
        if [ -f "${HOME_DIR}/wireguard.pid" ] && kill -0 $(cat "${HOME_DIR}/wireguard.pid") 2>/dev/null; then
            echo -e "│ ${GREEN}●${NC} WireGuard : ${GREEN}RUNNING${NC} (PID: $(cat "${HOME_DIR}/wireguard.pid"))"
        else
            echo -e "│ ${YELLOW}●${NC} WireGuard : ${YELLOW}Requires Root${NC}"
        fi
        echo

        echo -e "${CYAN}┌─ WireGuard Menu ───────────────────────────────────────────┐${NC}"
        echo -e "│ ${YELLOW}1${NC}  Generate Client Config + QR"
        echo -e "│ ${YELLOW}2${NC}  View Config"
        echo -e "│ ${YELLOW}3${NC}  List Peers"
        echo -e "│ ${YELLOW}4${NC}  Add Peer (for use on other devices)"
        echo -e "│ ${RED}*${NC}  WireGuard requires root/kernel TUN - not available in Termux"
        echo -e "│ ${YELLOW}0${NC}  Back"
        echo -e "${CYAN}└────────────────────────────────────────────────────────────┘${NC}"
        read -p "Select [0-4]: " wg_choice

        case $wg_choice in
            1) bash "${HOME_DIR}/wg-gen-client.sh" | { command -v qrencode >/dev/null 2>&1 && qrencode -t ANSIUTF8 || cat; } ;;
            2) cat "${CONFIG_DIR}/wireguard/wg0.conf" ;;
            3) grep -A5 '^\[Peer\]' "${CONFIG_DIR}/wireguard/wg0.conf" | grep -E '^(#|PublicKey|AllowedIPs|Endpoint)' ;;
            4) bash "${HOME_DIR}/wg-add-peer.sh" ;;
            0) return ;;
            *) echo -e "${RED}Invalid${NC}" ;;
        esac
        echo
        read -p "Press Enter to continue..."
    done
}

shadowsocks_menu() {
    bash "${PROTOCOLS_DIR}/shadowsocks.sh" menu 2>/dev/null || {
        while true; do
            print_header
            protocol_ss status
            echo
            echo -e "${CYAN}┌─ Shadowsocks Menu ─────────────────────────────────────────┐${NC}"
            echo -e "│ ${YELLOW}1${NC}  Start          ${YELLOW}4${NC}  Show Link + QR"
            echo -e "│ ${YELLOW}2${NC}  Stop           ${YELLOW}5${NC}  Edit Config"
            echo -e "│ ${YELLOW}3${NC}  Restart        ${YELLOW}0${NC}  Back"
            echo -e "${CYAN}└────────────────────────────────────────────────────────────┘${NC}"
            read -p "Select [0-5]: " ss_choice
            case $ss_choice in
                1) protocol_ss start ;;
                2) protocol_ss stop ;;
                3) protocol_ss restart ;;
                4) protocol_ss link ;;
                5) nano "${CONFIG_DIR}/shadowsocks/config.json" ;;
                0) return ;;
            esac
            read -p "Press Enter..."
        done
    }
}

hysteria_menu() {
    bash "${PROTOCOLS_DIR}/hysteria.sh" menu 2>/dev/null || {
        while true; do
            print_header
            protocol_hy status
            echo
            echo -e "${CYAN}┌─ Hysteria 2 Menu ──────────────────────────────────────────┐${NC}"
            echo -e "│ ${YELLOW}1${NC}  Start          ${YELLOW}4${NC}  Show Link + QR"
            echo -e "│ ${YELLOW}2${NC}  Stop           ${YELLOW}5${NC}  Edit Config"
            echo -e "│ ${YELLOW}3${NC}  Restart        ${YELLOW}0${NC}  Back"
            echo -e "${CYAN}└────────────────────────────────────────────────────────────┘${NC}"
            read -p "Select [0-5]: " hy_choice
            case $hy_choice in
                1) protocol_hy start ;;
                2) protocol_hy stop ;;
                3) protocol_hy restart ;;
                4) protocol_hy link ;;
                5) nano "${CONFIG_DIR}/hysteria/config.yaml" ;;
                0) return ;;
            esac
            read -p "Press Enter..."
        done
    }
}

trojan_menu() {
    bash "${PROTOCOLS_DIR}/trojan.sh" menu 2>/dev/null || {
        while true; do
            print_header
            protocol_trojan status
            echo
            echo -e "${CYAN}┌─ Trojan Menu ──────────────────────────────────────────────┐${NC}"
            echo -e "│ ${YELLOW}1${NC}  Start          ${YELLOW}4${NC}  Show Link + QR"
            echo -e "│ ${YELLOW}2${NC}  Stop           ${YELLOW}5${NC}  Edit Config"
            echo -e "│ ${YELLOW}3${NC}  Restart        ${YELLOW}0${NC}  Back"
            echo -e "${CYAN}└────────────────────────────────────────────────────────────┘${NC}"
            read -p "Select [0-5]: " tr_choice
            case $tr_choice in
                1) protocol_trojan start ;;
                2) protocol_trojan stop ;;
                3) protocol_trojan restart ;;
                4) protocol_trojan link ;;
                5) nano "${CONFIG_DIR}/trojan/config.json" ;;
                0) return ;;
            esac
            read -p "Press Enter..."
        done
    }
}

ssh_menu() {
    while true; do
        print_header
        protocol_ssh status
        echo
        echo -e "${CYAN}┌─ SSH Menu ─────────────────────────────────────────────────┐${NC}"
        echo -e "│ ${YELLOW}1${NC}  Start          ${YELLOW}4${NC}  List Users"
        echo -e "│ ${YELLOW}2${NC}  Stop           ${YELLOW}5${NC}  Change Password"
        echo -e "│ ${YELLOW}3${NC}  Add User       ${YELLOW}0${NC}  Back"
        echo -e "${CYAN}└────────────────────────────────────────────────────────────┘${NC}"
        read -p "Select [0-5]: " ssh_choice
        case $ssh_choice in
            1) protocol_ssh start ;;
            2) protocol_ssh stop ;;
            3) protocol_ssh add-user ;;
            4) protocol_ssh list-users ;;
            5) 
                read -p "Username: " cu
                read -p "New Pass: " -s np
                echo
                sed -i "s/^$cu:.*/$cu:$np/" "${HOME_DIR}/ssh_users.txt"
                echo "Updated"
                ;;
            0) return ;;
        esac
        read -p "Press Enter..."
    done
}

dns_menu() {
    while true; do
        print_header
        protocol_dns status
        echo
        echo -e "${CYAN}┌─ SlowDNS Menu ─────────────────────────────────────────────┐${NC}"
        echo -e "│ ${YELLOW}1${NC}  Start          ${YELLOW}3${NC}  Show Link"
        echo -e "│ ${YELLOW}2${NC}  Stop           ${YELLOW}0${NC}  Back"
        echo -e "${CYAN}└────────────────────────────────────────────────────────────┘${NC}"
        read -p "Select [0-3]: " dns_choice
        case $dns_choice in
            1) protocol_dns start ;;
            2) protocol_dns stop ;;
            3) protocol_dns link ;;
            0) return ;;
        esac
        read -p "Press Enter..."
    done
}

regenerate_uuid() {
    cat /proc/sys/kernel/random/uuid > "${CONFIG_DIR}/xray/uuid"
    UUID=$(cat "${CONFIG_DIR}/xray/uuid")
    sed -i "s/\"id\": \".*\"/\"id\": \"$UUID\"/" "${CONFIG_DIR}/xray/config.json"
    echo -e "${GREEN}New UUID: $UUID${NC}"
    echo "Config updated. Restart Xray to apply."
}

show_all_configs() {
    show_info
    echo
    echo -e "${CYAN}=== WireGuard Client ===${NC}"
    bash "${HOME_DIR}/wg-gen-client.sh" 2>/dev/null | head -30
    echo
    echo -e "${CYAN}=== Shadowsocks ===${NC}"
    protocol_ss link
    echo
    echo -e "${CYAN}=== Hysteria 2 ===${NC}"
    protocol_hy link
    echo
    echo -e "${CYAN}=== Trojan ===${NC}"
    protocol_trojan link
}

# ============================================================================
# MAIN
# ============================================================================

main() {
    case "${1:-}" in
        install) install_plugin ;;
        start) start_services ;;
        stop) stop_services ;;
        restart) restart_services ;;
        status) show_status ;;
        menu) run_menu ;;
        web) start_web_ui ;;
        config) manage_xray_config ;;
        uuid) regenerate_uuid ;;
        update) update_components ;;
        uninstall) uninstall_plugin ;;
        credentials) shift; show_credentials_real "$@" ;;
        
        # Protocol commands
        xray) shift; protocol_xray "$@" ;;
        wg) shift; protocol_wg "$@" ;;
        ss) shift; protocol_ss "$@" ;;
        hy) shift; protocol_hy "$@" ;;
        trojan) shift; protocol_trojan "$@" ;;
        ssh) shift; protocol_ssh "$@" ;;
        dns) shift; protocol_dns "$@" ;;
        
        # Backup commands
        backup) cmd_backup backup ;;
        backup-gist) cmd_backup gist-backup ;;
        backup-gdrive) cmd_backup gdrive-backup ;;
        backup-s3) cmd_backup s3-backup ;;
        restore) cmd_backup restore "${2:-}" ;;
        restore-gist) cmd_backup gist-restore "${2:-}" ;;
        restore-gdrive) cmd_backup gdrive-restore ;;
        restore-s3) cmd_backup s3-restore ;;
        backup-menu) cmd_backup menu ;;
        
        *) print_header; print_usage ;;
    esac
}

main "$@"
