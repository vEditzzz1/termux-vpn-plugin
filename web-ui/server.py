#!/data/data/com.termux/files/usr/bin/python3
# Termux VPN Web UI - Simple HTTP API + Static Frontend
# Run: python3 server.py
# Access: http://localhost:8081

import http.server
import socketserver
import json
import subprocess
import os
import signal
import threading
import time
from pathlib import Path
from urllib.parse import urlparse, parse_qs

HOME = Path.home()
CONFIG_DIR = HOME / ".config" / "xray"
PID_DIR = HOME
LOG_DIR = HOME

PORT = 8081

class VPNAPIHandler(http.server.SimpleHTTPRequestHandler):
    def __init__(self, *args, **kwargs):
        super().__init__(*args, directory=str(Path(__file__).parent / "static"), **kwargs)

    def do_GET(self):
        parsed = urlparse(self.path)
        path = parsed.path

        if path == "/api/status":
            self.send_json(get_status())
        elif path == "/api/info":
            self.send_json(get_info())
        elif path == "/api/logs":
            q = parse_qs(parsed.query)
            service = q.get("service", ["all"])[0]
            lines = int(q.get("lines", [50])[0])
            self.send_json(get_logs(service, lines))
        elif path == "/api/xray/config":
            self.send_json(read_xray_config())
        elif path == "/api/wg/status":
            self.send_json(get_wg_status())
        elif path == "/api/wg/config":
            self.send_json(read_wg_config())
        elif path == "/api/wg/peers":
            self.send_json(get_wg_peers())
        else:
            # Serve static files
            if path == "/" or path == "":
                self.path = "/index.html"
            return super().do_GET()

    def do_POST(self):
        parsed = urlparse(self.path)
        path = parsed.path
        content_length = int(self.headers.get('Content-Length', 0))
        body = self.rfile.read(content_length).decode('utf-8') if content_length else "{}"
        data = json.loads(body) if body else {}

        if path == "/api/control":
            action = data.get("action")
            service = data.get("service", "all")
            result = control_service(action, service)
            self.send_json(result)
        elif path == "/api/xray/config":
            result = write_xray_config(data)
            self.send_json(result)
        elif path == "/api/wg/peer/add":
            result = add_wg_peer(data)
            self.send_json(result)
        elif path == "/api/wg/peer/remove":
            result = remove_wg_peer(data)
            self.send_json(result)
        elif path == "/api/wg/generate-client":
            result = generate_wg_client()
            self.send_json(result)
        elif path == "/api/uuid/regenerate":
            result = regenerate_uuid()
            self.send_json(result)
        else:
            self.send_json({"error": "Not found"}, 404)

    def send_json(self, data, status=200):
        self.send_response(status)
        self.send_header("Content-Type", "application/json")
        self.send_header("Access-Control-Allow-Origin", "*")
        self.end_headers()
        self.wfile.write(json.dumps(data).encode())

    def log_message(self, format, *args):
        pass  # Suppress default log

def run_cmd(cmd, timeout=10):
    try:
        result = subprocess.run(cmd, shell=True, capture_output=True, text=True, timeout=timeout)
        return result.returncode == 0, result.stdout.strip(), result.stderr.strip()
    except subprocess.TimeoutExpired:
        return False, "", "Timeout"
    except Exception as e:
        return False, "", str(e)

def is_running(pidfile):
    path = PID_DIR / pidfile
    if path.exists():
        try:
            pid = int(path.read_text().strip())
            os.kill(pid, 0)
            return True, pid
        except:
            return False, None
    return False, None

def get_status():
    services = {
        "xray": {"pidfile": "xray.pid", "name": "Xray (VLESS+WS)", "port": 8080},
        "dropbear": {"pidfile": "dropbear.pid", "name": "Dropbear SSH", "port": 2222},
        "dnstt": {"pidfile": "dnstt.pid", "name": "SlowDNS (dnstt)", "port": 5300},
        "wireguard": {"pidfile": "wireguard.pid", "name": "WireGuard", "port": 51820},
    }
    status = {}
    for key, svc in services.items():
        running, pid = is_running(svc["pidfile"])
        status[key] = {
            "name": svc["name"],
            "port": svc["port"],
            "running": running,
            "pid": pid
        }
    return {"services": status}

