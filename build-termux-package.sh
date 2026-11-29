#!/bin/bash
# Build Termux .deb package for termux-vpn-plugin
# Usage: ./build-termux-package.sh <termux_arch> <go_arch>
# Example: ./build-termux-package.sh aarch64 arm64

set -euo pipefail

TERMUX_ARCH="${1:-aarch64}"
GO_ARCH="${2:-arm64}"
VERSION="${3:-$(git describe --tags --always --dirty 2>/dev/null || echo 'dev')}"

PLUGIN_NAME="termux-vpn-plugin"
BUILD_DIR="$(pwd)/build/${TERMUX_ARCH}"
OUTPUT_DIR="$(pwd)/output"
DEB_NAME="${PLUGIN_NAME}_${VERSION#v}_${TERMUX_ARCH}.deb"

# Termux package directories
PREFIX="/data/data/com.termux/files/usr"
BINDIR="${PREFIX}/bin"
LIBDIR="${PREFIX}/lib/${PLUGIN_NAME}"
ETCDIR="${PREFIX}/etc/${PLUGIN_NAME}"
SHAREDIR="${PREFIX}/share/${PLUGIN_NAME}"
DOCDIR="${PREFIX}/share/doc/${PLUGIN_NAME}"

echo "=== Building ${PLUGIN_NAME} ${VERSION} for ${TERMUX_ARCH} ==="

# Clean and create build directories
rm -rf "${BUILD_DIR}"
mkdir -p "${BUILD_DIR}/DEBIAN"
mkdir -p "${BUILD_DIR}${BINDIR}"
mkdir -p "${BUILD_DIR}${LIBDIR}"
mkdir -p "${BUILD_DIR}${ETCDIR}"
mkdir -p "${BUILD_DIR}${SHAREDIR}"
mkdir -p "${BUILD_DIR}${DOCDIR}"
mkdir -p "${OUTPUT_DIR}"

