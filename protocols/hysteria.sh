#!/data/data/com.termux/files/usr/bin/bash
# Hysteria 2 setup for Termux
# Part of termux-vpn-plugin

set -e

PLUGIN_NAME="termux-vpn-plugin"
HOME_DIR="/data/data/com.termux/files/home"
CONFIG_DIR="${HOME_DIR}/.config/${PLUGIN_NAME}/hysteria"
BIN_DIR="/data/data/com.termux/files/usr/bin"
LIB_DIR="/data/data/com.termux/files/usr/lib/${PLUGIN_NAME}"

HYSTERIA_VERSION="v2.5.6"

install_hysteria() {
    echo "Installing Hysteria 2..."
    
    cd /data/data/com.termux/files/usr/tmp
    
    ARCH=$(uname -m)
    case $ARCH in
        aarch64) HY_ARCH="linux_arm64" ;;
        armv7l|armv8l) HY_ARCH="linux_arm" ;;
        x86_64) HY_ARCH="linux_amd64" ;;
        i686) HY_ARCH="linux_386" ;;
        *) echo "Unsupported architecture: $ARCH"; exit 1 ;;
    esac
    
    # Use curl with -L to follow redirects
    curl -fsSL "https://github.com/apernet/hysteria/releases/download/app%2F${HYSTERIA_VERSION}/hysteria-${HY_ARCH}.tar.gz" -o "hysteria-${HY_ARCH}.tar.gz"
    tar -xzf "hysteria-${HY_ARCH}.tar.gz"
    chmod +x hysteria
    mv hysteria "${BIN_DIR}/"
    rm "hysteria-${HY_ARCH}.tar.gz"
    
    echo "Hysteria ${HYSTERIA_VERSION} installed"
}

generate_cert() {
    mkdir -p "${CONFIG_DIR}"
    
    if [ ! -f "${CONFIG_DIR}/cert.pem" ] || [ ! -f "${CONFIG_DIR}/key.pem" ]; then
        echo "Generating self-signed certificate..."
        openssl req -x509 -newkey rsa:2048 -nodes -keyout "${CONFIG_DIR}/key.pem" \
            -out "${CONFIG_DIR}/cert.pem" -days 3650 \
            -subj "/CN=termux-vpn-plugin" \
            -addext "subjectAltName=IP:127.0.0.1,DNS:localhost"
        echo "Certificate generated"
    fi
}

create_config() {
    mkdir -p "${CONFIG_DIR}"
    generate_cert
    
    if [ ! -f "${CONFIG_DIR}/config.yaml" ]; then
        # Generate random password
        PASSWORD=$(openssl rand -base64 32 | tr -d "=+/" | cut -c1-32)
        
        cat > "${CONFIG_DIR}/config.yaml" << EOF
listen: :443

auth:
  type: password
  password: ${PASSWORD}

tls:
  cert: ${CONFIG_DIR}/cert.pem
  key: ${CONFIG_DIR}/key.pem

quic:
  initStreamReceiveWindow: 8388608
  maxStreamReceiveWindow: 8388608
  initConnReceiveWindow: 20971520
  maxConnReceiveWindow: 20971520

bandwidth:
  up: 100 mbps
  down: 100 mbps

ignoreClientBandwidth: false
disableUDP: false
udpIdleTimeout: 60s

# Obfuscation (optional)
# obfuscate:
#   type: salamander
#   password: obfs_password_here
EOF
        echo "Generated config with password: ${PASSWORD}"
    fi
}

start_hysteria() {
    local pidfile="${HOME_DIR}/hysteria.pid"
    local logfile="${HOME_DIR}/hysteria.log"
    
    if [ -f "${pidfile}" ] && kill -0 $(cat "${pidfile}") 2>/dev/null; then
        echo "Hysteria already running (PID: $(cat "${pidfile}"))"
        return 0
    fi
    
    echo "Starting Hysteria 2 on port 443..."
    nohup hysteria server -c "${CONFIG_DIR}/config.yaml" > "${logfile}" 2>&1 &
    echo $! > "${pidfile}"
    sleep 2
    
    if kill -0 $(cat "${pidfile}") 2>/dev/null; then
        echo "Hysteria started (PID: $(cat "${pidfile}"))"
    else
        echo "Failed to start Hysteria"
        cat "${logfile}"
        return 1
    fi
}

stop_hysteria() {
    local pidfile="${HOME_DIR}/hysteria.pid"
    
    if [ -f "${pidfile}" ]; then
        kill $(cat "${pidfile}") 2>/dev/null
        rm "${pidfile}"
        echo "Hysteria stopped"
    else
        echo "Hysteria not running"
    fi
}

show_hy_link() {
    local config="${CONFIG_DIR}/config.yaml"
    if [ ! -f "${config}" ]; then
        echo "Config not found"
        return 1
    fi
    
    local password=$(grep 'password:' "${config}" | head -1 | awk '{print $2}')
    local port=$(grep 'listen:' "${config}" | awk -F: '{print $2}')
    local ip=$(curl -s ifconfig.me 2>/dev/null || echo "YOUR_SERVER_IP")
    local obfs=$(grep -A1 'obfuscate:' "${config}" | grep 'password:' | awk '{print $2}' || echo "")
    
    # Hysteria 2 URI format: hy2://password@ip:port?insecure=1&obfs=salamander&obfs-password=xxx#name
    local hy_link="hy2://${password}@${ip}:${port}?insecure=1#Termux-Hysteria2"
    if [ -n "${obfs}" ]; then
        hy_link="${hy_link}&obfs=salamander&obfs-password=${obfs}"
    fi
    
    echo "Hysteria 2 Link:"
    echo "${hy_link}"
    echo
    
    if command -v qrencode >/dev/null 2>&1; then
        echo "QR Code:"
        qrencode -t ANSIUTF8 "${hy_link}"
    fi
}

case "${1:-}" in
    install) install_hysteria ;;
    config) create_config ;;
    start) start_hysteria ;;
    stop) stop_hysteria ;;
    restart) stop_hysteria; sleep 1; start_hysteria ;;
    status)
        if [ -f "${HOME_DIR}/hysteria.pid" ] && kill -0 $(cat "${HOME_DIR}/hysteria.pid") 2>/dev/null; then
            echo "Hysteria 2: RUNNING (PID: $(cat "${HOME_DIR}/hysteria.pid"))"
        else
            echo "Hysteria 2: STOPPED"
        fi
        ;;
    link) show_hy_link ;;
    *) echo "Usage: $0 {install|config|start|stop|restart|status|link}" ;;
esac
