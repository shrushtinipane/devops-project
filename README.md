# DevOps 1 Project: Deploying a Web App Behind nginx

## Purpose
A small Flask web app deployed the way a DevOps engineer would put it into production: a dedicated service user, a managed background service, an nginx reverse proxy, SSH hardening, a firewall, monitoring, and a repeatable setup script. Everything is kept in Git so a teammate can review and reproduce it.

## Architecture

    Client (browser / curl)
          |  HTTP :80
          v
    ufw firewall (allows only 22, 80, 443)
          v
    nginx reverse proxy (:80)
          |  proxy_pass -> 127.0.0.1:8000
          v
    gunicorn (2 workers), managed by systemd (webapp.service)
          |  runs as the unprivileged user "webapp"
          v
    Flask app: GET /  and  GET /health
    (settings from /etc/webapp/app.conf and environment variables)

gunicorn listens on localhost only, so the app can be reached only through nginx.

## Repository layout

| Path | Contents |
|---|---|
| app/ | Flask application and requirements.txt |
| config/ | app.conf, webapp.service, nginx-webapp.conf, sshd-hardening.conf |
| scripts/setup.sh | Rebuilds the whole server setup on a fresh Ubuntu VM |
| scripts/firewall.sh | ufw rules (SSH, HTTP, HTTPS only) |
| scripts/health_check.sh | Disk, memory, CPU and /health check with timestamped logs |
| docs/troubleshooting.md | The deliberate 502 incident: diagnosis and fix |
| docs/merge-conflict.md | The README merge conflict and how it was resolved |

## Setup (fresh Ubuntu VM)

    git clone https://github.com/shrushtinipane/devops-project.git
    cd devops-project
    sudo ./scripts/setup.sh

The script installs packages, creates the webapp service user and directories, deploys the app, installs the systemd service and nginx config, hardens SSH (only if a key is already installed), enables the firewall, and finishes by checking /health.

## Verify

    curl localhost/health          # {"status":"ok",...} through nginx
    systemctl status webapp        # active (running)
    sudo ufw status verbose        # only 22, 80, 443 allowed

## Configuration
- Settings file: /etc/webapp/app.conf (owned by root, group webapp, mode 640).
- Environment variables set in the systemd unit: APP_ENV, APP_CONFIG.
- Nothing is hard-coded in the application.

## Security
- The app runs as the webapp system user (no login shell, no home directory), never as root.
- SSH: key login only, passwords and root login disabled (config/sshd-hardening.conf).
- Firewall: default deny incoming; only ports 22, 80 and 443 are open.

## Monitoring

    ./scripts/health_check.sh

Checks disk, memory and CPU against thresholds (default 80%, override with DISK_THRESHOLD, MEM_THRESHOLD, CPU_THRESHOLD) and calls /health. Results are logged with timestamps to ~/webapp_health.log. Exit code 0 means healthy, 1 means a warning or failure, 2 means a required tool is missing.

## Git workflow
- Feature branches feature/health-monitor and feature/setup-script, each merged through a pull request.
- One merge conflict (README.md) was resolved and documented in docs/merge-conflict.md.
- The release is tagged v1.0.
