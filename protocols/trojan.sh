#!/data/data/com.termux/files/usr/bin/bash
# Trojan-Go setup for Termux
# Part of termux-vpn-plugin

set -e

PLUGIN_NAME="termux-vpn-plugin"
HOME_DIR="/data/data/com.termux/files/home"
CONFIG_DIR="${HOME_DIR}/.config/${PLUGIN_NAME}/trojan"
BIN_DIR="/data/data/com.termux/files/usr/bin"
LIB_DIR="/data/data/com.termux/files/usr/lib/${PLUGIN_NAME}"

# Use Trojan-Go (Go implementation, lighter than C++ Trojan)
TROJAN_GO_VERSION="v0.10.6"

install_trojan() {
    echo "Installing Trojan-Go..."
    
    cd /data/data/com.termux/files/usr/tmp
    
    ARCH=$(uname -m)
    case $ARCH in
        aarch64) TG_ARCH="linux-armv8" ;;
        armv7l|armv8l) TG_ARCH="linux-arm" ;;
        x86_64) TG_ARCH="linux-amd64" ;;
        i686) TG_ARCH="linux-386" ;;
        *) echo "Unsupported architecture: $ARCH"; exit 1 ;;
    esac
    
    curl -fsSL "https://github.com/p4gefau1t/trojan-go/releases/download/${TROJAN_GO_VERSION}/trojan-go-${TG_ARCH}.zip" -o "trojan-go-${TG_ARCH}.zip"
    unzip -o "trojan-go-${TG_ARCH}.zip" trojan-go
    chmod +x trojan-go
    mv trojan-go "${BIN_DIR}/"
    rm "trojan-go-${TG_ARCH}.zip"
    
    echo "Trojan-Go ${TROJAN_GO_VERSION} installed"
}

create_config() {
    mkdir -p "${CONFIG_DIR}"
    
    # Get dynamic port
    local TR_PORT=$(cat "${HOME_DIR}/.config/termux-vpn-plugin/ports/trojan" 2>/dev/null || echo 9443)
    
    if [ ! -f "${CONFIG_DIR}/config.json" ]; then
        # Generate random password
        PASSWORD=$(openssl rand -base64 32)
        
        cat > "${CONFIG_DIR}/config.json" << EOF
{
  "run_type": "server",
  "local_addr": "0.0.0.0",
  "local_port": ${TR_PORT},
  "remote_addr": "127.0.0.1",
  "remote_port": 8080,
  "password": ["${PASSWORD}"],
  "log_level": 1,
  "ssl": {
    "cert": "${CONFIG_DIR}/cert.pem",
    "key": "${CONFIG_DIR}/key.pem",
    "key_password": "",
    "cipher": "TLS_AES_128_GCM_SHA256:TLS_CHACHA20_POLY1305_SHA256:TLS_AES_256_GCM_SHA384",
    "cipher_tls13": "TLS_AES_128_GCM_SHA256:TLS_CHACHA20_POLY1305_SHA256:TLS_AES_256_GCM_SHA384",
    "prefer_server_cipher": true,
    "alpn": ["h2", "http/1.1"],
    "reuse_session": true,
    "session_ticket": false,
    "session_timeout": 600,
    "plain_http_response": "",
    "curves": "",
    "dhparam": ""
  },
  "tcp": {
    "prefer_ipv4": false,
    "no_delay": true,
    "keep_alive": true,
    "reuse_port": false,
    "fast_open": true,
    "fast_open_qlen": 20
  },
  "mysql": {
    "enabled": false,
    "server_addr": "127.0.0.1",
    "server_port": 3306,
    "database": "trojan",
    "username": "trojan",
    "password": "",
    "key": "",
    "cert": "",
    "ca": ""
  }
}
EOF
        echo "Generated config with password: ${PASSWORD}"
    fi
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

start_trojan() {
    local pidfile="${HOME_DIR}/trojan.pid"
    local logfile="${HOME_DIR}/trojan.log"
    
    if [ -f "${pidfile}" ] && kill -0 $(cat "${pidfile}") 2>/dev/null; then
        echo "Trojan already running (PID: $(cat "${pidfile}"))"
        return 0
    fi
    
    # Generate certificates if needed
    if [ ! -f "${CONFIG_DIR}/cert.pem" ] || [ ! -f "${CONFIG_DIR}/key.pem" ]; then
        echo "Generating certificates for Trojan..."
        generate_cert
    fi
    
    local TR_PORT=$(cat "${HOME_DIR}/.config/termux-vpn-plugin/ports/trojan" 2>/dev/null || echo 9443)
    
    echo "Starting Trojan-Go on port ${TR_PORT}..."
    nohup trojan-go -config "${CONFIG_DIR}/config.json" > "${logfile}" 2>&1 &
    echo $! > "${pidfile}"
    sleep 1
    
    if kill -0 $(cat "${pidfile}") 2>/dev/null; then
        echo "Trojan-Go started on port ${TR_PORT}"
    else
        echo "Failed to start Trojan"
        cat "${logfile}"
        return 1
    fi
}

stop_trojan() {
    local pidfile="${HOME_DIR}/trojan.pid"
    
    if [ -f "${pidfile}" ]; then
        kill $(cat "${pidfile}") 2>/dev/null
        rm "${pidfile}"
        echo "Trojan stopped"
    else
        echo "Trojan not running"
    fi
}

restart_trojan() {
    stop_trojan
    sleep 1
    start_trojan
}

show_status() {
    if [ -f "${HOME_DIR}/trojan.pid" ] && kill -0 $(cat "${HOME_DIR}/trojan.pid") 2>/dev/null; then
        echo "Trojan: RUNNING (PID: $(cat "${HOME_DIR}/trojan.pid"))"
    else
        echo "Trojan: STOPPED"
    fi
}

show_link() {
    local config="${CONFIG_DIR}/config.json"
    if [ ! -f "${config}" ]; then
        echo "Config not found"
        return 1
    fi
    
    local password=$(grep '"password"' "${config}" | head -1 | sed 's/.*"\(.*\)".*/\1/')
    local port=$(grep '"local_port"' "${config}" | sed 's/[^0-9]*//g')
    local ip=$(curl -s ifconfig.me 2>/dev/null || echo "YOUR_SERVER_IP")
    
    # Trojan URI format: trojan://password@ip:port?sni=xxx&alpn=h2/1#name
    local trojan_link="trojan://${password}@${ip}:${port}?sni=termux-vpn-plugin&alpn=h2,http/1.1#Termux-Trojan"
    
    echo "Trojan Link:"
    echo "${trojan_link}"
    echo
    
    if command -v qrencode >/dev/null 2>&1; then
        echo "QR Code:"
        qrencode -t ANSIUTF8 "${trojan_link}"
    fi
}

case "${1:-}" in
    install) install_trojan ;;
    config) create_config ;;
    start) start_trojan ;;
    stop) stop_trojan ;;
    restart) restart_trojan ;;
    status) show_status ;;
    link) show_link ;;
    *) echo "Usage: $0 {install|config|start|stop|restart|status|link}" ;;
esac
