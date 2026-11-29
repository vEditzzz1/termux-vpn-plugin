#!/bin/bash
# Termux-packages style build script for termux-vpn-plugin
# Place in termux-packages/packages/termux-vpn-plugin/build.sh

TERMUX_PKG_HOMEPAGE=https://github.com/termux-vpn-plugin/termux-vpn-plugin
TERMUX_PKG_DESCRIPTION="Complete VPN server suite for Termux (Xray, WireGuard, Shadowsocks, Hysteria, Trojan, SSH, SlowDNS)"
TERMUX_PKG_LICENSE="MIT"
TERMUX_PKG_MAINTAINER="Termux VPN Plugin <https://github.com/termux-vpn-plugin>"
TERMUX_PKG_VERSION=2.0.0
TERMUX_PKG_SRCURL=https://github.com/termux-vpn-plugin/termux-vpn-plugin/archive/refs/tags/v${TERMUX_PKG_VERSION}.tar.gz
TERMUX_PKG_SHA256=SKIP_CHECKSUM
TERMUX_PKG_DEPENDS="dropbear, wireguard-tools, golang, python3, qrencode, curl, wget, unzip, tar, gzip, bzip2, coreutils, screen, tmux, git, openssh-tools, jq, rclone, awscli"
TERMUX_PKG_BUILD_IN_SRC=true
TERMUX_PKG_PLATFORM_INDEPENDENT=true

termux_step_make_install() {
    # Install main plugin script
    install -Dm700 "$TERMUX_PKG_SRCDIR/termux-vpn-plugin.sh" \
        "$TERMUX_PREFIX/bin/termux-vpn-plugin"
    
    # Create symlink
    ln -sf "$TERMUX_PREFIX/bin/termux-vpn-plugin" "$TERMUX_PREFIX/bin/vpn"
    
    # Install protocol scripts
    install -Dm700 "$TERMUX_PKG_SRCDIR/protocols/"*.sh \
        -t "$TERMUX_PREFIX/lib/termux-vpn-plugin/protocols/"
    
    # Install backup scripts
    install -Dm700 "$TERMUX_PKG_SRCDIR/backup/"*.sh \
        -t "$TERMUX_PREFIX/lib/termux-vpn-plugin/backup/"
    
    # Install web UI
    install -Dm644 "$TERMUX_PKG_SRCDIR/web-ui/server.py" \
        "$TERMUX_PREFIX/lib/termux-vpn-plugin/web-ui/server.py"
    install -Dm644 "$TERMUX_PKG_SRCDIR/web-ui/static/index.html" \
        "$TERMUX_PREFIX/lib/termux-vpn-plugin/web-ui/static/index.html"
    
    # Install boot script
    install -Dm700 "$TERMUX_PKG_SRCDIR/termux-boot/start-vpn" \
        "$TERMUX_PREFIX/lib/termux-vpn-plugin/boot/start-vpn"
}

termux_step_create_debscripts() {
    cat > "$TERMUX_PKG_TMPDIR/postinst" << 'EOF'
#!/bin/bash
set -e

PLUGIN_NAME="termux-vpn-plugin"
HOME_DIR="/data/data/com.termux/files/home"
PLUGIN_DIR="/data/data/com.termux/files/usr/lib/${PLUGIN_NAME}"

# Create symlinks
ln -sf "/data/data/com.termux/files/usr/bin/${PLUGIN_NAME}" "/data/data/com.termux/files/usr/bin/vpn"

# Set up Termux:Boot if available
BOOT_DIR="${HOME_DIR}/.termux/boot"
mkdir -p "${BOOT_DIR}"
if [ -f "${PLUGIN_DIR}/boot/start-vpn" ]; then
    cp "${PLUGIN_DIR}/boot/start-vpn" "${BOOT_DIR}/start-vpn"
    chmod +x "${BOOT_DIR}/start-vpn"
fi

# Run initial setup if not already done
if [ ! -f "${HOME_DIR}/.config/${PLUGIN_NAME}/.initialized" ]; then
    echo "Run 'vpn install' to set up VPN components"
    touch "${HOME_DIR}/.config/${PLUGIN_NAME}/.initialized"
fi

echo "${PLUGIN_NAME} installed successfully!"
echo "Run 'vpn install' to download and configure VPN components"
EOF

    cat > "$TERMUX_PKG_TMPDIR/prerm" << 'EOF'
#!/bin/bash
set -e

PLUGIN_NAME="termux-vpn-plugin"
HOME_DIR="/data/data/com.termux/files/home"

# Stop services if running
if command -v vpn >/dev/null 2>&1; then
    vpn stop 2>/dev/null || true
fi

# Remove boot script
rm -f "${HOME_DIR}/.termux/boot/start-vpn"

# Remove symlinks
rm -f "/data/data/com.termux/files/usr/bin/vpn"
rm -f "/data/data/com.termux/files/usr/bin/${PLUGIN_NAME}"
EOF

    cat > "$TERMUX_PKG_TMPDIR/postrm" << 'EOF'
#!/bin/bash
set -e

PLUGIN_NAME="termux-vpn-plugin"
HOME_DIR="/data/data/com.termux/files/home"

if [ "$1" = "purge" ]; then
    # Remove all user data
    rm -rf "${HOME_DIR}/.config/${PLUGIN_NAME}"
    rm -rf "${HOME_DIR}/.termux/boot/start-vpn"
    rm -f "${HOME_DIR}/start-vpn.sh" "${HOME_DIR}/stop-vpn.sh" "${HOME_DIR}/wg-*.sh" "${HOME_DIR}/ss-*.sh" "${HOME_DIR}/hy-*.sh" "${HOME_DIR}/trojan-*.sh"
    rm -f "${HOME_DIR}/xray.pid" "${HOME_DIR}/dropbear.pid" "${HOME_DIR}/dnstt.pid" "${HOME_DIR}/wireguard.pid" "${HOME_DIR}/shadowsocks.pid" "${HOME_DIR}/hysteria.pid" "${HOME_DIR}/trojan.pid"
    rm -f "${HOME_DIR}/xray.log" "${HOME_DIR}/dropbear.log" "${HOME_DIR}/dnstt.log" "${HOME_DIR}/wireguard.log" "${HOME_DIR}/shadowsocks.log" "${HOME_DIR}/hysteria.log" "${HOME_DIR}/trojan.log"
    rm -f "${HOME_DIR}/dnstt-server.key" "${HOME_DIR}/dnstt-server.pub" "${HOME_DIR}/ssh_users.txt"
    echo "All ${PLUGIN_NAME} data removed"
fi
EOF
}
