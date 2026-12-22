#!/usr/bin/env bash
set -euo pipefail

if [[ "$(id -u)" -eq 0 ]]; then
  echo "Run this as your regular user, not with sudo." >&2
  exit 1
fi

# Install Git and tools needed to configure the official GitHub CLI repository.
sudo apt-get update
sudo apt-get install -y git curl jq

# Configure GitHub CLI's official APT repository and signing key.
sudo install -d -m 0755 /etc/apt/keyrings
sudo curl -fsSL \
  https://cli.github.com/packages/githubcli-archive-keyring.gpg \
  -o /etc/apt/keyrings/githubcli-archive-keyring.gpg
sudo chmod go+r /etc/apt/keyrings/githubcli-archive-keyring.gpg

sudo install -d -m 0755 /etc/apt/sources.list.d
printf 'deb [arch=%s signed-by=/etc/apt/keyrings/githubcli-archive-keyring.gpg] https://cli.github.com/packages stable main\n' \
  "$(dpkg --print-architecture)" \
  | sudo tee /etc/apt/sources.list.d/github-cli.list > /dev/null

sudo apt-get update
sudo apt-get install -y gh

# Set the default branch for newly initialized repositories.
git config --global init.defaultBranch main

# Authenticate interactively with GitHub.
gh auth login --hostname github.com
gh auth status --hostname github.com

# Retrieve the authenticated GitHub account.
github_user="$(gh api user)"
github_login="$(printf '%s' "$github_user" | jq -r '.login')"
github_id="$(printf '%s' "$github_user" | jq -r '.id')"

if [[ -z "$github_login" || "$github_login" == "null" ||
      -z "$github_id" || "$github_id" == "null" ]]; then
  echo "Could not retrieve GitHub username and ID." >&2
  exit 1
fi

# Configure global Git identity with the ID-based GitHub noreply address.
git config --global user.name "$github_login"
git config --global user.email "${github_id}+${github_login}@users.noreply.github.com"

echo "Git configured for GitHub user: $github_login"
echo "Default initial branch: $(git config --global init.defaultBranch)"
echo "Commit email: $(git config --global user.email)"

