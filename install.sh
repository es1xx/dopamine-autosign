#!/usr/bin/env bash
set -euo pipefail

# One-line installer for dopamine-autosign on CachyOS / Arch Linux:
#   curl -fsSL https://raw.githubusercontent.com/es1xx/dopamine-autosign/main/install.sh | bash

REPO_RAW="https://raw.githubusercontent.com/es1xx/dopamine-autosign/main"
BIN_DIR="${HOME}/.local/bin"
SYSTEMD_USER_DIR="${HOME}/.config/systemd/user"
SPLICE_REPO="franklintra/splice"

C_RESET='\033[0m'
C_BOLD='\033[1m'
C_GREEN='\033[0;32m'
C_YELLOW='\033[0;33m'
C_CYAN='\033[0;36m'
C_RED='\033[0;31m'

info() { printf "${C_CYAN}[i]${C_RESET} %s\n" "$*"; }
ok()   { printf "${C_GREEN}[✓]${C_RESET} %s\n" "$*"; }
warn() { printf "${C_YELLOW}[!]${C_RESET} %s\n" "$*"; }
err()  { printf "${C_RED}[✗]${C_RESET} %s\n" "$*" >&2; }

printf "\n${C_BOLD}=== Встановлення dopamine-autosign (CachyOS / Arch Linux) ===${C_RESET}\n\n"

# 1. Install system dependencies
if command -v pacman >/dev/null 2>&1; then
  info "Встановлюю системні залежності через pacman (usbmuxd, libimobiledevice, libplist, openssl, curl, jq, libnotify)..."
  sudo pacman -S --needed --noconfirm \
    usbmuxd libimobiledevice libplist openssl curl jq libnotify
  ok "Залежності встановлено."
else
  warn "pacman не знайдено (не Arch/CachyOS). Переконайся, що встановлені: usbmuxd, libimobiledevice, libplist, openssl, curl, jq."
fi

# 2. Ensure usbmuxd rules & service are ready
if command -v udevadm >/dev/null 2>&1; then
  sudo udevadm control --reload-rules 2>/dev/null || true
fi
if command -v systemctl >/dev/null 2>&1; then
  sudo systemctl start usbmuxd 2>/dev/null || true
fi

# 3. Prepare directories
mkdir -p "$BIN_DIR" "$SYSTEMD_USER_DIR"

# 4. Download latest Splice CLI binary
ARCH="$(uname -m)"
case "$ARCH" in
  x86_64|amd64) SPLICE_ASSET="splice-cli-x86_64-linux-gnu" ;;
  aarch64|arm64) SPLICE_ASSET="splice-cli-aarch64-linux-gnu" ;;
  *)
    err "Непідтримувана архітектура: ${ARCH}"
    exit 1
    ;;
esac

info "Завантажую рушій підпису Splice (${SPLICE_ASSET})..."
SPLICE_URL="https://github.com/${SPLICE_REPO}/releases/latest/download/${SPLICE_ASSET}"
curl -fL --progress-bar -o "${BIN_DIR}/splice.tmp" "$SPLICE_URL"
chmod +x "${BIN_DIR}/splice.tmp"
mv "${BIN_DIR}/splice.tmp" "${BIN_DIR}/splice"
ok "Splice встановлено у ${BIN_DIR}/splice"

# 5. Install dopamine-autosign CLI (prefer local checkout if running ./install.sh)
SCRIPT_DIR=""
if [[ -n "${BASH_SOURCE[0]:-}" && -f "${BASH_SOURCE[0]}" ]]; then
  SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
fi

if [[ -n "$SCRIPT_DIR" && -f "${SCRIPT_DIR}/bin/dopamine-autosign" ]]; then
  info "Копіюю dopamine-autosign з локального репозиторію..."
  install -m 755 "${SCRIPT_DIR}/bin/dopamine-autosign" "${BIN_DIR}/dopamine-autosign"
else
  info "Завантажую dopamine-autosign з GitHub..."
  curl -fsSL -o "${BIN_DIR}/dopamine-autosign.tmp" "${REPO_RAW}/bin/dopamine-autosign"
  chmod +x "${BIN_DIR}/dopamine-autosign.tmp"
  mv "${BIN_DIR}/dopamine-autosign.tmp" "${BIN_DIR}/dopamine-autosign"
fi
ok "Скрипт встановлено у ${BIN_DIR}/dopamine-autosign"

# 6. Install systemd user service + timer
info "Створюю systemd user-сервіс та таймер автоперепідпису..."

cat > "${SYSTEMD_USER_DIR}/dopamine-autosign.service" <<EOF
[Unit]
Description=Auto-refresh sideloaded Dopamine 3.x IPA on iPhone
After=network-online.target
Wants=network-online.target

[Service]
Type=oneshot
ExecStart=%h/.local/bin/dopamine-autosign daemon-run
Environment=PATH=%h/.local/bin:/usr/local/bin:/usr/bin:/bin
EOF

cat > "${SYSTEMD_USER_DIR}/dopamine-autosign.timer" <<EOF
[Unit]
Description=Periodic auto-refresh for Dopamine 3.x IPA (every 4 hours)

[Timer]
OnBootSec=3min
OnUnitActiveSec=4h
RandomizedDelaySec=5min
Persistent=true

[Install]
WantedBy=timers.target
EOF

if command -v systemctl >/dev/null 2>&1; then
  systemctl --user daemon-reload || true
fi
ok "systemd юніти створено у ${SYSTEMD_USER_DIR}"

# 7. Ensure ~/.local/bin is in PATH (fish / zsh / bash — CachyOS defaults to fish)
ensure_path() {
  case ":$PATH:" in
    *":${BIN_DIR}:"*) return 0 ;;
  esac

  if command -v fish >/dev/null 2>&1; then
    fish -c 'fish_add_path -U ~/.local/bin' 2>/dev/null || true
    ok "Додано ~/.local/bin до fish PATH."
  fi

  for rc in "$HOME/.zshrc" "$HOME/.bashrc"; do
    if [[ -f "$rc" ]] && ! grep -q '\.local/bin' "$rc"; then
      printf '\nexport PATH="$HOME/.local/bin:$PATH"\n' >> "$rc"
      ok "Додано ~/.local/bin до ${rc}."
    fi
  done
}
ensure_path

printf "\n${C_GREEN}${C_BOLD}=== Встановлення завершено! ===${C_RESET}\n\n"
printf "Тепер підключи iPhone 8 кабелем USB, розблокуй його і запусти перше налаштування:\n\n"
printf "  ${C_CYAN}${C_BOLD}%s/dopamine-autosign setup${C_RESET}\n\n" "${BIN_DIR}"
printf "(У новому вікні термінала можна писати просто: ${C_CYAN}dopamine-autosign setup${C_RESET})\n\n"
