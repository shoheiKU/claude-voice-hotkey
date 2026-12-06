-- ============================================================
--  claude-voice.lua  (Hammerspoon)
--  Claude Code（ターミナル）の音声入力をホットキーで呼び出す
--
--  F10 を押しっぱなし → 話す → 離すと録音停止 → 文字起こしして送信
--  F10 を短く1回押す   → 録音が続く → Enter（または F10）で停止して送信
--  Esc                → 録音を取り消す（Claude Code 標準の動作）
--
--  前提: Claude Code で `/voice tap` を有効にしておくこと（README 参照）
-- ============================================================

local M = {}

-- ---- 設定 ----
M.config = {
  hotkey      = { mods = {}, key = "f10" },     -- 例: { mods = {"ctrl", "alt"}, key = "space" }
  terminalApp = "Terminal",                       -- "iTerm2" / "Ghostty" / "WezTerm" / "Warp" など
  voiceKey    = { mods = {}, key = "space" },    -- Claude Code の voice:pushToTalk に割り当てたキー
  holdSeconds = 0.4,                              -- これ以上押していたら「押しっぱなし」
  focusDelay  = 0.15,                             -- ターミナルを前面に出してから待つ秒数
  minRecord   = 0.7,                              -- 録音開始から停止までの最低秒数
}

-- ---- 状態 ----
local state = "idle"        -- idle / starting / recording
local mode = nil            -- pending（押下中）/ hold / tap
local isDown = false
local pressTime, releaseTime, startTime = 0, 0, 0
local stopOnRelease = false
local alertId = nil
local enterTap = nil

local function now() return hs.timer.secondsSinceEpoch() end

local function showAlert(msg)
  if alertId then hs.alert.closeSpecific(alertId) end
  alertId = hs.alert.show(msg, {}, hs.screen.mainScreen(), "forever")
end

local function hideAlert()
  if alertId then hs.alert.closeSpecific(alertId) end
  alertId = nil
end

local function terminalIsFront()
  local front = hs.application.frontmostApplication()
  return front ~= nil and front:name() == M.config.terminalApp
end

local function focusTerminal()
  local app = hs.application.get(M.config.terminalApp)
  if app then app:activate() else hs.application.launchOrFocus(M.config.terminalApp) end
end

local function sendVoiceKey()
  hs.eventtap.keyStroke(M.config.voiceKey.mods, M.config.voiceKey.key, 20000)
end

local function finish()
  state, mode, stopOnRelease = "idle", nil, false
  hideAlert()
end

local function stop()
  if state ~= "recording" then return end
  state = "stopping"
  local wait = M.config.minRecord - (now() - startTime)
  hs.timer.doAfter(math.max(wait, 0), function()
    local needFocus = not terminalIsFront()
    if needFocus then focusTerminal() end
    hs.timer.doAfter(needFocus and M.config.focusDelay or 0, function()
      sendVoiceKey()            -- 2回目のタップ: Claude Code が録音を止めて送信する
      finish()
    end)
  end)
end

local handleRelease

local function start()
  state = "starting"
  local needFocus = not terminalIsFront()
  if needFocus then focusTerminal() end
  hs.timer.doAfter(needFocus and M.config.focusDelay or 0, function()
    sendVoiceKey()              -- 1回目のタップ: 録音開始
    startTime = now()
    state = "recording"
    showAlert("🎤 Claude Code 音声入力中…")
    if not isDown and mode == "pending" then handleRelease() end
  end)
end

handleRelease = function()
  if state ~= "recording" then return end
  if mode == "pending" then
    if releaseTime - pressTime >= M.config.holdSeconds then
      mode = "hold"
      stop()
    else
      mode = "tap"
      showAlert("🎤 Claude Code 音声入力中…  Enter（または F10）で送信 / Esc で取り消し")
    end
  elseif stopOnRelease then
    stop()
  end
end

local function onPress()
  if isDown then return end     -- キーリピートは無視
  isDown = true
  if state == "idle" then
    pressTime = now()
    mode = "pending"
    start()
  elseif state == "recording" and mode == "tap" then
    stopOnRelease = true
  end
end

local function onRelease()
  isDown = false
  releaseTime = now()
  handleRelease()
end

function M.start()
  hs.hotkey.bind(M.config.hotkey.mods, M.config.hotkey.key, onPress, onRelease)

  -- 1回押しモードの録音中だけ、ターミナルでの Enter を「停止して送信」に置き換える
  enterTap = hs.eventtap.new({ hs.eventtap.event.types.keyDown }, function(e)
    if state ~= "recording" or not terminalIsFront() then return false end
    local code = e:getKeyCode()
    if code == hs.keycodes.map["return"] or code == hs.keycodes.map["padenter"] then
      if mode == "tap" then
        stop()
        return true             -- Enter 自体は渡さない
      end
    elseif code == hs.keycodes.map["escape"] then
      finish()                  -- Esc は Claude Code に渡して取り消してもらう
    end
    return false
  end)
  enterTap:start()
  hs.alert.show("Claude Voice: 準備完了（" .. M.config.hotkey.key:upper() .. "）")
end

return M
