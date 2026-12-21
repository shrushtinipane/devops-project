#!/usr/bin/env bash
# setup.sh - reproduce the server setup on a fresh Ubuntu VM.
# Usage: sudo ./scripts/setup.sh   (run from inside the cloned repo)
set -euo pipefail

if [ "$EUID" -ne 0 ]; then
    echo "ERROR: run as root: sudo ./scripts/setup.sh" >&2
    exit 1
fi

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
APP_USER="webapp"
step() { echo; echo "==> $*"; }

step "Installing packages"
export DEBIAN_FRONTEND=noninteractive
apt-get update -y
apt-get install -y git nginx python3 python3-venv python3-pip openssh-server \
    ufw curl dnsutils iputils-ping net-tools htop sysstat

step "Creating service user and directories"
if ! id "$APP_USER" &>/dev/null; then
    useradd --system --no-create-home --shell /usr/sbin/nologin "$APP_USER"
fi
mkdir -p /opt/webapp /var/log/webapp /etc/webapp
chown -R "$APP_USER:$APP_USER" /opt/webapp /var/log/webapp
chown root:"$APP_USER" /etc/webapp
chmod 750 /opt/webapp /var/log/webapp /etc/webapp

step "Deploying application and config"
cp "$REPO_DIR/app/app.py" "$REPO_DIR/app/requirements.txt" /opt/webapp/
cp "$REPO_DIR/config/app.conf" /etc/webapp/app.conf
chown root:"$APP_USER" /etc/webapp/app.conf
chmod 640 /etc/webapp/app.conf
chown -R "$APP_USER:$APP_USER" /opt/webapp

step "Creating virtualenv and installing dependencies"
cd /tmp
if [ ! -d /opt/webapp/venv ]; then
    sudo -u "$APP_USER" python3 -m venv /opt/webapp/venv
fi
sudo -u "$APP_USER" /opt/webapp/venv/bin/pip install --no-cache-dir -r /opt/webapp/requirements.txt

step "Installing systemd service"
cp "$REPO_DIR/config/webapp.service" /etc/systemd/system/webapp.service
systemctl daemon-reload
systemctl enable webapp
systemctl restart webapp

step "Configuring nginx"
cp "$REPO_DIR/config/nginx-webapp.conf" /etc/nginx/sites-available/webapp
ln -sf /etc/nginx/sites-available/webapp /etc/nginx/sites-enabled/webapp
rm -f /etc/nginx/sites-enabled/default
nginx -t
systemctl enable nginx
systemctl reload nginx || systemctl restart nginx

step "Hardening SSH (only if a key is already installed)"
KEY_USER="${SUDO_USER:-}"
if [ -n "$KEY_USER" ] && [ -s "/home/$KEY_USER/.ssh/authorized_keys" ]; then
    cp "$REPO_DIR/config/sshd-hardening.conf" /etc/ssh/sshd_config.d/00-hardening.conf
    sshd -t
    systemctl restart ssh
else
    echo "WARNING: no authorized_keys found for '${KEY_USER:-unknown}'; skipping SSH hardening to avoid a lockout." >&2
fi

step "Configuring firewall"
bash "$REPO_DIR/scripts/firewall.sh"

step "Verifying"
sleep 2
if curl -fsS http://localhost/health; then
    echo
    echo "Setup complete."
else
    echo "ERROR: /health did not respond" >&2
    exit 1
fi
