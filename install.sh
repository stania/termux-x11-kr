#!/bin/sh
# install.sh — termux-x11-kr dotfiles 배포 (멱등: 여러 번 실행해도 동일한 결과)
# 대상: Termux 네이티브(aarch64 bionic) / proot Ubuntu(aarch64 glibc)
#
# 최소 부트스트랩:
#   pkg install git && git clone https://github.com/stania/termux-x11-kr ~/termux-x11-kr
#   ~/termux-x11-kr/install.sh   ← 필요한 모든 것을 설치 후 ~/start-x11.sh 실행
set -eu

REPO_DIR="$(cd "$(dirname "$0")" && pwd)"

log()  { printf '\033[1;32m==>\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m[!]\033[0m %s\n' "$*" >&2; }

# --- 환경 감지 ---
if [ -n "${TERMUX_VERSION:-}" ] || [ -d /data/data/com.termux ]; then
  IS_TERMUX=1
else
  IS_TERMUX=0
fi

# --- dotfile symlink (기존 실제 파일은 백업 후 교체, 우리 symlink는 갱신) ---
link() {
  src="$1"; dst="$2"
  if [ -L "$dst" ]; then
    ln -sf "$src" "$dst"
  elif [ -e "$dst" ]; then
    backup="$dst.bak.$(date +%Y%m%d%H%M%S)"
    warn "기존 $dst → $backup 로 백업"
    mv "$dst" "$backup"
    ln -s "$src" "$dst"
  else
    ln -s "$src" "$dst"
  fi
}

