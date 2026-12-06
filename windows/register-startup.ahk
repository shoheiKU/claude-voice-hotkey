#Requires AutoHotkey v2.0
; claude-voice.ahk をスタートアップに登録する（一度だけ実行）
target := A_ScriptDir "\claude-voice.ahk"
lnk := A_Startup "\claude-voice.lnk"
FileCreateShortcut target, lnk, A_ScriptDir, , "Claude 音声入力（F10）"
if FileExist(lnk)
    MsgBox "スタートアップに登録しました。`n" lnk, "Claude Voice"
else
    MsgBox "登録できませんでした。", "Claude Voice", "Icon!"
