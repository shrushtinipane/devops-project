# DevOps 1 Project
Deploying a web app behind nginx with monitoring and automation.
Setup: run sudo ./scripts/setup.sh on a fresh Ubuntu VM, then scripts/health_check.sh to monitor it.
Monitoring: scripts/health_check.sh (disk, memory, CPU, /health) with thresholds set through environment variables.