# =============================================================================
# Termux 네이티브
# =============================================================================
if [ "$IS_TERMUX" -eq 1 ]; then
  log "pkg upgrade"
  pkg upgrade -y

  log "Termux 패키지 설치 (이미 설치된 항목은 건너뜀)"
  pkg install -y x11-repo
  pkg update   # x11-repo 추가 후 패키지 목록 갱신
  # make: xdg-utils(wezterm 의존성)의 postinst가 cpan으로 Perl 모듈을 빌드할 때 필요
  pkg install -y make
  pkg install -y \
    termux-x11-nightly \
    i3 \
    wezterm \
    xfce4-terminal \
    lxterminal \
    kitty \
    st \
    gsettings-desktop-schemas \
    rofi dunst \
    ranger feh mupdf-tools \
    fcitx5 fcitx5-hangul fcitx5-gtk3 \
    mesa mesa-vulkan-icd-freedreno \
    fontconfig fontconfig-utils unzip \
    xclip \
    dmenu \
    openssh \
    jq \
    termux-api \
    termux-services \
    zsh \
    oh-my-posh \
    fzf \
    fd \
    vulkan-tools
  # gsettings-desktop-schemas 누락 시 xfce4-terminal이 org.gnome.desktop.interface
  # 스키마를 못 찾아 GLib-GIO-ERROR로 즉시 죽는다 (창이 아예 안 뜸). x11-repo에 있음.
  # xrdb / xrandr: x11-repo 패키지명이 기기마다 다를 수 있음
  pkg install -y xrdb xrandr 2>/dev/null || \
    pkg install -y xorg-xrdb xorg-xrandr 2>/dev/null || \
    warn "xrdb/xrandr 설치 실패 — DPI 설정이 적용되지 않을 수 있음"

  log "dotfile symlink (Termux)"
  link "$REPO_DIR/start-x11.sh"          "$HOME/start-x11.sh"
  link "$REPO_DIR/dotfiles/.Xresources"  "$HOME/.Xresources"

  mkdir -p "$HOME/.config/wezterm"
  link "$REPO_DIR/dotfiles/.config/wezterm/wezterm-webgpu.lua"   "$HOME/.config/wezterm/wezterm-webgpu.lua"
  link "$REPO_DIR/dotfiles/.config/wezterm/wezterm-software.lua" "$HOME/.config/wezterm/wezterm-software.lua"

  mkdir -p "$HOME/.config/xfce4/xfconf/xfce-perchannel-xml"
  # 글자 크기가 기기마다 다르고 xfconfd가 직접 고쳐 쓰는 파일이라, 처음 한 번만 복사한다
  XFT="$HOME/.config/xfce4/xfconf/xfce-perchannel-xml/xfce4-terminal.xml"
  [ -e "$XFT" ] || cp "$REPO_DIR/dotfiles/.config/xfce4/xfconf/xfce-perchannel-xml/xfce4-terminal.xml" "$XFT"

  mkdir -p "$HOME/.config/i3"
  link "$REPO_DIR/dotfiles/.config/i3/config"          "$HOME/.config/i3/config"
  link "$REPO_DIR/dotfiles/.config/i3/status.sh"       "$HOME/.config/i3/status.sh"
  link "$REPO_DIR/dotfiles/.config/i3/xclip-sync.sh"   "$HOME/.config/i3/xclip-sync.sh"

  mkdir -p "$HOME/.config/rofi"
  link "$REPO_DIR/dotfiles/.config/rofi/config.rasi"   "$HOME/.config/rofi/config.rasi"
  link "$REPO_DIR/dotfiles/.config/rofi/ssh-hosts.sh"  "$HOME/.config/rofi/ssh-hosts.sh"

  mkdir -p "$HOME/.config/fontconfig/conf.d"
  link "$REPO_DIR/dotfiles/.config/fontconfig/conf.d/60-fallback-symbols.conf" \
       "$HOME/.config/fontconfig/conf.d/60-fallback-symbols.conf"

  mkdir -p "$HOME/.config/fcitx5"
  link "$REPO_DIR/dotfiles/.config/fcitx5/profile" "$HOME/.config/fcitx5/profile"

  # --- 글꼴 설치 (fontconfig가 스캔하는 시스템 폰트 디렉터리) ---
  FONT_DIR="${PREFIX:-/data/data/com.termux/files/usr}/share/fonts/TTF"
  mkdir -p "$FONT_DIR"

  if fc-list 2>/dev/null | grep -q "PlemolKRConsole Nerd Font Mono"; then
    log "PlemolKRConsole Nerd Font Mono 이미 설치됨"
  else
    log "PlemolKRConsole Nerd Font Mono 설치 (한글 프로그래밍 폰트 + Nerd Font 아이콘)"
    PLEMOL_URL=$(curl -fsL https://api.github.com/repos/soomtong/PlemolKR/releases/latest \
      | grep -oE '"browser_download_url": *"[^"]*PlemolKRConsole\.zip"' \
      | head -1 | sed -E 's/.*"(https[^"]+)"/\1/')
    if [ -n "$PLEMOL_URL" ]; then
      TMPZIP="$(mktemp)"
      curl -fsL -o "$TMPZIP" "$PLEMOL_URL"
      unzip -o -j "$TMPZIP" \
        "PlemolKRConsole-Regular.ttf" "PlemolKRConsole-Bold.ttf" \
        "PlemolKRConsole-Italic.ttf" "PlemolKRConsole-BoldItalic.ttf" \
        -d "$FONT_DIR" >/dev/null
      rm -f "$TMPZIP"
    else
      warn "PlemolKRConsole 릴리스 URL을 찾지 못함 — 수동 설치 필요"
    fi
  fi

  # Termux에 noto-fonts-cjk 패키지가 없어 직접 받는다 (Android 시스템 폰트로 이미 잡히면 생략)
  if fc-list 2>/dev/null | grep -q "Noto Sans CJK KR"; then
    log "Noto Sans CJK KR 이미 있음"
  else
    log "Noto Sans CJK KR 설치"
    curl -fsL -o "$FONT_DIR/NotoSansCJKkr-Regular.otf" \
      "https://github.com/notofonts/noto-cjk/raw/main/Sans/OTF/Korean/NotoSansCJKkr-Regular.otf" \
      || warn "Noto Sans CJK KR 다운로드 실패 — 폰트를 수동으로 설치하세요"
  fi

  if fc-list 2>/dev/null | grep -q "Noto Sans Symbols 2"; then
    log "Noto Sans Symbols 2 이미 설치됨"
  else
    # PlemolKRConsole/일반 폰트에 없는 심볼(예: Claude Code의 ⏵⏵ U+23F5)을 위한 폴백.
    # Android 시스템의 Noto Sans Symbols는 축소판이라 이 글리프가 빠져 있어 별도 설치 필요.
    log "Noto Sans Symbols 2 설치 (누락된 심볼 글리프 폴백용)"
    curl -fsL -o "$FONT_DIR/NotoSansSymbols2-Regular.ttf" \
      "https://raw.githubusercontent.com/google/fonts/main/ofl/notosanssymbols2/NotoSansSymbols2-Regular.ttf" \
      || warn "Noto Sans Symbols 2 다운로드 실패 — 일부 심볼 글리프가 깨져 보일 수 있음"
  fi

  fc-cache -f >/dev/null 2>&1 || true

  mkdir -p "$HOME/.termux"
  link "$REPO_DIR/dotfiles/.config/termux/termux.properties" "$HOME/.termux/termux.properties"

  # sshd 서비스 활성화 (termux-services runit)
  # openssh 패키지가 var/service/sshd 를 직접 설치하며, down 파일이 있으면 자동 시작하지 않는다.
  # 이미 수동 sshd가 8022를 쓰고 있을 수 있어 여기서 바로 띄우지는 않는다 (Termux 재시작 시 기동).
  TPREFIX="${PREFIX:-/data/data/com.termux/files/usr}"
  if [ -d "$TPREFIX/var/service/sshd" ]; then
    log "sshd 서비스 활성화 (Termux 재시작 시 자동 시작)"
    rm -f "$TPREFIX/var/service/sshd/down"
  else
    warn "sshd 서비스 디렉터리 없음 — openssh 설치 확인 후 수동으로: sv-enable sshd"
  fi

  # sv / sv-enable 은 SVDIR 이 없으면 "unable to change to service directory" 로 실패한다
  if ! grep -qs SVDIR "$HOME/.zshenv"; then
    printf '%s\n' "export SVDIR=$TPREFIX/var/service" "export LOGDIR=$TPREFIX/var/log" >> "$HOME/.zshenv"
  fi

  # 재부팅 후 서비스 자동 시작 (Play 버전 Termux 내장, F-Droid 버전은 Termux:Boot 앱 필요)
  mkdir -p "$HOME/.termux/boot"
  if [ ! -e "$HOME/.termux/boot/start-services" ]; then
    printf '%s\n' "#!$TPREFIX/bin/sh" "export PREFIX=$TPREFIX" 'export PATH=$PREFIX/bin:$PATH' \
      '. $PREFIX/etc/profile.d/start-services.sh' > "$HOME/.termux/boot/start-services"
    chmod 700 "$HOME/.termux/boot/start-services"
  fi
