#!/data/data/com.termux/files/usr/bin/bash

# --- 항상 X 세션을 새로 시작 ---
# 이미 떠 있는 termux-x11/i3/fcitx5 등을 먼저 정리한다. (i3 만 죽고 X 서버가 남은 상태,
# 서버/i3 가 반쯤 죽은 상태, 고아 폴링 루프 등을 모두 깨끗이 정리하기 위함)
# 기존 세션을 그대로 쓰고 싶으면: START_X11_NO_RESTART=1 ~/start-x11.sh
#
# 주의: termux-x11 의 comm 은 "main" 이라 pgrep -x termux-x11 은 매치되지 않는다.
#       cmdline 기준(-f ^termux-x11)으로 찾는다.
if [ -z "${START_X11_NO_RESTART:-}" ]; then
  KILL_PATTERNS=(
    '^termux-x11'          # X 서버
    '^i3( |$)'             # 윈도우 매니저 (i3bar 등 자식 포함해 아래에서 정리)
    '^i3bar'
    'i3/status.sh'         # 상태바 루프
    'i3/xclip-sync.sh'     # 클립보드 동기화 루프 (고아로 누적되기 쉬움)
    '^fcitx5'
    '(^|/)xfconfd'
    '(^|/)dbus-daemon .*--session'   # 이전 세션의 dbus (dbus-launch 가 매번 새로 띄움)
  )
  for pat in "${KILL_PATTERNS[@]}"; do pkill -f "$pat" 2>/dev/null; done

  # 종료 대기 (최대 ~5초) 후에도 남은 건 SIGKILL
  for _ in $(seq 1 25); do
    pgrep -f '^termux-x11|^i3( |$)' >/dev/null 2>&1 || break
    sleep 0.2
  done
  for pat in "${KILL_PATTERNS[@]}"; do pkill -9 -f "$pat" 2>/dev/null; done
  rm -f "$TMPDIR/.X11-unix/X0" "$TMPDIR/.X0-lock" 2>/dev/null   # stale 소켓/락 정리
fi

# 기동 과정 추적 로그 (첫 실행에 X11 화면이 검게 뜨는 문제 조사용)
SLOG="$HOME/.local/state/x11-heartbeat/start.log"
mkdir -p "$(dirname "$SLOG")"
slog() { printf '%s %s\n' "$(date '+%F %T')" "$*" | tee -a "$SLOG"; }
T0=$(date +%s)

# i3가 wezterm-launch 등을 찾을 수 있도록 (.zshrc를 거치지 않는 bash 실행 대비)
export PATH="$HOME/.local/bin:$PATH"

# 기기별 X 서버 옵션
# -noreset: 마지막 클라이언트가 끊길 때 서버가 초기화되면 xrdb로 넣은 Xft.dpi가 사라진다
X11_ARGS=(-noreset)
case "$(getprop ro.soc.model 2>/dev/null)" in
  # Galaxy Z Fold8 (Adreno 840): DRI3가 켜져 있으면 WezTerm(WebGpu/turnip)이
  # 창을 만드는 순간 X 서버가 네이티브 크래시로 죽는다.
  SM8850) X11_ARGS+=(-disable-dri3) ;;
esac

# X 서버가 실제로 떠 있는지는 프로세스로 판단한다.
# (소켓 파일 $TMPDIR/.X11-unix/X0 은 서버가 죽어도 남는 stale 가능성이 있어
#  소켓 존재만으로 판단하면 X 서버 없이 i3를 띄워 부팅이 실패한다.)
if ! pgrep -f '^termux-x11' >/dev/null 2>&1; then
  rm -f "$TMPDIR/.X11-unix/X0" 2>/dev/null   # 죽은 서버가 남긴 stale 소켓 정리
  slog "termux-x11 :0 ${X11_ARGS[*]} 시작"
  termux-x11 :0 "${X11_ARGS[@]}" &
  # 소켓이 준비될 때까지 대기 (최대 ~10초)
  for _ in $(seq 1 50); do
    [ -S "$TMPDIR/.X11-unix/X0" ] && break
    sleep 0.2
  done
fi

# Termux:X11 앱 포그라운드로 (원래 동작 유지: 소켓이 생기면 바로 한 번 띄운다)
export DISPLAY=:0
slog "am start Termux:X11 (1차)"
am start -n com.termux.x11/.MainActivity >/dev/null 2>&1

# 소켓이 생겼다고 서버가 화면 연결을 받을 준비가 된 건 아니다.
# 실제로 X 요청에 응답할 때까지 기다린다 (최대 ~15초).
X_READY=0
for _ in $(seq 1 75); do
  if xrandr >/dev/null 2>&1; then X_READY=1; break; fi
  sleep 0.2
done
slog "X 응답 대기 결과: ready=$X_READY ($(( $(date +%s) - T0 ))초 경과)"
[ "$X_READY" -eq 1 ] || slog "경고: X 서버가 응답하지 않음 — 화면이 검게 보일 수 있음"

# 서버가 준비된 "뒤에" 한 번 더 띄운다: 앱이 먼저 떠서 서버에 못 붙었거나,
# 이전 서버에 붙어 있던 액티비티가 남아 있던 경우(검은 화면)의 재연결 보강.
sleep 1
slog "am start Termux:X11 (2차, 재연결 보강)"
am start -n com.termux.x11/.MainActivity >/dev/null 2>&1
sleep 1

xrandr --dpi 192 2>/dev/null
setxkbmap -option ctrl:nocaps 2>/dev/null

# D-Bus 시작
eval $(dbus-launch --sh-syntax) 2>/dev/null
export DBUS_SESSION_BUS_ADDRESS

# fcitx5 한국어 입력기
export GTK_IM_MODULE=fcitx
export QT_IM_MODULE=fcitx
export XMODIFIERS=@im=fcitx
fcitx5 -d 2>/dev/null
sleep 1

# fcitx5가 접속을 유지하는 상태에서 적용한다 (서버 리셋으로 지워지는 것 방지)
xrdb -merge ~/.Xresources || slog "경고: xrdb 실패 — 글자가 작게 보일 수 있음"

# 크래시 조사용 하트비트: i3 로 exec 해도 PID($$)가 유지되므로 이 PID 를 감시한다.
# 로그: ~/.local/state/x11-heartbeat/heartbeat.log, 이 Termux 화면에도 "[hb] ..." 로 출력
# (출력을 끄려면 HB_QUIET=1 start-x11.sh). nohup 은 stdout 을 nohup.out 으로 돌려버려서 쓰지 않는다.
HB="$(dirname "$(readlink -f "$0")")/bin/x11-heartbeat"
[ -x "$HB" ] && "$HB" $$ 10 </dev/null &

exec i3
