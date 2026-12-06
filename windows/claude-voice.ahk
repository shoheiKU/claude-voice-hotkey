#Requires AutoHotkey v2.0
#SingleInstance Force
#Include %A_ScriptDir%\lib\UIA.ahk

; ============================================================
;  Claude Voice（Claude 本体の音声入力を使う版）
;  F10 を押しっぱなし → 話す → 離すと Enter を送る（Claude が録音を止めて送信）
;  F10 を短く1回押す   → 録音が続く → 自分で Enter を押すと送信
;                        （録音中にもう一度 F10 を押しても送信）
; ============================================================

HOTKEY_KEY  := "F10"
HOLD_MS     := 400               ; これ以上押していたら「押しっぱなし」とみなす
BUTTON_NAME := "音声入力"         ; Claude の入力欄にある音声入力ボタンの名前
MIN_REC_MS  := 700               ; 録音開始から送信までの最低時間
TIMEOUT_MS  := 30000             ; 文字起こし完了を待つ上限
AFTER_DONE_MS := 300             ; 文字起こし完了から送信の Enter までの待ち
DEBUG_LOG   := A_ScriptDir "\claude-voice.log"

global state := "idle"           ; idle / recording / busy
global mode := ""                ; pending（押下中）/ hold / tap
global isDown := false, pressTick := 0, releaseTick := 0, startTick := 0, stopOnRelease := false
global btn := "", hwndClaude := 0

Hotkey HOTKEY_KEY, KeyDown
Hotkey HOTKEY_KEY " up", KeyUp

; Claude のウィンドウが前面に来たときにボタンを探しておく（定期的な処理はしない）
DllCall("RegisterShellHookWindow", "Ptr", A_ScriptHwnd)
OnMessage(DllCall("RegisterWindowMessage", "Str", "SHELLHOOK"), ShellMsg)
SetTimer Prefetch, -500          ; 起動直後にも一度探しておく

; 1回押しモード中に自分で Enter / Esc を押したら、状態だけ戻す（キーはそのまま Claude に届く）
#HotIf state = "recording"
~Enter:: (Finish("user Enter"), WaitAndSend())
~NumpadEnter:: (Finish("user Enter"), WaitAndSend())
~Esc:: Finish("user Esc")
#HotIf

KeyDown(*) {
    global isDown, pressTick, mode, stopOnRelease
    if isDown                    ; キーリピートは無視
        return
    isDown := true
    if state = "idle" {
        pressTick := A_TickCount
        mode := "pending"
        Start()
    } else if state = "recording" && mode = "tap" {
        stopOnRelease := true
    }
}

KeyUp(*) {
    global isDown, mode, stopOnRelease, releaseTick
    if isDown
        releaseTick := A_TickCount
    isDown := false
    if state != "recording"
        return
    if mode = "pending" {
        held := releaseTick - pressTick
        if held >= HOLD_MS {
            mode := "hold"
            SendNow("hold " held "ms")
        } else {
            mode := "tap"
            ToolTip "🎤 Claude 音声入力中…  Enter（または F10）で送信"
        }
    } else if stopOnRelease {
        SendNow("tap + F10")
    }
}

Log(msg) {
    try FileAppend FormatTime(, "HH:mm:ss") " " msg "`n", DEBUG_LOG, "UTF-8"
}

FindClaudeButton(skipCache := false) {
    global hwndClaude
    if !skipCache {
        try {
            if btn && btn.Name = BUTTON_NAME && WinExist(hwndClaude)
                return btn
        }
    }
    for h in WinGetList("ahk_exe claude.exe") {
        try {
            el := UIA.ElementFromHandle(h).FindElement({Type:"Button", Name:BUTTON_NAME})
            hwndClaude := h
            return el
        }
    }
    return ""
}

Start() {
    global state, btn, startTick, mode
    btn := FindClaudeButton()
    if !btn {
        mode := ""
        TrayTip "Claude の「" BUTTON_NAME "」ボタンが見つかりません", "Claude Voice"
        Log("button not found")
        return
    }
    if !WinActive(hwndClaude) {
        WinActivate hwndClaude
        WinWaitActive hwndClaude, , 2
    }
    btn.Click()
    startTick := A_TickCount
    state := "recording"
    Log("started (" (A_TickCount - pressTick) "ms after key down)")
    ToolTip "🎤 Claude 音声入力中…"
    if !isDown && mode = "pending"   ; 起動処理中にキーが離されていた場合
        KeyUp()
}

SendNow(reason) {
    if state != "recording"
        return
    wait := MIN_REC_MS - (A_TickCount - startTick)
    if wait > 0
        Sleep wait
    if WinExist(hwndClaude) {
        WinActivate hwndClaude
        WinWaitActive hwndClaude, , 1
    }
    Finish(reason)                   ; 先に状態を戻す（自分の Enter を横取りしないため）
    Send "{Enter}"                   ; 1回目: Claude が録音を止めて文字起こしを始める
    WaitAndSend()
}

; 文字起こしが終わる（ボタン名が「音声入力」に戻る）のを待って、2回目の Enter で送信
WaitAndSend() {
    global state, btn
    state := "busy"
    ToolTip "⏳ 文字起こし中…"
    t0 := A_TickCount, seen := []
    loop {
        Sleep 150
        n := ""
        try n := btn.Name
        if n != BUTTON_NAME && Mod(A_Index, 5) = 0 {
            ; 要素が作り直されている場合に備えて探し直す
            try {
                el := UIA.ElementFromHandle(hwndClaude).FindElement({Type:"Button", Name:BUTTON_NAME})
                btn := el, n := BUTTON_NAME
            }
        }
        if seen.Length = 0 || seen[seen.Length] != n
            seen.Push(n)
        if n = BUTTON_NAME
            break
        if A_TickCount - t0 > TIMEOUT_MS {
            Log("timeout; names=" Join(seen))
            TrayTip "文字起こしの完了を検知できませんでした（送信していません）", "Claude Voice"
            state := "idle", ToolTip()
            SetTimer Prefetch, -1500
            return
        }
    }
    Sleep AFTER_DONE_MS
    if WinActive(hwndClaude)
        Send "{Enter}"                ; 2回目: 送信
    Log("sent after " (A_TickCount - t0) "ms; names=" Join(seen))
    state := "idle"
    ToolTip
    SetTimer Prefetch, -1500         ; 送信後に作り直されたボタンを、次回のために探しておく
}

ShellMsg(wParam, lParam, *) {
    ; 4 = HSHELL_WINDOWACTIVATED, 0x8004 = HSHELL_RUDEAPPACTIVATED
    if (wParam = 4 || wParam = 0x8004) {
        try {
            if WinGetProcessName(lParam) = "claude.exe"
                SetTimer Prefetch, -300
        }
    }
}

Prefetch() {
    global btn
    if state != "idle"
        return
    try {
        if btn && btn.Name = BUTTON_NAME && WinExist(hwndClaude)
            return                   ; 覚えているボタンがまだ使える
    }
    t0 := A_TickCount
    el := FindClaudeButton(true)
    if el {
        btn := el
        Log("prefetch: found in " (A_TickCount - t0) "ms")
    }
}

Join(arr) {
    s := ""
    for v in arr
        s .= "[" v "]"
    return s
}

Finish(reason) {
    global state, mode, stopOnRelease
    Log("finish: " reason)
    state := "idle", mode := "", stopOnRelease := false
    ToolTip
}