# Generate control file
cat > "${BUILD_DIR}/DEBIAN/control" << EOF
Package: ${PLUGIN_NAME}
Version: ${VERSION#v}
Architecture: ${TERMUX_ARCH}
Maintainer: Termux VPN Plugin <https://github.com/termux-vpn-plugin>
Description: Complete VPN server suite for Termux (Xray, WireGuard, Shadowsocks, Hysteria, SlowDNS, SSH)
 Homepage: https://github.com/termux-vpn-plugin
Depends: dropbear, wireguard-tools, golang, python3, qrencode, curl, wget, unzip, tar, gzip, bzip2, coreutils, screen, tmux, git, openssh-tools
Section: net
Priority: optional
Installed-Size: $(du -sk "${BUILD_DIR}" | cut -f1)
EOF

# Generate postinst script
cat > "${BUILD_DIR}/DEBIAN/postinst" << 'POSTINST'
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
POSTINST

chmod +x "${BUILD_DIR}/DEBIAN/postinst"

# Generate prerm script
cat > "${BUILD_DIR}/DEBIAN/prerm" << 'PRERM'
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
PRERM

chmod +x "${BUILD_DIR}/DEBIAN/prerm"

# Generate postrm script
cat > "${BUILD_DIR}/DEBIAN/postrm" << 'POSTRM'
#!/bin/bash
set -e

PLUGIN_NAME="termux-vpn-plugin"
HOME_DIR="/data/data/com.termux/files/home"

if [ "$1" = "purge" ]; then
    # Remove all user data
    rm -rf "${HOME_DIR}/.config/${PLUGIN_NAME}"
    rm -rf "${HOME_DIR}/.termux/boot/start-vpn"
    rm -f "${HOME_DIR}/start-vpn.sh" "${HOME_DIR}/stop-vpn.sh" "${HOME_DIR}/wg-*.sh"
    rm -f "${HOME_DIR}/xray.pid" "${HOME_DIR}/dropbear.pid" "${HOME_DIR}/dnstt.pid" "${HOME_DIR}/wireguard.pid"
    rm -f "${HOME_DIR}/xray.log" "${HOME_DIR}/dropbear.log" "${HOME_DIR}/dnstt.log" "${HOME_DIR}/wireguard.log"
    rm -f "${HOME_DIR}/dnstt-server.key" "${HOME_DIR}/dnstt-server.pub" "${HOME_DIR}/ssh_users.txt"
    echo "All ${PLUGIN_NAME} data removed"
fi
POSTRM

chmod +x "${BUILD_DIR}/DEBIAN/postrm"

# Copy main plugin script
echo "Copying plugin scripts..."
cp termux-vpn-plugin.sh "${BUILD_DIR}${BINDIR}/${PLUGIN_NAME}"
chmod +x "${BUILD_DIR}${BINDIR}/${PLUGIN_NAME}"

# Copy web UI
echo "Copying web UI..."
cp -r web-ui "${BUILD_DIR}${LIBDIR}/"

# Copy boot script
mkdir -p "${BUILD_DIR}${LIBDIR}/boot"
cp termux-boot/start-vpn "${BUILD_DIR}${LIBDIR}/boot/start-vpn"
chmod +x "${BUILD_DIR}${LIBDIR}/boot/start-vpn"

# Copy additional protocol scripts
mkdir -p "${BUILD_DIR}${LIBDIR}/protocols"
cp protocols/*.sh "${BUILD_DIR}${LIBDIR}/protocols/"
chmod +x "${BUILD_DIR}${LIBDIR}/protocols/"*.sh

# Copy backup/restore scripts
mkdir -p "${BUILD_DIR}${LIBDIR}/backup"
cp backup/*.sh "${BUILD_DIR}${LIBDIR}/backup/"
chmod +x "${BUILD_DIR}${LIBDIR}/backup/"*.sh

# Copy documentation
cp README.md "${BUILD_DIR}${DOCDIR}/"
cp LICENSE "${BUILD_DIR}${DOCDIR}/" 2>/dev/null || true

# Create default configs
mkdir -p "${BUILD_DIR}${ETCDIR}/xray"
mkdir -p "${BUILD_DIR}${ETCDIR}/wireguard"
mkdir -p "${BUILD_DIR}${ETCDIR}/shadowsocks"
mkdir -p "${BUILD_DIR}${ETCDIR}/hysteria"

cat > "${BUILD_DIR}${ETCDIR}/xray/config.json.template" << 'XRAYEOF'
{
  "log": { "loglevel": "warning" },
  "inbounds": [
    {
      "port": 8080,
      "protocol": "vless",
      "settings": {
        "clients": [{ "id": "UUID_PLACEHOLDER", "flow": "xtls-rprx-vision" }],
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
XRAYEOF

cat > "${BUILD_DIR}${ETCDIR}/wireguard/wg0.conf.template" << 'WGEOF'
[Interface]
PrivateKey = PRIVATE_KEY_PLACEHOLDER
Address = 10.0.0.1/24
ListenPort = 51820
MTU = 1420
WGEOF

cat > "${BUILD_DIR}${ETCDIR}/shadowsocks/config.json.template" << 'SSEOF'
{
  "server": "0.0.0.0",
  "server_port": 8388,
  "password": "PASSWORD_PLACEHOLDER",
  "method": "2022-blake3-aes-256-gcm",
  "timeout": 300,
  "fast_open": true,
  "nameserver": "1.1.1.1",
  "mode": "tcp_and_udp"
}
SSEOF

cat > "${BUILD_DIR}${ETCDIR}/hysteria/config.yaml.template" << 'HYEOF'
listen: :443
auth:
  type: password
  password: PASSWORD_PLACEHOLDER
tls:
  cert: /data/data/com.termux/files/home/.config/termux-vpn-plugin/hysteria/cert.pem
  key: /data/data/com.termux/files/home/.config/termux-vpn-plugin/hysteria/key.pem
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
HYEOF

# Build the .deb package
echo "Building .deb package..."
cd "${BUILD_DIR}/.."
dpkg-deb --build --root-owner-group "${TERMUX_ARCH}" "${OUTPUT_DIR}/${DEB_NAME}"

# Verify
echo "Package created: ${OUTPUT_DIR}/${DEB_NAME}"
dpkg-deb --info "${OUTPUT_DIR}/${DEB_NAME}"
dpkg-deb --contents "${OUTPUT_DIR}/${DEB_NAME}"

# Generate checksum
cd "${OUTPUT_DIR}"
sha256sum "${DEB_NAME}" > "${DEB_NAME}.sha256"
cat "${DEB_NAME}.sha256"

echo "=== Build complete ==="
