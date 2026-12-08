#!/bin/bash
# ==============================================================================
#  工具選單.command —— 一個入口，揀住跑其他 .command
#  搜尋次序：本檔所在資料夾 → ~/Desktop/Backup command → ~/Desktop
#
#  點解係「轉派」而唔係「複製內容」：
#    錄影.command / 壓縮.command 會不時改版。如果合併成一份副本，之後改原本
#    嗰個，副本就唔會跟到（兩份走樣）。所以呢個檔只做「選單 + 轉派」，永遠
#    用到最新版本，原本嘅檔一個字都唔會改。
#
#  用法：
#    雙擊執行                            出選單，打編號就得
#    ~/Desktop/工具選單.command -l        只列出有咩工具
#    ~/Desktop/工具選單.command 錄影 -y -m 30   指定工具（名字或編號）+ 原本嘅參數
#    ~/Desktop/工具選單.command 2 -q 28 a.mp4   用編號都得
#    ~/Desktop/工具選單.command 3               定時關機
#    ~/Desktop/工具選單.command OpenCode        啟動 OpenCode（內建選項）
#    ~/Desktop/工具選單.command zcode          啟動 zcode（內建選項）
#    ~/Desktop/工具選單.command 關閉AMD伺服器     遠端關 AMD server（SSH → ./shut.sh）
#    ~/Desktop/工具選單.command -h              呢段說明
#
#  額外：
#    拖一個影片檔上呢個檔 → 直接當「壓縮」用（可一次拖多個）
#    拖一個 .command 上呢個檔 → 直接跑嗰個
#    上面三個資料夾新增 .command → 下次出選單會自動出現
# ==============================================================================

BOLD=$'\033[1m'; DIM=$'\033[2m'; RED=$'\033[31m'; GRN=$'\033[32m'
YEL=$'\033[33m'; CYN=$'\033[36m'; RST=$'\033[0m'

say()  { printf '%s\n' "$*"; }
hdr()  { printf '\n%s%s%s\n' "${BOLD}${CYN}" "$*" "${RST}"; }
ok()   { printf '%s✓%s %s\n' "${GRN}" "${RST}" "$*"; }
warn() { printf '%s!%s %s\n' "${YEL}" "${RST}" "$*"; }
err()  { printf '%s✗%s %s\n' "${RED}" "${RST}" "$*" >&2; }

usage() {
  cat <<'EOF'

  工具選單.command —— 一個入口，揀住跑其他 .command

  搜尋次序：本檔所在資料夾 → ~/Desktop/Backup command → ~/Desktop

  用法：
    雙擊執行                            出選單，打編號就得
    工具選單.command -l                 只列出有咩工具
    工具選單.command 錄影 -y -m 30      指定工具（名字或編號）＋原本嘅參數
    工具選單.command 2 -q 28 a.mp4      同上，用編號
    工具選單.command OpenCode           啟動 OpenCode（內建選項，非 .command 檔）
    工具選單.command zcode              啟動 zcode（內建選項，非 .command 檔）
    工具選單.command -h                 呢段說明

  額外：
    拖一個影片檔上呢個檔 → 直接當「壓縮」用（可一次拖多個）
    拖一個 .command 上呢個檔 → 直接跑嗰個
    上述資料夾新增 .command → 下次出選單會自動出現
    原本嘅檔完全唔會被改動

EOF
  exit 0
}

