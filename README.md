# 工具選單 (ToolMenu)

一個 macOS 終端機選單，集中啟動散落喺 Desktop 嘅各種 `.command` 小工具。

- 單一 Bash 檔，零依賴（只用 macOS 內建 bash / printf / SSH）
- 只做「選單 + 轉派」，唔會複製或改動原本嘅 `.command`
- 新增 `.command` 落搜尋資料夾 → 下次出選單自動出現

## 安裝

```bash
curl -fsSL https://raw.githubusercontent.com/lsisan1212/ToolMenu/main/工具選單.command \
  -o ~/Desktop/工具選單.command
chmod +x ~/Desktop/工具選單.command
```

之後雙擊 `工具選單.command` 即可。

## 用法

| 指令 | 作用 |
|---|---|
| `工具選單.command` | 開互動選單，打編號 |
| `工具選單.command -l` | 只列出偵測到嘅工具 |
| `工具選單.command -h` | 說明 |
| `工具選單.command 錄影 -y -m 30` | 指定工具（名或編號）＋原本參數 |
| `工具選單.command 2 -q 28 a.mp4` | 用編號指定 |

拖放：

- 拖影片檔上腳本 → 當「壓縮」用（可多個）
- 拖 `.command` 上腳本 → 直接執行該檔

選單快捷鍵：`0` 退出、`r` 重新掃描（刻意用字母，避免工具數量增加時撞編號）。

## 搜尋次序

1. 腳本所在資料夾（同層）
2. `~/Desktop/Backup command`
3. `~/Desktop`

前面搵到同名 `.command` 就唔會再用後面嗰個。

## 內建工具

唔需要對應 `.command` 檔，直接喺腳本內 `builtin_<名字>()` 執行：

| 名稱 | 說明 |
|---|---|
| `OpenCode` | 喺 `~` 啟動 OpenCode AI 終端，退出後返選單 |

內建工具會喺 `-l` 清單標示為「內建」。

## 新增自訂工具

`KNOWN_NAMES` / `KNOWN_DESC` 各加一項即可固定名稱與描述（順序 = 選單順序）：

```bash
KNOWN_NAMES=("錄影" "壓縮" "定時關機" "電源睡眠" "載入Papertrade排程" "xbxdownloader" "關閉AMD伺服器" "语音转文字")
```

未列入 `KNOWN_NAMES` 但放在搜尋資料夾嘅 `.command` 會自動以檔名出現，描述標為「（xx 內其他 .command）」。

## 注意

- 用絕對路徑呼叫，`~` 保持原樣（腳本唔會 source `.zshrc`，所以 PATH 可能唔完整）
- 「電源睡眠」等需要 sudo 嘅項目會自己問密碼，唔關腳本事
- 改版建議保留備份：`工具選單.command.bak-YYYYmmdd-HHMMSS`

## 檔案

```
工具選單.command   # 主程式（Bash，298 行）
```
