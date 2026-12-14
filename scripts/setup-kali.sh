#!/usr/bin/env bash
# One-time preparation of a Kali Linux machine: installs Docker + Compose.
# Run as your normal user (not root):  bash scripts/setup-kali.sh
set -Eeuo pipefail

if [ "$(id -u)" -eq 0 ]; then
  echo "Run this as a normal user (it uses sudo where needed)." >&2
  exit 1
fi

sudo apt-get update
sudo apt-get install -y docker.io curl ca-certificates git openssl sqlite3

# Compose v2 plugin is packaged under different names depending on the Kali/Debian release
if ! docker compose version >/dev/null 2>&1 && ! command -v docker-compose >/dev/null 2>&1; then
  for pkg in docker-compose-v2 docker-compose-plugin docker-compose; do
    if sudo apt-get install -y "$pkg"; then break; fi
  done
fi

sudo systemctl enable --now docker
sudo usermod -aG docker "$USER"

echo
echo "Docker installed. Log out and back in (or run: newgrp docker) so the 'docker' group applies."
echo "Verify with:  docker run --rm hello-world   and   docker compose version"
