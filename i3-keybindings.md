# i3 단축키 목록

> `$mod` = **Alt (Mod1)**

## 앱 실행

| 단축키 | 동작 |
|--------|------|
| Alt+Ctrl+I | xfce4-terminal 새 창 (기본 터미널) |
| Alt+Ctrl+U | lxterminal 새 창 (가벼운 보조 터미널) |
| Alt+Ctrl+Y | st 새 창 (가장 가벼운 보조 터미널) |
| Alt+Ctrl+O | kitty 새 창 (GPU 감지: Adreno=가속, 그 외=소프트웨어) |
| Alt+Ctrl+W | wezterm 새 창 (GPU 감지: Adreno=WebGPU 가속, 그 외=소프트웨어) |
| Alt+Ctrl+D | dmenu 앱 런처 |
| Alt+Ctrl+R | rofi 앱 런처 (combi) |
| Alt+Ctrl+T | rofi SSH 호스트 선택 |
| Win+R | rofi 앱 런처 (drun) |

> 터미널이 여러 개인 이유: xfce4-terminal(GPU 비의존, 기본) / lxterminal·st(가벼움) /
> kitty·wezterm(GPU 가속, Adreno 계열에서 유리) — 기기의 GPU(Snapdragon Adreno vs
> 그 외 Mali 등)에 따라 `bin/gpu-detect.sh`가 자동으로 최적 렌더링 방식을 고른다.

## 창 관리

| 단축키 | 동작 |
|--------|------|
| Alt+Ctrl+Shift+Q | 현재 창 닫기 |
| Alt+Ctrl+F | 전체화면 토글 |
| Alt+Ctrl+S | 레이아웃: 스태킹 |
| _(자동)_ | 새 터미널 창은 타일 분할 대신 스택(겹쳐서, 탭으로 전환)으로 열림 |
| Alt+Ctrl+E | 레이아웃: 분할 토글 |

## 포커스 이동

| 단축키 | 동작 |
|--------|------|
| Alt+Ctrl+H | 왼쪽 창으로 |
| Alt+Ctrl+J | 아래 창으로 |
| Alt+Ctrl+K | 위 창으로 |
| Alt+Ctrl+L | 오른쪽 창으로 |

## 창 이동

| 단축키 | 동작 |
|--------|------|
| Alt+Ctrl+Shift+H | 창을 왼쪽으로 |
| Alt+Ctrl+Shift+J | 창을 아래로 |
| Alt+Ctrl+Shift+K | 창을 위로 |
| Alt+Ctrl+Shift+L | 창을 오른쪽으로 |

## 워크스페이스

| 단축키 | 동작 |
|--------|------|
| Alt+Ctrl+1 | 워크스페이스 1 이동 |
| Alt+Ctrl+2 | 워크스페이스 2 이동 |
| Alt+Ctrl+3 | 워크스페이스 3 이동 |
| Alt+Ctrl+Shift+1 | 현재 창 → 워크스페이스 1 |
| Alt+Ctrl+Shift+2 | 현재 창 → 워크스페이스 2 |
| Alt+Ctrl+Shift+3 | 현재 창 → 워크스페이스 3 |

## 시스템

| 단축키 | 동작 |
|--------|------|
| Alt+Ctrl+Shift+E | i3 종료 |
| Alt (드래그) | 플로팅 창 이동 |

## 자동 시작

- **CapsLock → Ctrl** 리매핑 (`setxkbmap ctrl:nocaps`)
- **fcitx5** 한국어 입력기
- **xfce4-terminal** → 워크스페이스 1 자동 배정 + 자동 실행
