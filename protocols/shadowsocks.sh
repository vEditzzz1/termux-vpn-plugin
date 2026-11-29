#!/data/data/com.termux/files/usr/bin/bash
# Shadowsocks 2022 (SS-2022) setup for Termux
# Part of termux-vpn-plugin

set -e

PLUGIN_NAME="termux-vpn-plugin"
HOME_DIR="/data/data/com.termux/files/home"
CONFIG_DIR="${HOME_DIR}/.config/${PLUGIN_NAME}/shadowsocks"
BIN_DIR="/data/data/com.termux/files/usr/bin"
LIB_DIR="/data/data/com.termux/files/usr/lib/${PLUGIN_NAME}"

SS_VERSION="v1.18.0"  # shadowsocks-rust version

install_shadowsocks() {
    echo "Installing Shadowsocks (ss-rust)..."
    
    cd /data/data/com.termux/files/usr/tmp
    
    # Determine architecture
    ARCH=$(uname -m)
    case $ARCH in
        aarch64) SS_ARCH="aarch64-unknown-linux-musl" ;;
        armv7l|armv8l) SS_ARCH="armv7-unknown-linux-musleabihf" ;;
        x86_64) SS_ARCH="x86_64-unknown-linux-musl" ;;
        i686) SS_ARCH="i686-unknown-linux-musl" ;;
        *) echo "Unsupported architecture: $ARCH"; exit 1 ;;
    esac
    
    # Use curl with -L to follow redirects
    curl -fsSL "https://github.com/shadowsocks/shadowsocks-rust/releases/download/${SS_VERSION}/shadowsocks-${SS_VERSION}.${SS_ARCH}.tar.xz" -o "shadowsocks-${SS_VERSION}.${SS_ARCH}.tar.xz"
    tar -xf "shadowsocks-${SS_VERSION}.${SS_ARCH}.tar.xz"
    chmod +x ssserver sslocal ssmanager ssurl
    mv ssserver sslocal ssmanager ssurl "${BIN_DIR}/"
    rm "shadowsocks-${SS_VERSION}.${SS_ARCH}.tar.xz"
    
    echo "Shadowsocks ${SS_VERSION} installed"
}

create_config() {
    mkdir -p "${CONFIG_DIR}"
    
    if [ ! -f "${CONFIG_DIR}/config.json" ]; then
        # Generate random 32-byte password (base64 = 44 chars for 2022-blake3-aes-256-gcm)
        PASSWORD=$(openssl rand -base64 32)
        
        cat > "${CONFIG_DIR}/config.json" << EOF
{
  "server": "0.0.0.0",
  "server_port": 8388,
  "password": "${PASSWORD}",
  "method": "2022-blake3-aes-256-gcm",
  "timeout": 300,
  "fast_open": true,
  "nameserver": "1.1.1.1",
  "mode": "tcp_and_udp"
}
EOF
        echo "Generated config with password: ${PASSWORD}"
    fi
}

start_shadowsocks() {
    local pidfile="${HOME_DIR}/shadowsocks.pid"
    local logfile="${HOME_DIR}/shadowsocks.log"
    
    if [ -f "${pidfile}" ] && kill -0 $(cat "${pidfile}") 2>/dev/null; then
        echo "Shadowsocks already running (PID: $(cat "${pidfile}"))"
        return 0
    fi
    
    echo "Starting Shadowsocks on port 8388..."
    nohup ssserver -c "${CONFIG_DIR}/config.json" > "${logfile}" 2>&1 &
    echo $! > "${pidfile}"
    sleep 1
    
    if kill -0 $(cat "${pidfile}") 2>/dev/null; then
        echo "Shadowsocks started (PID: $(cat "${pidfile}"))"
    else
        echo "Failed to start Shadowsocks"
        cat "${logfile}"
        return 1
    fi
}

stop_shadowsocks() {
    local pidfile="${HOME_DIR}/shadowsocks.pid"
    
    if [ -f "${pidfile}" ]; then
        kill $(cat "${pidfile}") 2>/dev/null
        rm "${pidfile}"
        echo "Shadowsocks stopped"
    else
        echo "Shadowsocks not running"
    fi
}

restart_shadowsocks() {
    stop_shadowsocks
    sleep 1
    start_shadowsocks
}

show_status() {
    if [ -f "${HOME_DIR}/shadowsocks.pid" ] && kill -0 $(cat "${HOME_DIR}/shadowsocks.pid") 2>/dev/null; then
        echo "Shadowsocks: RUNNING (PID: $(cat "${HOME_DIR}/shadowsocks.pid"))"
    else
        echo "Shadowsocks: STOPPED"
    fi
}

show_link() {
    local config="${CONFIG_DIR}/config.json"
    if [ ! -f "${config}" ]; then
        echo "Config not found"
        return 1
    fi
    
    local password=$(grep '"password"' "${config}" | cut -d'"' -f4)
    local method=$(grep '"method"' "${config}" | cut -d'"' -f4)
    local port=$(grep '"server_port"' "${config}" | cut -d':' -f2 | tr -d ' ,')
    local ip=$(curl -s ifconfig.me 2>/dev/null || echo "YOUR_SERVER_IP")
    
    # SS URI format: ss://base64(method:password)@ip:port#name
    local userinfo=$(echo -n "${method}:${password}" | base64 -w0)
    local ss_link="ss://${userinfo}@${ip}:${port}#Termux-Shadowsocks"
    
    echo "Shadowsocks Link:"
    echo "${ss_link}"
    echo
    
    if command -v qrencode >/dev/null 2>&1; then
        echo "QR Code:"
        qrencode -t ANSIUTF8 "${ss_link}"
    fi
}

case "${1:-}" in
    install) install_shadowsocks ;;
    config) create_config ;;
    start) start_shadowsocks ;;
    stop) stop_shadowsocks ;;
    restart) restart_shadowsocks ;;
    status) show_status ;;
    link) show_link ;;
    *) echo "Usage: $0 {install|config|start|stop|restart|status|link}" ;;
esac
