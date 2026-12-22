#!/usr/bin/env bash
set -euo pipefail

if [[ "$(id -u)" -eq 0 ]]; then
  echo "Run this as your regular user, not with sudo." >&2
  exit 1
fi

if ! command -v apt-get >/dev/null 2>&1; then
  echo "This script currently supports Ubuntu and other apt-based systems." >&2
  exit 1
fi

sudo apt-get update
sudo apt-get install -y curl

# Install Tailscale from its official Linux package repository.
curl -fsSL https://tailscale.com/install.sh | sh

# Start Tailscale and display the authentication URL.
sudo tailscale up
