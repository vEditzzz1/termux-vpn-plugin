# Termux VPN Plugin - Docker Image
# Multi-arch: linux/arm64, linux/arm/v7, linux/amd64, linux/386
# Usage: docker run -d --name vpn --cap-add=NET_ADMIN --device=/dev/net/tun -p 8080:8080 -p 2222:2222 -p 5300:5300/udp -p 51820:51820/udp -p 8388:8388 -p 443:443 ghcr.io/username/termux-vpn-plugin:latest

FROM termux/termux:latest

# Install dependencies
RUN apt-get update && apt-get install -y \
    curl wget unzip tar gzip bzip2 coreutils \
    dropbear openssh-client screen tmux git \
    golang wireguard-tools python3 qrencode \
    jq rclone awscli \
    && rm -rf /var/lib/apt/lists/*

# Create plugin user
RUN useradd -m -s /bin/bash termux && \
    echo "termux ALL=(ALL) NOPASSWD:ALL" >> /etc/sudoers

# Set up directories
ENV HOME=/home/termux
ENV PLUGIN_NAME=termux-vpn-plugin
ENV CONFIG_DIR=/home/termux/.config/termux-vpn-plugin

WORKDIR /home/termux

# Copy plugin files
COPY termux-vpn-plugin.sh /usr/local/bin/vpn
COPY protocols/ /usr/local/lib/termux-vpn-plugin/protocols/
COPY backup/ /usr/local/lib/termux-vpn-plugin/backup/
COPY web-ui/ /usr/local/lib/termux-vpn-plugin/web-ui/
COPY termux-boot/start-vpn /usr/local/lib/termux-vpn-plugin/boot/start-vpn

RUN chmod +x /usr/local/bin/vpn && \
    chmod +x /usr/local/lib/termux-vpn-plugin/protocols/*.sh && \
    chmod +x /usr/local/lib/termux-vpn-plugin/backup/*.sh && \
    chmod +x /usr/local/lib/termux-vpn-plugin/boot/start-vpn && \
    chown -R termux:termux /home/termux

USER termux

# Expose ports
EXPOSE 8080 2222 5300/udp 51820/udp 8388 443 8081

# Health check
HEALTHCHECK --interval=30s --timeout=10s --start-period=60s --retries=3 \
    CMD vpn status | grep -q "RUNNING" || exit 1

# Entry point
ENTRYPOINT ["/usr/local/bin/vpn"]
CMD ["start"]