def get_info():
    uuid = (CONFIG_DIR / "uuid").read_text().strip() if (CONFIG_DIR / "uuid").exists() else "unknown"
    pubkey = (HOME / "dnstt-server.pub").read_text().strip() if (HOME / "dnstt-server.pub").exists() else "not generated"
    ip = "auto-detect"
    try:
        import urllib.request
        ip = urllib.request.urlopen("https://ifconfig.me", timeout=5).read().decode().strip()
    except:
        pass

    wg_pub = (HOME / ".config" / "wireguard" / "public.key").read_text().strip() if (HOME / ".config" / "wireguard" / "public.key").exists() else "not configured"

    return {
        "uuid": uuid,
        "dnstt_pubkey": pubkey,
        "wg_pubkey": wg_pub,
        "server_ip": ip,
        "xray_port": 8080,
        "ssh_port": 2222,
        "dnstt_port": 5300,
        "wg_port": 51820,
        "vless_link": f"vless://{uuid}@{ip}:8080?type=ws&path=/vless&security=none#Termux-VLESS" if uuid != "unknown" else ""
    }

def get_logs(service, lines=50):
    log_files = {
        "xray": "xray.log",
        "dropbear": "dropbear.log",
        "dnstt": "dnstt.log",
        "wireguard": "wireguard.log",
    }
    if service == "all":
        result = {}
        for svc, logf in log_files.items():
            path = LOG_DIR / logf
            if path.exists():
                content = path.read_text()
                result[svc] = "\n".join(content.splitlines()[-lines:])
            else:
                result[svc] = "No log file"
        return {"logs": result}
    else:
        logf = log_files.get(service)
        if logf:
            path = LOG_DIR / logf
            if path.exists():
                content = path.read_text()
                return {"logs": {service: "\n".join(content.splitlines()[-lines:])}}
        return {"logs": {service: "Service not found"}}

def control_service(action, service):
    scripts = {
        "xray": ("~/start-vpn.sh", "~/stop-vpn.sh"),  # These start/stop all
        "all": ("~/start-vpn.sh", "~/stop-vpn.sh"),
    }

    # For individual service control, we'd need separate scripts
    # For now, use the combined scripts
    if action == "start":
        if service in ["all", "xray"]:
            ok, out, err = run_cmd("~/start-vpn.sh")
            return {"success": ok, "output": out, "error": err}
    elif action == "stop":
        if service in ["all", "xray"]:
            ok, out, err = run_cmd("~/stop-vpn.sh")
            return {"success": ok, "output": out, "error": err}
    elif action == "restart":
        ok, out, err = run_cmd("~/stop-vpn.sh")
        time.sleep(2)
        ok2, out2, err2 = run_cmd("~/start-vpn.sh")
        return {"success": ok and ok2, "output": out + "\n" + out2, "error": err + "\n" + err2}

    return {"success": False, "error": f"Unknown action/service: {action} {service}"}

def read_xray_config():
    config_file = CONFIG_DIR / "config.json"
    if config_file.exists():
        return json.loads(config_file.read_text())
    return {"error": "Config not found"}

def write_xray_config(data):
    CONFIG_DIR.mkdir(parents=True, exist_ok=True)
    config_file = CONFIG_DIR / "config.json"
    config_file.write_text(json.dumps(data, indent=2))
    return {"success": True}

def get_wg_status():
    running, pid = is_running("wireguard.pid")
    return {"running": running, "pid": pid}

def read_wg_config():
    config_file = HOME / ".config" / "wireguard" / "wg0.conf"
    if config_file.exists():
        return {"config": config_file.read_text()}
    return {"config": "", "error": "Not configured"}