# ---------- 定位自己 ----------------------------------------------------------
SELF_PATH="$0"
case "${SELF_PATH}" in
  */*) SELF_DIR="$(cd "$(dirname "${SELF_PATH}")" && pwd)" ;;
  *)   SELF_DIR="$(pwd)" ;;
esac
SELF_BASE="$(basename "${SELF_PATH}")"
SELF_NAME="${SELF_BASE%.command}"

# ---------- 工具清單（順序 = 選單順序）---------------------------------------
KNOWN_NAMES=("錄影" "壓縮" "定時關機" "電源睡眠" "載入Papertrade排程" "xbxdownloader" "關閉AMD伺服器" "语音转文字")
KNOWN_DESC=(
  "螢幕錄影（可揀視窗／全螢幕，錄完可自動壓縮）"
  "影片去重複幀壓縮（ffmpeg mpdecimate + x265）"
  "定時關機（30／60／120／180／240 分鐘、自訂、取消）"
  "睡眠時間調整（電池×5／永不睡／還原預設，需 sudo 密碼）"
  "載入 launchd 每日 04:50 papertrade 排程"
  "手動跑一次 quantclass 每日下載（課程影片＋coin 數據＋scp 去 bn-server）"
  "SSH 入 AMD server 跑 ./shut.sh 關機（有確認，-y 跳過）"
  "YouTube／本地音視頻轉文字（sensevoice-cli，輸出 TXT）"
)

NAMES=(); DESCS=(); PATHS=()

# ---------- 內建工具（唔係 .command 檔，直接喺呢個腳本入面跑）------------------
# 新增內建工具：BUILTIN_NAMES / BUILTIN_DESCS 各加一項，再寫個 builtin_<名字>() 函式
BUILTIN_NAMES=("OpenCode")
BUILTIN_DESCS=(
  "啟動 OpenCode AI 終端（喺 ~ 執行，退出後返嚟選單）"
)

builtin_OpenCode() {
  local bin=""
  if [ -x "${HOME}/.opencode/bin/opencode" ]; then
    bin="${HOME}/.opencode/bin/opencode"
  else
    bin="$(command -v opencode 2>/dev/null)"
  fi
  if [ -z "${bin}" ]; then
    err "搵唔到 opencode（試過 ~/.opencode/bin 同 PATH）"
    return 127
  fi
  ( cd "${HOME}" && exec "${bin}" "$@" )
}

# 搜尋路徑（順序 = 優先次序；前面搵到同名就唔會再用後面嗰個）
DIRS=("${SELF_DIR}")
for d in "${HOME}/Desktop/Backup command" "${HOME}/Desktop"; do
  dup=0
  for e in "${DIRS[@]}"; do [ "${e}" = "${d}" ] && dup=1; done
  [ "${dup}" = 1 ] && continue
  [ -d "${d}" ] && DIRS+=("${d}")
done

dir_label() {           # $1 = 目錄 → 短標籤
  case "$1" in
    "${SELF_DIR}")           printf '同層' ;;
    "${HOME}/Desktop/Backup command") printf 'Backup command' ;;
    "${HOME}/Desktop")       printf '桌面' ;;
    *)                       printf '%s' "$(basename "$1")" ;;
  esac
}

scan_tools() {          # 重新掃描所有搜尋路徑嘅 .command
  NAMES=(); DESCS=(); PATHS=()
  local i f b skip k d
  for d in "${DIRS[@]}"; do
    for i in "${!KNOWN_NAMES[@]}"; do
      f="${d}/${KNOWN_NAMES[$i]}.command"
      [ -f "${f}" ] || continue
      skip=0
      for k in "${NAMES[@]}"; do [ "${k}" = "${KNOWN_NAMES[$i]}" ] && skip=1; done
      [ "${skip}" = 1 ] && continue
      NAMES+=("${KNOWN_NAMES[$i]}"); DESCS+=("${KNOWN_DESC[$i]}"); PATHS+=("${f}")
    done
  done
  for d in "${DIRS[@]}"; do
    for f in "${d}"/*.command; do
      [ -f "${f}" ] || continue
      b="$(basename "${f}")"; b="${b%.command}"
      [ "${b}" = "${SELF_NAME}" ] && continue
      skip=0
      for k in "${NAMES[@]}"; do [ "${k}" = "${b}" ] && skip=1; done
      [ "${skip}" = 1 ] && continue
      NAMES+=("${b}"); DESCS+=("（$(dir_label "${d}") 內其他 .command）"); PATHS+=("${f}")
    done
  done
  for i in "${!BUILTIN_NAMES[@]}"; do
    NAMES+=("${BUILTIN_NAMES[$i]}")
    DESCS+=("${BUILTIN_DESCS[$i]}")
    PATHS+=("@builtin:${BUILTIN_NAMES[$i]}")
  done
}

show_menu() {
  hdr "工具選單"
  local i p
  for i in "${!DIRS[@]}"; do
    p="${DIRS[$i]}"; printf '  %s搜尋 %d：%s%s\n' "${DIM}" "$((i+1))" "${p}" "${RST}"
  done
  for i in "${!NAMES[@]}"; do
    printf '   %s%d)%s %s%s%s  %s%s%s\n' \
      "${BOLD}" "$((i+1))" "${RST}" \
      "${BOLD}" "${NAMES[$i]}" "${RST}" \
      "${DIM}" "${DESCS[$i]}" "${RST}"
  done
  printf '   %s%d)%s 退出\n' "${BOLD}" 0 "${RST}"
  printf '   %sr)%s 重新掃描（上面資料夾新增／刪除 .command 之後用）\n' "${BOLD}" "${RST}"
}

list_only() {
  scan_tools
  hdr ".command 清單（共 ${#NAMES[@]} 個）"
  local i p
  for i in "${!NAMES[@]}"; do
    case "${PATHS[$i]}" in
      @builtin:*) p="內建" ;;
      *)          p="${PATHS[$i]}" ;;
    esac
    printf '  %d) %s  %s(%s)%s\n' "$((i+1))" "${NAMES[$i]}" "${DIM}" "${p}" "${RST}"
  done
  say ""
}

index_of() {            # $1 = 編號或名字 → 輸出 1-based index；搵唔到 = 空
  local want="$1" i
  case "${want}" in
    ''|*[!0-9]*) ;;
    *) if [ "${want}" -ge 1 ] && [ "${want}" -le "${#NAMES[@]}" ]; then
         printf '%s' "${want}"; return 0
       fi ;;
  esac
  for i in "${!NAMES[@]}"; do
    if [ "${NAMES[$i]}" = "${want}" ]; then
      printf '%s' "$((i+1))"; return 0
    fi
  done
  printf ''
  return 1
}

run_tool() {            # $1 = 1-based index；其餘 = 直接傳畀該工具嘅參數
  local idx="$1"; shift
  local name="${NAMES[$((idx-1))]}" path="${PATHS[$((idx-1))]}"
  local rc=0 first
  case "${path}" in
    @builtin:*)
      local fn="builtin_${path#@builtin:}"
      printf '\n%s▶ 執行「%s」%s  %s(內建)%s\n\n' "${BOLD}${GRN}" "${name}" "${RST}" "${DIM}" "${RST}"
      trap ':' INT TERM
      if declare -F "${fn}" >/dev/null; then "${fn}" "$@"; rc=$?; else err "內建工具冇實作：${fn}"; rc=2; fi
      trap - INT TERM
      say ""
      if [ "${rc}" -eq 0 ]; then ok "「${name}」完成"; else warn "「${name}」結束（退出碼 ${rc}）"; fi
      return "${rc}"
      ;;
  esac
  if [ ! -f "${path}" ]; then err "搵唔到：${path}"; return 2; fi
  printf '\n%s▶ 執行「%s」%s  %s%s%s\n\n' "${BOLD}${GRN}" "${name}" "${RST}" "${DIM}" "${path}" "${RST}"
  trap ':' INT TERM     # 父層唔搶 Ctrl+C，交畀子程式自己處理
  if [ -x "${path}" ]; then
    "${path}" "$@"; rc=$?
  else
    first="$(head -n 1 "${path}" 2>/dev/null)"
    case "${first}" in
      *zsh*) zsh "${path}" "$@"; rc=$? ;;
      *)     bash "${path}" "$@"; rc=$? ;;
    esac
  fi
  trap - INT TERM
  say ""
  if [ "${rc}" -eq 0 ]; then
    ok "「${name}」完成"
  else
    warn "「${name}」結束（退出碼 ${rc}）"
  fi
  return "${rc}"
}

# ==============================================================================
scan_tools

# ---------- 命令行模式 --------------------------------------------------------
if [ "$#" -gt 0 ]; then
  case "$1" in
    -h|--help) usage ;;
    -l|--list) list_only; exit 0 ;;
  esac

  ARG1="$1"
  IDX=""
  if [ -f "${ARG1}" ]; then
    if [ -x "${ARG1}" ]; then
      # 拖一個 .command 上嚟 → 直接跑嗰個
      shift
      printf '\n%s▶ 直接執行 %s%s\n\n' "${BOLD}${GRN}" "${ARG1}" "${RST}"
      trap ':' INT TERM
      "${ARG1}" "$@"; rc=$?
      trap - INT TERM
      exit "${rc}"
    fi
    # 拖一個檔案（多數係影片）→ 當「壓縮」用
    IDX="$(index_of '壓縮')"
    [ -n "${IDX}" ] || { err "拖入檔案時需要「壓縮.command」喺同一個資料夾"; exit 2; }
  else
    IDX="$(index_of "${ARG1}")"
    [ -n "${IDX}" ] || { err "搵唔到工具：${ARG1}（用 -l 睇有咩）"; exit 2; }
    shift
  fi

  run_tool "${IDX}" "$@"
  exit $?
fi

# ---------- 選單模式 ----------------------------------------------------------
while :; do
  scan_tools
  show_menu
  printf '\n%s揀邊個？%s [1-%d，0=退出，r=重新掃描] : ' "${BOLD}" "${RST}" "${#NAMES[@]}"
  read -r ANS || break
  case "${ANS}" in
    ''|r|R) continue ;;
    0|q|Q|exit|quit) break ;;
  esac
  case "${ANS}" in
    *[!0-9]*) err "只可以打編號：${ANS}"; continue ;;
  esac
  if [ "${ANS}" -lt 1 ] || [ "${ANS}" -gt "${#NAMES[@]}" ]; then
    err "冇呢個編號：${ANS}"; continue
  fi
  run_tool "${ANS}"
done

say ""
say "  ${DIM}再見。${RST}"
exit 0