fi

# =============================================================================
# 공통 dotfile symlink
# =============================================================================
log "dotfile symlink (공통)"
link "$REPO_DIR/dotfiles/.zshrc"     "$HOME/.zshrc"
link "$REPO_DIR/dotfiles/.tmux.conf" "$HOME/.tmux.conf"

mkdir -p "$HOME/.local/bin"
ln -sf "$REPO_DIR/bin/tmux-clipboard"  "$HOME/.local/bin/tmux-clipboard"
ln -sf "$REPO_DIR/bin/xdg-open"        "$HOME/.local/bin/xdg-open"
ln -sf "$REPO_DIR/bin/gpu-detect.sh"   "$HOME/.local/bin/gpu-detect.sh"
ln -sf "$REPO_DIR/bin/wezterm-launch"  "$HOME/.local/bin/wezterm-launch"
ln -sf "$REPO_DIR/bin/kitty-launch"    "$HOME/.local/bin/kitty-launch"
ln -sf "$REPO_DIR/bin/st-safe"         "$HOME/.local/bin/st-safe"
ln -sf "$REPO_DIR/bin/x11-heartbeat"   "$HOME/.local/bin/x11-heartbeat"

# =============================================================================
# proot / 그 외 환경 전용 도구
# =============================================================================
if [ "$IS_TERMUX" -eq 0 ]; then
  # oh-my-posh (PIE aarch64 바이너리)
  if command -v oh-my-posh >/dev/null 2>&1; then
    log "oh-my-posh 이미 설치됨"
  else
    log "oh-my-posh 설치 (aarch64 릴리스 → ~/.local/bin)"
    curl -fL -o "$HOME/.local/bin/oh-my-posh" \
      https://github.com/JanDeDobbeleer/oh-my-posh/releases/latest/download/posh-linux-arm64
    chmod +x "$HOME/.local/bin/oh-my-posh"
  fi

  # fzf
  if command -v fzf >/dev/null 2>&1; then
    log "fzf 이미 설치됨"
  else
    log "fzf 설치 (apt)"
    apt-get install -y fzf || warn "fzf를 수동으로 설치하세요"
  fi

  # fd
  if command -v fd >/dev/null 2>&1 || command -v fdfind >/dev/null 2>&1; then
    log "fd 이미 설치됨"
  else
    log "fd 설치 (apt)"
    apt-get install -y fd-find || warn "fd 설치 실패 — fzf는 find 폴백 사용"
  fi

  # zsh
  if command -v zsh >/dev/null 2>&1; then
    log "zsh 이미 설치됨"
  else
    log "zsh 설치 (apt)"
    apt-get install -y zsh
  fi
fi

# =============================================================================
# tpm (tmux plugin manager) — 공통
# =============================================================================
TPM_DIR="$HOME/.tmux/plugins/tpm"
if [ -d "$TPM_DIR/.git" ]; then
  log "tpm 이미 설치됨"
else
  log "tpm 설치"
  rm -rf "$TPM_DIR"
  git clone --depth 1 https://github.com/tmux-plugins/tpm "$TPM_DIR"
fi

# =============================================================================
# 기본 셸을 zsh 로 (멱등)
# =============================================================================
case "${SHELL:-}" in
  *zsh) log "기본 셸 이미 zsh" ;;
  *)
    ZSH_PATH="$(command -v zsh 2>/dev/null || true)"
    if [ -z "$ZSH_PATH" ]; then
      warn "zsh를 찾을 수 없음 — chsh 건너뜀"
    elif [ "$IS_TERMUX" -eq 1 ]; then
      log "기본 셸을 zsh 로 변경 (chsh)"
      chsh -s zsh || warn "chsh 실패 — 수동으로 'chsh -s zsh'"
    else
      log "기본 셸을 zsh 로 변경 (chsh)"
      chsh -s "$ZSH_PATH" || warn "chsh 실패 — 수동으로 'chsh -s $ZSH_PATH'"
    fi
    ;;
esac

log "완료. X11 시작: ~/start-x11.sh  |  셸 재시작: exec zsh"