def get_wg_peers():
    config_file = HOME / ".config" / "wireguard" / "wg0.conf"
    peers = []
    if config_file.exists():
        content = config_file.read_text()
        # Simple parsing
        sections = content.split("[Peer]")
        for i, section in enumerate(sections[1:], 1):
            lines = section.strip().split("\n")
            peer = {"id": i}
            for line in lines:
                if "=" in line:
                    k, v = line.split("=", 1)
                    peer[k.strip().lower()] = v.strip()
            peers.append(peer)
    return {"peers": peers}

def add_wg_peer(data):
    config_file = HOME / ".config" / "wireguard" / "wg0.conf"
    name = data.get("name", "peer")
    pubkey = data.get("public_key", "")
    allowed = data.get("allowed_ips", "")
    endpoint = data.get("endpoint", "")
    keepalive = data.get("keepalive", "25")

    if not pubkey or not allowed:
        return {"success": False, "error": "Missing required fields"}

    entry = f"\n# {name}\n[Peer]\nPublicKey = {pubkey}\nAllowedIPs = {allowed}"
    if endpoint:
        entry += f"\nEndpoint = {endpoint}"
    entry += f"\nPersistentKeepalive = {keepalive}"

    with open(config_file, "a") as f:
        f.write(entry)

    # Apply if running
    running, _ = is_running("wireguard.pid")
    if running:
        run_cmd("wg setconf wg0 " + str(config_file))

    return {"success": True}

def remove_wg_peer(data):
    # Simplified - would need proper config parsing
    return {"success": False, "error": "Not implemented yet"}

def generate_wg_client():
    ok, priv, _ = run_cmd("wg genkey")
    if not ok:
        return {"success": False, "error": "Failed to generate key"}
    ok, pub, _ = run_cmd(f"echo '{priv}' | wg pubkey")
    if not ok:
        return {"success": False, "error": "Failed to generate public key"}

    import random
    client_ip = f"10.0.0.{random.randint(2, 254)}"
    server_pub = (HOME / ".config" / "wireguard" / "public.key").read_text().strip() if (HOME / ".config" / "wireguard" / "public.key").exists() else ""
    server_ip = "auto"
    try:
        import urllib.request
        server_ip = urllib.request.urlopen("https://ifconfig.me", timeout=5).read().decode().strip()
    except:
        pass

    client_config = f"""[Interface]
PrivateKey = {priv}
Address = {client_ip}/24
DNS = 1.1.1.1, 8.8.8.8

[Peer]
PublicKey = {server_pub}
Endpoint = {server_ip}:51820
AllowedIPs = 0.0.0.0/0, ::/0
PersistentKeepalive = 25"""

    server_entry = f"\n# Client: {client_ip}\n[Peer]\nPublicKey = {pub}\nAllowedIPs = {client_ip}/32"

    config_file = HOME / ".config" / "wireguard" / "wg0.conf"
    with open(config_file, "a") as f:
        f.write(server_entry)

    return {"success": True, "client_config": client_config, "client_ip": client_ip, "server_pubkey": pub}

def regenerate_uuid():
    import uuid
    new_uuid = str(uuid.uuid4())
    CONFIG_DIR.mkdir(parents=True, exist_ok=True)
    (CONFIG_DIR / "uuid").write_text(new_uuid)

    # Update Xray config
    config_file = CONFIG_DIR / "config.json"
    if config_file.exists():
        config = json.loads(config_file.read_text())
        for inbound in config.get("inbounds", []):
            for client in inbound.get("settings", {}).get("clients", []):
                client["id"] = new_uuid
        config_file.write_text(json.dumps(config, indent=2))

    return {"success": True, "uuid": new_uuid}

if __name__ == "__main__":
    os.chdir(Path(__file__).parent)
    with socketserver.TCPServer(("", PORT), VPNAPIHandler) as httpd:
        print(f"VPN Web UI running on http://localhost:{PORT}")
        print(f"API endpoints at http://localhost:{PORT}/api/*")
        httpd.serve_forever()
