# claude-voice-hotkey

ホットキー1つで Claude に音声入力して送信するための設定とスクリプト集です。

| 環境 | 操作 | 動作 |
|---|---|---|
| macOS | **Space を押しっぱなし** | 押している間だけ録音 → 離すと文字起こしして送信 |
| Windows | **F10 を押しっぱなし** | 押している間だけ録音 → 離すと文字起こしして送信 |
| Windows | **F10 を短く1回押す** | 録音を開始 → **Enter**（または F10）で停止して送信 |
| 共通 | **Esc** | 録音を取り消す |

| 環境 | 送り先 | 使うもの |
|---|---|---|
| macOS | Claude Code（ターミナル）の音声入力 | Claude Code の設定だけ（追加アプリなし） |
| Windows | Claude デスクトップアプリの音声入力 | [AutoHotkey v2](https://www.autohotkey.com/) |

どちらも文字起こしは Claude 自体の音声入力を使います。音声は Anthropic のサーバーに送られて文字になります。

---

## macOS（Claude Code）

Claude Code に内蔵されている音声入力を「押しっぱなしで話して、離すと送信」の形で使うための設定です。追加のアプリは不要で、Claude Code を開いたターミナルの中で使います。

### 必要なもの
- Claude Code
- Claude.ai アカウントでのログイン（API キーやほかの提供元経由のログインでは音声入力を使えません）

### セットアップ
1. **設定を追記する**
   `~/.claude/settings.json` に [`mac/claude-settings.example.json`](mac/claude-settings.example.json) の内容を追記します（すでにある設定と合わせて1つの JSON にしてください）。
   - `"mode": "hold"`：押している間だけ録音する
   - `"autoSubmit": true`：キーを離したら自動で送信する
   - `"language": "japanese"`：日本語で聞き取る（未設定だと英語になります）
2. **Claude Code を起動して試す**
   初回は macOS のマイク許可の確認が出るので、ターミナルに許可してください。

### 使い方
入力欄が空の状態で **Space を押しっぱなし** にして話し、離すと文字起こしされて送信されます。Esc で録音を取り消せます。

### キーを変える（任意）
Space は押してから録音が始まるまでに少し待ち時間があります（キーリピートで「押しっぱなし」を判定するため）。修飾キー付きの組み合わせにすると、押した瞬間から録音が始まります。
[`mac/keybindings.example.json`](mac/keybindings.example.json) を `~/.claude/keybindings.json` として置くと、`Option+K` で録音できます。
- macOS のターミナルで `meta`（Option）を使うには、ターミナルの設定で「Option キーをメタキーとして使用」をオンにしてください（iTerm2 では Profiles → Keys で Option を「Esc+」に設定）。

### 注意
- 入力欄に文字があると、Space は普通のスペースとして入力されます。入力欄を空にしてから使ってください。
- 文字起こしが3語未満のときは自動では送信されず、入力欄に入るだけです（日本語は単語ごとに数えます）。
- OS の設定でキーリピートをオフにしていると、Space の押しっぱなしを判定できません。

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
