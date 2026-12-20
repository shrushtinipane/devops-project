# Troubleshooting: 502 Bad Gateway

## Problem
Requests to http://localhost/health returned `502 Bad Gateway`.

## How it was caused (deliberate)
The application service was stopped:

    sudo systemctl stop webapp

## Diagnosis
1. `curl -I localhost/health` -> 502, so nginx is up but cannot get a response from the app.
2. `systemctl status webapp` -> inactive (dead): the app is not running.
3. `ss -tlnp` -> nginx listening on port 80, nothing listening on 127.0.0.1:8000.
4. `/var/log/nginx/webapp_error.log` -> "connect() failed (111: Connection refused) while connecting to upstream".

## Root cause
The upstream (gunicorn on port 8000) was down, so nginx's proxy_pass had nothing to connect to.

## Fix
    sudo systemctl start webapp

Verified with `curl -I localhost/health` -> 200 OK.

## Lessons learned
- 502 means the proxy works but the backend does not: check the backend first.
- Work outside-in: curl, then service status, then listening ports, then logs.
- Restart=on-failure does not restart a service that was stopped on purpose.
