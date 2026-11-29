# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [2.0.0] - 2024-XX-XX

### Added
- **Complete rewrite** as a proper Termux plugin with .deb package support
- **5 VPN protocols**: Xray (VLESS/VMESS), WireGuard, Shadowsocks 2022, Hysteria 2, Trojan-Go
- **Dropbear SSH** and **SlowDNS (dnstt)** support
- **Web UI Dashboard** on port 8081 with real-time monitoring
- **Interactive TUI menu** (Simple-Dimple style)
- **Auto-start on boot** via Termux:Boot
- **Config backup/restore** to:
  - Local filesystem
  - GitHub Gist (private)
  - Google Drive (via rclone)
  - S3 (via awscli)
- **Multi-architecture support**: aarch64, arm, x86_64, i686
- **Docker image** for server deployment
- **Termux-packages** compatible build script
- **GitHub Actions** CI/CD for automated releases
- **QR code generation** for all protocols
- **Protocol-specific commands** (`vpn xray`, `vpn wg`, `vpn ss`, etc.)

### Changed
- Modular architecture with separate protocol scripts
- Improved error handling and logging
- Better PID management for services
- Enhanced Web UI with protocol management tabs

### Fixed
- ARM64 binary compatibility for all components
- Port conflicts (uses non-privileged ports)
- Certificate generation for TLS protocols
- Wake lock acquisition for background operation

## [1.0.0] - 2024-XX-XX

### Added
- Initial release
- Xray (VLESS + WebSocket) support
- WireGuard userspace (wireguard-go)
- Dropbear SSH
- SlowDNS (dnstt)
- Basic TUI menu
- Termux:Boot auto-start
- Local config backup

---

## Release Notes Template

### [Unreleased]

#### Added
- 

#### Changed
- 

#### Fixed
- 

#### Removed
-
