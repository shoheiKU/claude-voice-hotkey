# claude-voice-hotkey

ホットキー1つで Claude に音声入力して送信するための小さなスクリプト集です。

| 操作 | 動作 |
|---|---|
| **F10 を押しっぱなし** | 押している間だけ録音 → 離すと文字起こしして送信 |
| **F10 を短く1回押す** | 録音を開始 → **Enter**（または F10）で停止して送信 |
| **Esc** | 録音を取り消す |

| 環境 | 送り先 | 使うもの |
|---|---|---|
| macOS | Claude Code（ターミナル）の音声入力 | [Hammerspoon](https://www.hammerspoon.org/) |
| Windows | Claude デスクトップアプリの音声入力 | [AutoHotkey v2](https://www.autohotkey.com/) |

どちらも文字起こしは Claude 自体の音声入力を使います。音声は Anthropic のサーバーに送られて文字になります。

---

## macOS（Claude Code）

Claude Code に内蔵されている音声入力（`/voice`）を、どのアプリからでも F10 で呼び出せるようにします。

### 必要なもの
- Claude Code（tap モードを使うため v2.1.116 以降）
- Claude.ai アカウントでのログイン（API キーやほかの提供元経由のログインでは音声入力を使えません）
- Hammerspoon

### セットアップ
1. **リポジトリをクローンする**
   ```sh
   git clone https://github.com/shoheiKU/claude-voice-hotkey.git ~/claude-voice-hotkey
   ```
2. **Claude Code の音声入力を tap モードで有効にする**
   `~/.claude/settings.json` に [`mac/claude-settings.example.json`](mac/claude-settings.example.json) の内容を追記します。Claude Code の中で `/voice tap` を実行し、`/config` で言語を日本語にしても同じです。
   初回は macOS のマイク許可の確認が出るので、ターミナルに許可してください。
3. **Hammerspoon を入れて設定を読み込む**
   ```sh
   brew install --cask hammerspoon
   ```
   `~/.hammerspoon/init.lua` に [`mac/init.lua.example`](mac/init.lua.example) の内容を追記し、Hammerspoon のメニューから「Reload Config」を選びます。
   初回は「システム設定 → プライバシーとセキュリティ → アクセシビリティ」で Hammerspoon を許可する必要があります。
4. **F10 をファンクションキーとして使えるようにする**
   Mac の F10 は、初期設定では音量のミュートキーです。次のどちらかにしてください。
   - 「システム設定 → キーボード → キーボードショートカット → ファンクションキー」で「F1、F2 などのキーを標準のファンクションキーとして使用」をオンにする
   - `init.lua` で別のキーに変える（例: `{ mods = {"ctrl", "alt"}, key = "space" }`）

### 使い方
Claude Code を起動したターミナルを開いておき、入力欄が空の状態で F10 を使います。ほかのアプリを使っていても、F10 を押せばターミナルが前面に出ます。

### 仕組み
F10 が押されると、Hammerspoon がターミナルを前面に出して Claude Code の音声入力キー（初期設定は Space）を1回押し、録音を始めます。もう一度音声入力キーを押すと、Claude Code が録音を止めて文字起こしし、そのまま送信します。押しっぱなしかどうかは、F10 を押していた時間（初期設定は0.4秒）で判断しています。

### 設定項目（`claude-voice.lua` の `M.config`）
| 項目 | 初期値 | 内容 |
|---|---|---|
| `hotkey` | `f10` | 呼び出しキー |
| `terminalApp` | `Terminal` | Claude Code を動かしているターミナル（`iTerm2`、`Ghostty` など） |
| `voiceKey` | `space` | Claude Code の `voice:pushToTalk` に割り当てたキー |
| `holdSeconds` | `0.4` | これ以上押していたら「押しっぱなし」とみなす秒数 |

### 注意
- 送り先は、指定したターミナルの前面のウィンドウ（タブ）です。Claude Code を開いたタブを前に出しておいてください。
- Claude Code では、入力欄に文字があると Space は普通のスペースとして入力されます。入力欄を空にしてから使ってください。
- 文字起こしが日本語で3語未満のときは、自動では送信されません（誤操作で送らないための Claude Code の仕様です）。

---

## Windows（Claude デスクトップアプリ）

Claude デスクトップアプリの入力欄にある「音声入力」ボタンを、Windows の UI Automation 経由で押します。

### 必要なもの
- Claude デスクトップアプリ（表示言語が日本語。ボタン名「音声入力」で探すため）
- AutoHotkey v2

### セットアップ
1. リポジトリをクローンするか ZIP でダウンロードします。
2. `windows/claude-voice.ahk` をダブルクリックすると、タスクトレイに常駐します。
3. パソコン起動時に自動で立ち上げたい場合は、`windows/register-startup.ahk` を一度ダブルクリックします。

### 仕組み
- F10 を押すと「音声入力」ボタンを押して録音を始めます。
- 録音を止めるときは Enter を送ります。Claude は Enter で録音を止め、文字起こしを始めます。
- 文字起こしが終わったかどうかは、ボタンの名前が「音声入力」に戻ったかで判断し、戻ったらもう一度 Enter を送って送信します。
- ボタンの探索は、送信後と Claude のウィンドウが前面に来たときにあらかじめ済ませておくので、F10 を押してから録音開始までの遅れが小さくなります。

### 注意
- Claude アプリの表示言語が日本語以外の場合は、`BUTTON_NAME` をそのボタンの名前に変えてください。
- Claude アプリの更新でボタンの名前や動きが変わると、調整が必要になることがあります。
- 動作の記録は `windows/claude-voice.log` に残ります。

---

## ライセンス
MIT License。`windows/lib/UIA.ahk` は [UIA-v2](https://github.com/Descolada/UIA-v2)（Descolada、MIT License）をそのまま同梱しています。
