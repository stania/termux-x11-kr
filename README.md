# termux-x11-kr

Android 폰·태블릿에서 Termux + X11로 쓰는 한국어 리눅스 데스크탑 환경 설정 모음입니다.
Samsung Galaxy Z Fold8을 기준으로 맞춰져 있고, GPU를 런타임에 감지해(`bin/gpu-detect.sh`)
Snapdragon(Adreno)과 그 외(Mali 등) 기기에서 같은 저장소를 씁니다.

![스크린샷](assets/screenshot.png)

## 테스트된 기기

| 기기 | SoC / GPU | 상태 |
|------|-----------|------|
| **Samsung Galaxy Z Fold8** | Snapdragon SM8850 / Adreno 840 | 현재 `master`의 기준 기기. X 서버에 `-disable-dri3` 필요 (`start-x11.sh`가 자동 적용) |
| Alldocube iPlay 70 mini Pro | MediaTek MT6877 / Mali | Fold8 수정 이전 버전으로 사용. 현재 `master`는 미확인 |
| Lenovo Legion Y700 (2023) | Snapdragon 8 Gen 1 / Adreno 730 | 최초 대상 기기. 당시 설정은 [`y700` 브랜치](../../tree/y700)에 보존. 현재 `master`는 미확인 |

> 화면 크기와 DPI가 기기마다 다르므로 [HiDPI 대응](#hidpi-대응)의 값은 기기별로 조정하세요.

## 구성 요소

| 역할 | 소프트웨어 |
|------|-----------|
| X11 서버 | Termux:X11 |
| 윈도우 매니저 | i3wm |
| 터미널 (기본) | xfce4-terminal (VTE/Cairo, GPU 비의존 — 어느 기기에서나 안전) |
| 터미널 (보조) | lxterminal, st / kitty, WezTerm (GPU 감지 자동 분기, 아래 참고) |
| 런처 | rofi (Arc-Dark 테마) / dmenu |
| 알림 | dunst |
| 한국어 입력 | fcitx5 |
| 파일 관리 | ranger |
| PDF 뷰어 | mupdf |
| 이미지 뷰어 | feh |
| Linux 환경 | proot-distro (Ubuntu) |

설치 방법 → [INSTALL.md](INSTALL.md) | 단축키 → [i3-keybindings.md](i3-keybindings.md)

## 팁

### GPU 하드웨어 가속 (Snapdragon/Adreno vs 그 외)

`bin/gpu-detect.sh`가 `/dev/kgsl-3d0`(Adreno 커널 드라이버 노드, root 없이 접근 가능) 존재 여부로
GPU를 판별해서 `DEVICE_GPU=adreno|other`를 내보냅니다. `wezterm-launch`/`kitty-launch`가
이 값을 보고 분기합니다:

- **Adreno (Snapdragon)**: Mesa turnip ICD로 Vulkan/WebGPU 하드웨어 가속 사용. 기존
  LLVMpipe(소프트웨어) 렌더러 사용 시 폰트 아틀라스 깨짐 현상이 있었으나 turnip 전환 후 해결됨.
- **그 외 (Mali 등 non-Snapdragon)**: `LIBGL_ALWAYS_SOFTWARE=1` 등으로 강제 소프트웨어 렌더링.
  일부 Mali GL 드라이버는 termux-x11 위에서 GPU 가속 시 크래시하므로, 기본 터미널을
  GPU를 아예 타지 않는 **xfce4-terminal(VTE/Cairo)** 로 두고, kitty/wezterm은
  보조 옵션으로만 제공.

### 터미널 입력 지연 (Z Fold8)

키 입력부터 화면이 바뀔 때까지 잰 값입니다. Fold8에서 WezTerm이 느린 원인은 아직 해결하지
못했고, GPU를 쓰지 않는 xfce4-terminal을 기본으로 두어 피하고 있습니다.

| 터미널 | 지연 |
|--------|------|
| st | 약 7ms |
| xfce4-terminal (기본) | 약 18ms |
| WezTerm (WebGPU/turnip) | 약 570ms |

### 프로세스가 갑자기 죽을 때

Android 12 이상은 앱의 하위 프로세스를 제한해 X11 세션이나 sshd가 강제 종료될 수 있습니다.
**개발자 옵션 → 하위 프로세스 제한 해제**(Disable child process restrictions)를 켜세요.
원인을 추적하려면 `~/.local/state/x11-heartbeat/heartbeat.log`를 확인합니다.

### xfce4-terminal이 안 뜰 때

`org.gnome.desktop.interface` GSettings 스키마가 없으면 xfce4-terminal이 창을 띄우기도
전에 `GLib-GIO-ERROR`로 즉시 죽습니다(키바인딩을 눌러도 아무 반응 없는 것처럼 보임).
`gsettings-desktop-schemas` 패키지(`termux-x11` repo에 있음, `install.sh`가 설치)가
원인이니, 수동 설치 시에는 이 패키지가 빠지지 않았는지 먼저 확인하세요.

### HiDPI 대응

X11은 프로토콜 수준의 스케일링이 없어 앱마다 개별 설정이 필요합니다.

- `~/.Xresources`: `Xft.dpi: 192` — xfce4-terminal의 글자와 메뉴 크기를 함께 결정
- xfce4-terminal: 우클릭 → Preferences → Appearance (설정 파일은 최초 1회만 복사되어 기기별로 유지)
- `xrandr --dpi 192` (start-x11.sh에서 적용)
- WezTerm: `~/.config/wezterm/local.lua`로 기기별 조정 (예: `return function(config) config.font_size = 13.0 end`)
- rofi: `font: "... 21"` (config.rasi)
- dmenu: `pixelsize=32` 플래그

### 한국어 폰트

WezTerm 폰트 폴백 체인:
1. PlemolKRConsole Nerd Font Mono (주 폰트, 반각 기준)
2. Noto Sans CJK KR (한글)
3. Noto Sans Symbols 2 (특수문자)
4. Noto Color Emoji (이모지)
5. Symbols Nerd Font Mono (Nerd Font 아이콘)

> ⚠️ Symbols Nerd Font Mono를 첫 번째에 두면 모든 문자가 전각으로 렌더링됩니다.

### Claude Code → Termux 제어

Claude Code는 proot Ubuntu 안에서만 실행됩니다. Termux 자체(`pkg`, `termux-api` 등)를 제어하려면 Termux 네이티브에 sshd를 띄우고 SSH로 우회 진입합니다.

```
[proot] Claude Code  ──ssh termux-native──▶  [Termux] pkg, termux-api, ...
```

설정 방법은 [INSTALL.md](INSTALL.md) 참고.

### Termux 앱 설정

설정 경로: 사이드 드로어 (좌측 스와이프) → **Settings** → **Keyboard**

| 설정 | 경로 | 값 | 이유 |
|------|------|----|------|
| 가상 키보드 추가 행 표시 | Show additional keyboard | ON | Ctrl·Alt·Colon 등 보조 키 표시 |
| 키 바 영역 확보 | Extra key bar preferences → Adjust display height for extra keys bar | ON | 키 바가 화면과 겹치지 않도록 디스플레이 높이 조정 |
| 특수 키 자동 해제 | Extra key bar preferences → Deactivate special keys on additional key bar after each keypress | ON | Ctrl·Alt·Shift 한 번 누른 뒤 자동 해제 (원샷 모드) |
| 키 배열 설정 | Extra key bar preferences → Extra keys config | `~/.termux/termux.properties` | `install.sh` 적용 시 자동 배포 |

### Termux:X11 앱 설정

설정 경로: 앱 실행 후 상단 우측 메뉴 → **Preferences**

| 설정 | 경로 | 값 | 이유 |
|------|------|----|------|
| 포인터 모드 | Pointer → Pointer mode | Simulated touchscreen | 두 손가락 스크롤 활성화 |
| 문자 기반 입력 | Enable char based input | ON | fcitx5 한국어 입력 정상 동작 |

### URL 클릭 → Android 브라우저

proot 안 WezTerm에서 URL을 Ctrl+Click 하면 `xdg-open`을 통해 Android 기본 브라우저가 열립니다.
(`install.sh` 적용 시 `~/.local/bin/xdg-open` 자동 설치)

### Shift+Enter (WezTerm)

Claude Code 등 일부 TUI 앱은 Enter와 Shift+Enter를 구분합니다(Shift+Enter = 줄바꿈, Enter = 전송).
WezTerm은 기본적으로 둘을 동일한 `\r`로 전송하므로, `wezterm-webgpu.lua`/`wezterm-software.lua`에서 kitty keyboard protocol 시퀀스를 명시적으로 매핑합니다.

```lua
config.keys = {
  {
    key = "Return",
    mods = "SHIFT",
    action = wezterm.action.SendString("\x1b[13;2u"),
  },
}
```

i3wm에서 `$mod+Shift+Return`은 별도 단축키로 쓰이지만, WezTerm에 포커스가 있을 때는 WezTerm이 키 이벤트를 먼저 처리하므로 i3로 전달되지 않습니다.

### aarch64 바이너리 주의

Termux 네이티브 linker는 non-PIE(EXEC) 바이너리를 거부합니다. oh-my-posh, fzf 등은 반드시 PIE(DYN) 빌드를 사용해야 합니다. `install.sh`가 Termux에서는 `pkg`로, proot에서는 aarch64 릴리스를 내려받아 자동으로 처리합니다.
