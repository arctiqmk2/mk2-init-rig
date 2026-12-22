#!/usr/bin/env bash
set -euo pipefail

CURRENT_USER="$(id -un)"
CURRENT_HOME="${HOME:?HOME is not set}"
THEMES_DIR="${CURRENT_HOME}/.cache/oh-my-posh/themes"
THEME="${THEME:-grandpa-style}"
MARKER="# >>> oh-my-posh setup >>>"
END_MARKER="# <<< oh-my-posh setup <<<"

if [[ "$CURRENT_USER" == "root" ]]; then
  echo "Run this script as the user who should get the Oh My Posh setup, not as root." >&2
  exit 1
fi

if [[ ! -d "$CURRENT_HOME" ]]; then
  echo "Home directory not found: $CURRENT_HOME" >&2
  exit 1
fi

# Detect the current account's configured login shell.
LOGIN_SHELL="$(getent passwd "$CURRENT_USER" | cut -d: -f7)"
case "$(basename "$LOGIN_SHELL")" in
  bash)
    INIT_SHELL="bash"
    RC_FILE="${CURRENT_HOME}/.bashrc"
    ;;
  zsh)
    INIT_SHELL="zsh"
    RC_FILE="${CURRENT_HOME}/.zshrc"
    ;;
  *)
    echo "Unsupported login shell: $LOGIN_SHELL (supported: bash, zsh)." >&2
    exit 1
    ;;
esac

sudo apt-get update
sudo apt-get install -y curl unzip

# Install Oh My Posh for the current user.
curl -fsSL https://ohmyposh.dev/install.sh | bash -s

# Download and extract the official theme collection.
mkdir -p "$THEMES_DIR"
tmpdir="$(mktemp -d)"
trap 'rm -rf "$tmpdir"' EXIT

curl -fsSL \
  https://github.com/JanDeDobbeleer/oh-my-posh/releases/latest/download/themes.zip \
  -o "$tmpdir/themes.zip"
unzip -oq "$tmpdir/themes.zip" -d "$THEMES_DIR"

THEME_FILE="${THEMES_DIR}/${THEME}.omp.json"
if [[ ! -f "$THEME_FILE" ]]; then
  echo "Theme file not found: $THEME_FILE" >&2
  echo "Check the theme name in: $THEMES_DIR" >&2
  exit 1
fi

touch "$RC_FILE"
cp -n "$RC_FILE" "${RC_FILE}.bak"

# Remove a previous block created by this script, so reruns don't add duplicates.
tmp_rc="$(mktemp)"
awk -v start="$MARKER" -v end="$END_MARKER" '
  $0 == start { in_block=1; next }
  $0 == end   { in_block=0; next }
  !in_block   { print }
' "$RC_FILE" > "$tmp_rc"
cat "$tmp_rc" > "$RC_FILE"
rm -f "$tmp_rc"

cat >> "$RC_FILE" <<EOF

${MARKER}
export PATH="\$PATH:${CURRENT_HOME}/.local/bin"
eval "\$(oh-my-posh init ${INIT_SHELL} --config ${THEME_FILE})"
${END_MARKER}
EOF

echo "Oh My Posh is installed and configured for ${CURRENT_USER} (${INIT_SHELL})."
echo "Updated: $RC_FILE"
echo "Theme: $THEME"
echo "Open a new ${INIT_SHELL} session to load it."

