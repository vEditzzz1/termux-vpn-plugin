# Termux VPN Plugin

[![Release](https://img.shields.io/github/v/release/vEditzzz1/termux-vpn-plugin?label=Latest%20Release)](https://github.com/vEditzzz1/termux-vpn-plugin/releases)
[![Build](https://github.com/vEditzzz1/termux-vpn-plugin/actions/workflows/release.yml/badge.svg)](https://github.com/vEditzzz1/termux-vpn-plugin/actions)
[![License](https://img.shields.io/github/license/vEditzzz1/termux-vpn-plugin)](LICENSE)
[![Termux](https://img.shields.io/badge/Termux-Compatible-blue)](https://termux.dev)

**Created by [vEditzzz](https://github.com/vEditzzz)**

A complete **VPN server suite for Termux on Android** - no root required. Runs entirely in userspace with support for multiple modern VPN protocols.

## Features

| Protocol | Default Port | Description | Client Apps |
|----------|--------------|-------------|-------------|
| **Xray (VLESS/VMESS/Trojan)** | 8080 | Modern VPN proxy with WebSocket/gRPC | v2rayNG, Shadowrocket, Clash, NekoBox |
| **WireGuard (userspace)** | 51820 | Full WireGuard via wireguard-go | WireGuard app, QR import |
| **Shadowsocks 2022** | 8388 | AEAD ciphers (2022-blake3-aes-256-gcm) | Shadowsocks, Clash, Surge |
| **Hysteria 2** | 8443 | QUIC-based, high performance | Hysteria, Shadowrocket, v2rayNG |
| **Trojan-Go** | 9443 | TLS-based, lightweight | Trojan, Shadowrocket, Clash |
| **Dropbear SSH** | 2222 | Lightweight SSH server | Termux, ConnectBot, Termius |
| **SlowDNS (dnstt)** | 5300 | DNS tunneling for captive portals | SlowDNS, HTTP Custom |

**Smart Port Management**: Automatically detects port conflicts and assigns available ports if defaults are in use.

## Quick Start

### Option 1: One-line Install (Recommended)

```bash
# In Termux (from F-Droid, NOT Play Store)
curl -fsSL https://raw.githubusercontent.com/vEditzzz1/termux-vpn-plugin/main/install-direct.sh | bash
vpn install
```

### Option 2: Manual .deb Install (when releases available)

```bash
# Download for your architecture (aarch64, arm, x86_64, i686)
curl -LO https://github.com/vEditzzz1/termux-vpn-plugin/releases/latest/download/termux-vpn-plugin_2.0.0_aarch64.deb
dpkg -i termux-vpn-plugin_2.0.0_aarch64.deb
vpn install
```

### Option 3: Docker

```bash
docker run -d --name vpn \
  --cap-add=NET_ADMIN \
  --device=/dev/net/tun \
  -p 8080:8080 \
  -p 2222:2222 \
  -p 5300:5300/udp \
  -p 51820:51820/udp \
  -p 8388:8388 \
  -p 8443:8443/udp \
  -p 9443:9443 \
  -p 8081:8081 \
  ghcr.io/vEditzzz1/termux-vpn-plugin:latest
```

## Requirements

- **Termux** (from F-Droid): https://f-droid.org/packages/com.termux/
- **Termux:API** (notifications, wake lock): https://f-droid.org/packages/com.termux.api/
- **Termux:Boot** (auto-start on boot): https://f-droid.org/packages/com.termux.boot/
- Android 7.0+ (API 24+)
- ARM64 device (most modern phones)

## Usage

```bash
# Interactive menu (recommended)
vpn menu

# Service control
vpn start
vpn stop
vpn restart
vpn status

# Protocol-specific commands
vpn xray start|stop|restart|status|config|link
vpn wg start|stop|restart|status|add-peer|gen-client|config
vpn ss start|stop|restart|status|config|link
vpn hy start|stop|restart|status|config|link
vpn trojan start|stop|restart|status|config|link
vpn ssh start|stop|status|add-user|list-users
vpn dns start|stop|status|link

# Web UI Dashboard
vpn web          # Opens http://localhost:8081

# Configuration
vpn config       # Edit Xray config
vpn uuid         # Regenerate UUID

# Backup/Restore
vpn backup              # Local backup
vpn backup-gist         # GitHub Gist (needs GITHUB_TOKEN)
vpn backup-gdrive       # Google Drive (needs rclone)
vpn backup-s3           # S3 (needs awscli)
vpn restore             # Restore from local
vpn restore-gist        # Restore from GitHub Gist
vpn backup-menu         # Interactive backup menu

# Maintenance
vpn update       # Update all components
vpn uninstall    # Remove everything
```

## Smart Port Management

The plugin automatically checks port availability and assigns alternative ports if defaults are in use:

```bash
# During install, you'll see:
Checking port availability...
Assigned ports:
  Xray:       8080
  SSH:        2222
  SlowDNS:    5300
  WireGuard:  51820
  Shadowsocks:8388
  Hysteria 2: 8443
  Trojan-Go:  9443
```

If a default port is in use, it automatically finds the next available port and updates all configurations.

### View Current Ports
```bash
vpn menu
# Select 15 - Show All Client Configs (shows current ports)
```

### Manual Port Override
Edit `~/.config/termux-vpn-plugin/ports/<protocol>` to manually set a port, then restart the service.

## Web UI Dashboard

Modern responsive dashboard at `http://localhost:8081` with:

- Real-time service status
- Connection info with QR codes
- Xray config editor (JSON)
- WireGuard peer management
- Live log viewer with filtering
- One-click service control

## Auto-start on Boot

1. Install **Termux:Boot** from F-Droid
2. Run `vpn install` (sets up boot script automatically)
3. Grant Termux:Boot permission to run at startup in Android settings

## Credentials Display

After installation, all credentials are displayed clearly:

```
╔══════════════════════════════════════════════════════════════╗
║  INSTALLATION COMPLETE - CREDENTIALS                         ║
╠══════════════════════════════════════════════════════════════╣
║  Server IP:     148.252.144.82
║  UUID:          dae66308-e006-4e22-a069-c61898ba81d4
╠══════════════════════════════════════════════════════════════╣
║  PASSWORDS (save these!):
║  Shadowsocks: QE0HDorFNhXZr2dDECclquUujMR0AWdoTPmvdhwrhwc
║  Hysteria 2:   EmNeiUMOYyYCKnT7dxBbhDGwsYP9vxuJ
║  Trojan-Go:    g0ddcZyyJwAgm4gdxzb25Zih7CHgpoex
╠══════════════════════════════════════════════════════════════╣
║  CLIENT LINKS:
║  VLESS:     vless://UUID@IP:8080?type=ws&path=/vless#Termux-VLESS
║  Shadowsocks: ss://base64@IP:8388#Termux-SS
║  Hysteria 2:  hy2://PASS@IP:8443?insecure=1#Termux-Hy2
║  Trojan:      trojan://PASS@IP:9443?sni=termux-vpn-plugin#Termux-Trojan
║  SlowDNS:     Server: IP:5300 | PubKey: KEY
║  WireGuard:   Endpoint: IP:51820
║  SSH:         ssh -p 2222 user@IP
╚══════════════════════════════════════════════════════════════╝
```

## Client Configuration

After `vpn install` or `vpn menu` → option 15, you'll get configs for all protocols:

### VLESS + WebSocket (Xray)
```
vless://UUID@SERVER_IP:8080?type=ws&path=/vless&security=none#Termux-VLESS
```

### WireGuard
```
[Interface]
PrivateKey = <generated>
Address = 10.0.0.x/24
DNS = 1.1.1.1, 8.8.8.8

[Peer]
PublicKey = <server public key>
Endpoint = SERVER_IP:51820
AllowedIPs = 0.0.0.0/0, ::/0
PersistentKeepalive = 25
```

### Shadowsocks 2022
```
ss://[redacted]@SERVER_IP:8388#Termux-SS
```

### Hysteria 2
```
hy2://PASSWORD@SERVER_IP:8443?insecure=1#Termux-Hysteria2
```

### Trojan
```
trojan://PASSWORD@SERVER_IP:9443?sni=termux-vpn-plugin&alpn=h2,http/1.1#Termux-Trojan
```

### SlowDNS
- Server: `SERVER_IP:5300`
- Public Key: (shown in status)

### SSH
```
ssh -p 2222 user@SERVER_IP
```

## Architecture

```
┌─────────────────────────────────────────────────────────────┐
│                      Termux (ARM64)                         │
│  ┌────────────┐ ┌─────────┐ ┌──────────┐ ┌──────────────┐  │
│  │   Xray     │ │WireGuard│ │Shadowsocks│ │  Hysteria 2  │  │
│  │ (VLESS/WS) │ │  -go    │ │  (SS-2022)│ │   (QUIC)     │  │
│  │   :8080    │ │  :51820 │ │  :8388   │ │    :8443     │  │
│  └────────────┘ └─────────┘ └──────────┘ └──────────────┘  │
│  ┌────────────┐ ┌─────────┐ ┌──────────┐ ┌──────────────┐  │
│  │  Trojan    │ │ Dropbear│ │   dnstt   │ │  Management  │  │
│  │  -Go       │ │   SSH   │ │(SlowDNS)  │ │  CLI/Web UI  │  │
│  │   :9443    │ │  :2222  │ │  :5300   │ │   :8081      │  │
│  └────────────┘ └─────────┘ └──────────┘ └──────────────┘  │
└─────────────────────────────────────────────────────────────┘
```

## Limitations (No Root)

- ❌ Ports < 1024 (uses 8080, 2222, 5300, 51820, 8388, 8443, 9443)
- ❌ Kernel WireGuard (uses userspace wireguard-go)
- ❌ Systemd services (uses Termux services / manual)
- ❌ IPv6 kernel params (sysctl)
- ✅ Full userspace networking works perfectly
- ✅ Smart port conflict resolution

## Directory Structure

```
/data/data/com.termux/files/
├── home/
│   ├── start-vpn.sh          # Start all services
│   ├── stop-vpn.sh           # Stop all services
│   ├── wg-*.sh               # WireGuard scripts
│   ├── ss-*.sh               # Shadowsocks scripts
│   ├── hy-*.sh               # Hysteria scripts
│   ├── trojan-*.sh           # Trojan scripts
│   ├── dnstt-start.sh        # SlowDNS start script
│   ├── .config/termux-vpn-plugin/
│   │   ├── ports/            # Dynamic port assignments
│   │   │   ├── xray          # Xray port
│   │   │   ├── ssh           # SSH port
│   │   │   ├── dnstt         # SlowDNS port
│   │   │   ├── wireguard     # WireGuard port
│   │   │   ├── shadowsocks   # Shadowsocks port
│   │   │   ├── hysteria      # Hysteria 2 port
│   │   │   └── trojan        # Trojan-Go port
│   │   ├── xray/
│   │   │   ├── config.json   # Xray config
│   │   │   └── uuid          # VLESS UUID
│   │   ├── wireguard/
│   │   │   ├── wg0.conf      # WireGuard config
│   │   │   ├── private.key
│   │   │   └── public.key
│   │   ├── shadowsocks/
│   │   │   └── config.json
│   │   ├── hysteria/
│   │   │   ├── config.yaml
│   │   │   ├── cert.pem
│   │   │   └── key.pem
│   │   └── trojan/
│   │       ├── config.json
│   │       ├── cert.pem
│   │       └── key.pem
│   └── .termux/boot/start-vpn # Auto-start script
└── usr/
    ├── bin/
    │   ├── vpn               # Main command (symlink)
    │   ├── xray
    │   ├── dropbear
    │   ├── dnstt-server
    │   ├── dnstt-client
    │   ├── websocat
    │   ├── wireguard-go
    │   ├── wg
    │   ├── ssserver
    │   ├── sslocal
    │   ├── hysteria
    │   └── trojan-go
    └── lib/termux-vpn-plugin/
        ├── protocols/        # Protocol scripts
        ├── backup/           # Backup/restore scripts
        ├── boot/             # Boot scripts
        └── web-ui/           # Web UI server
```

## Backup/Restore

### Local Backup
```bash
vpn backup
# Creates timestamped tarball in ~/.backup/termux-vpn-plugin/
```

### GitHub Gist (Private)
```bash
export GITHUB_TOKEN=[redacted]
vpn backup-gist
# Creates/updates a private gist with base64-encoded backup
```

### Google Drive
```bash
# Configure rclone first: rclone config (name: gdrive)
vpn backup-gdrive
```

### S3
```bash
# Configure awscli first: aws configure
export S3_BUCKET=my-bucket
export S3_PREFIX=termux-vpn-backups/
vpn backup-s3
```

## Building from Source

```bash
# Clone repo
git clone https://github.com/vEditzzz1/termux-vpn-plugin
cd termux-vpn-plugin

# Build for current architecture
./build-termux-package.sh aarch64 arm64

# Build for all architectures (requires Docker)
docker run --rm -v $(pwd):/build termux/termux-packages-builder \
  bash -c "cd /build && ./build-termux-package.sh aarch64 arm64"
```

## Credits

- [Xray-core](https://github.com/XTLS/Xray-core) - VPN proxy
- [wireguard-go](https://git.zx2c4.com/wireguard-go/) - Userspace WireGuard
- [shadowsocks-rust](https://github.com/shadowsocks/shadowsocks-rust) - Shadowsocks
- [Hysteria](https://github.com/apernet/hysteria) - Hysteria 2
- [Trojan-Go](https://github.com/p4gefau1t/trojan-go) - Trojan
- [dnstt](https://github.com/xtaci/dnstt) - DNS tunneling
- [websocat](https://github.com/vi/websocat) - WebSocket proxy
- [Dropbear](https://matt.ucc.asn.au/dropbear/dropbear.html) - SSH server

## License

MIT License - Feel free to modify and distribute.
