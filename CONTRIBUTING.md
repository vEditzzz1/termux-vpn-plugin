# Contributing to Termux VPN Plugin

Thank you for your interest in contributing! This document provides guidelines for contributing to the project.

## Ways to Contribute

- 🐛 Report bugs
- 💡 Suggest features
- 📝 Improve documentation
- 🔧 Submit code changes
- 🧪 Test on different devices/architectures

## Development Setup

### Prerequisites

- Termux (from F-Droid)
- Git
- Basic knowledge of shell scripting

### Local Development

```bash
# Clone the repository
git clone https://github.com/termux-vpn-plugin/termux-vpn-plugin
cd termux-vpn-plugin

# Test the plugin locally
cp termux-vpn-plugin.sh /data/data/com.termux/files/usr/bin/vpn
chmod +x /data/data/com.termux/files/usr/bin/vpn

# Copy protocol scripts
mkdir -p /data/data/com.termux/files/usr/lib/termux-vpn-plugin/protocols
cp protocols/*.sh /data/data/com.termux/files/usr/lib/termux-vpn-plugin/protocols/
chmod +x /data/data/com.termux/files/usr/lib/termux-vpn-plugin/protocols/*.sh

# Copy backup scripts
mkdir -p /data/data/com.termux/files/usr/lib/termux-vpn-plugin/backup
cp backup/*.sh /data/data/com.termux/files/usr/lib/termux-vpn-plugin/backup/
chmod +x /data/data/com.termux/files/usr/lib/termux-vpn-plugin/backup/*.sh

# Copy web UI
mkdir -p /data/data/com.termux/files/usr/lib/termux-vpn-plugin/web-ui/static
cp web-ui/server.py /data/data/com.termux/files/usr/lib/termux-vpn-plugin/web-ui/
cp web-ui/static/index.html /data/data/com.termux/files/usr/lib/termux-vpn-plugin/web-ui/static/

# Test
vpn menu
```

## Code Style

### Shell Scripts

- Use `#!/data/data/com.termux/files/usr/bin/bash` shebang
- Follow [Google Shell Style Guide](https://google.github.io/styleguide/shellguide.html)
- Use `shellcheck` for linting: `shellcheck script.sh`
- Test with `bash -n script.sh` for syntax errors
- Use descriptive variable names
- Add comments for complex logic

### Python (Web UI)

- Follow PEP 8
- Use type hints where possible
- Keep functions small and focused

## Adding New Protocols

1. Create a new script in `protocols/` (e.g., `protocols/newprotocol.sh`)
2. Follow the existing pattern:
   - `install_<protocol>()` - Download and install binary
   - `create_config()` - Generate default config
   - `start_<protocol>()` - Start service with PID file
   - `stop_<protocol>()` - Stop service
   - `show_<protocol>_link()` - Display connection link + QR
3. Add protocol to main plugin:
   - Add install call in `install_plugin()`
   - Add protocol commands in `main()` case statement
   - Add menu entry in `run_menu()`
4. Update documentation in README.md

## Testing

### Manual Testing Checklist

- [ ] Fresh install on clean Termux
- [ ] All protocols start/stop correctly
- [ ] Web UI loads and functions
- [ ] Client configs work with major clients
- [ ] Auto-start works with Termux:Boot
- [ ] Backup/restore works (local, gist, gdrive, s3)
- [ ] Update command works
- [ ] Uninstall cleans up properly

### Architectures to Test

- aarch64 (ARM64) - Most common
- arm (ARM32) - Older devices
- x86_64 - Emulators, some Chrome OS
- i686 - Older x86 devices

## Pull Request Process

1. Fork the repository
2. Create a feature branch: `git checkout -b feature/amazing-feature`
3. Make your changes
4. Run linting: `shellcheck *.sh protocols/*.sh backup/*.sh`
5. Test thoroughly
6. Commit with conventional commits:
   - `feat: add new protocol support`
   - `fix: resolve memory leak in web UI`
   - `docs: update installation instructions`
   - `refactor: simplify protocol initialization`
7. Push to your fork
8. Open a Pull Request

## Release Process

Releases are automated via GitHub Actions:

1. Tag a release: `git tag v2.1.0 && git push origin v2.1.0`
2. GitHub Actions builds packages for all architectures
3. Creates GitHub Release with .deb files
4. Publishes Docker image to GHCR

## Code of Conduct

- Be respectful and inclusive
- Focus on constructive feedback
- Help others learn
- No harassment or discrimination

## Questions?

Open an issue for:
- Bug reports
- Feature requests
- Questions about contributing
- Architecture support requests

## License

By contributing, you agree that your contributions will be licensed under the MIT License.
