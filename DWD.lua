-- DWD: Ding When Done
-- Grind checker for WoW: Forever (Interface 16001). Press START, kill mobs, press STOP: DWD averages the
-- XP of the mob kills in between and tells you how long and how many kills are left until the next level.
-- v0.3: STOP -> name -> SAVE (saves and starts fresh), customizable mini window, XP bar, visibility rules,
-- minimap button, side window for the advanced comparison, guided tour, About.
-- Files: DWD_Core (logic), DWD_Stats (math), DWD_DB (SavedVariables), DWD_Style (skins),
--        DWD_UI (window, widgets, popup), DWD_Mini (timer block), DWD_Tabs (History / Compare / Settings),
--        DWD_Extras (XP bar, visibility, minimap), DWD_Tour (tour), this file (events, slash).

local ADDON_NAME, DWD = ...

local L = DWD.L
local Core, DB, UI, Style = DWD.Core, DWD.DB, DWD.UI, DWD.Style
local say = UI.say
local DWD_VERSION = UI.VERSION

local function isSecret(v)
  return (issecretvalue and issecretvalue(v)) and true or false
end

----------------------------------------------------------------------------------------------------
-- Sessions: STOP -> name -> SAVE (history) -> fresh session. DISCARD drops it.
----------------------------------------------------------------------------------------------------

local function defaultName()
  local S = Core.S
  local zone = S.zone or L["Session"]
  local t = S.startClock or (time and time())
  return string.format("%s %s", zone, UI.date(t))
end

-- settle pending XP and make sure the session is stopped (running -> stopped)
local function finish(now)
  Core.flush(now)
  if Core.S.state == "running" then Core.stop(now) end
end

local function saveSession(name)
  if DWD.Demo and DWD.Demo.on then return end
  local now = GetTime()
  if Core.S.state == "ready" then return end
  finish(now)
  if not Core.S.archived and (Core.S.kills or 0) > 0 then
    local rec = Core.record(now)
    rec.name = (name and name ~= "") and name or defaultName()
    rec = DB.addRecord(rec)
    UI.onRecordArchived(rec)
    say(string.format(L["Session saved as #%d: %s"], rec.id, rec.name))
  elseif (Core.S.kills or 0) == 0 then
    say(L["No kills in this session, nothing to save."])
  end
  Core.reset()
  if DWD.ui.popup then DWD.ui.popup:Hide() end
  UI.refreshAll()
end

local function discardSession()
  Core.reset()
  if DWD.ui.popup then DWD.ui.popup:Hide() end
  say(L["Session discarded."])
  UI.refreshAll()
end

----------------------------------------------------------------------------------------------------
-- Actions
----------------------------------------------------------------------------------------------------

local function startSession()
  if DWD.Demo and DWD.Demo.on then UI.say(L["Demo mode is on: turn it off in Settings > General to track."]) return end
  local ok, why = Core.start(GetTime())
  if ok then
    say(string.format(L["Session started. XP needed: %s"], UI.int(Core.S.startNeeded or 0)))
  else
    local map = {
      state = L["the last session is not saved yet: press SAVE first"],
      max = L["max level"], xpoff = L["XP gain is off"], secret = L["XP is hidden by the game"],
    }
    say(string.format(L["Cannot start: %s"], map[why] or L["XP could not be read"]))
  end
  UI.refreshAll()
end

-- STOP while running; SAVE (same button) once stopped
local function stopSession()
  if DWD.Demo and DWD.Demo.on then UI.say(L["Demo mode is on: turn it off in Settings > General to track."]) return end
  local st = Core.S.state
  if st == "running" then
    finish(GetTime())
    say(L["Session stopped."])
    UI.refreshAll()
    UI.openSavePopup(true)
  elseif st == "stopped" or st == "levelup" then
    UI.openSavePopup(true)
  end
end

----------------------------------------------------------------------------------------------------
-- /dwd check  (read-only diagnostic dump)
----------------------------------------------------------------------------------------------------

local function describe(value, err)
  if value ~= nil then return tostring(value) end
  if err == "secret" then return "SECRET (hidden by the game)" end
  if err then return "unreadable (" .. err .. ")" end
  return "nil"
end

local function runCheck()
  local d = Core.diag()
  local build, buildNo, _, toc
  if GetBuildInfo then build, buildNo, _, toc = GetBuildInfo() end
  say("--- DWD " .. DWD_VERSION .. " check ---")
  say(string.format("client %s build %s, interface %s (addon TOC 16001), client locale %s, DWD language %s",
    tostring(build), tostring(buildNo), tostring(toc), GetLocale and GetLocale() or "?", DWD.LOCALE))
  say("UnitXP('player') = " .. describe(d.xp, d.xpErr))
  say("UnitXPMax('player') = " .. describe(d.max, d.xpErr))
  say("UnitLevel('player') = " .. describe(d.level))
  if d.xp and d.max then say("XP still needed = " .. tostring(d.max - d.xp)) end
  say("GetXPExhaustion() (rested XP) = " .. (d.rested and tostring(d.rested) or (d.restedErr and describe(nil, d.restedErr) or "none")))
  say("max level / XP off: " .. tostring(d.noXP or "no"))
  say(string.format("events since login: XP updates %d, kill messages (CHAT_MSG_COMBAT_XP_GAIN) %d, quest turn-ins %d, hidden reads %d",
    d.stats.xpEvents, d.stats.signals, d.stats.quests, d.stats.secretEvents))
  local s = d.session
  say(string.format("session: %s, kills %d (log %d), XP gained %d, ignored quest XP %d, ignored other XP %d, hidden skips %d",
    s.state, s.kills, #(s.log or {}), s.xpGained, s.excludedQuest, s.excludedOther, s.gapSkips))
  say("saved to history: " .. tostring(s.archived and true or false))
  say(string.format("kill counting: %s (strict = a kill needs XP + kill message)", d.strict and "strict" or "lenient"))
  say(string.format("history: %d / %d sessions", #DB.history(), DB.MAX_HISTORY))
  if d.stats.xpEvents > 0 and d.stats.signals == 0 then
    say("Hint: XP changed but no kill message arrived yet. Kill a mob, run /dwd check again; if kill messages stay 0 try /dwd strict off.")
  end
  say("--- end of check ---")
end

----------------------------------------------------------------------------------------------------
-- Events
----------------------------------------------------------------------------------------------------

local eventFrame = CreateFrame("Frame")
DWD.eventFrame = eventFrame
eventFrame:RegisterEvent("ADDON_LOADED")
eventFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
eventFrame:RegisterEvent("PLAYER_LOGOUT")
eventFrame:RegisterEvent("PLAYER_XP_UPDATE")
eventFrame:RegisterEvent("PLAYER_LEVEL_UP")
eventFrame:RegisterEvent("CHAT_MSG_COMBAT_XP_GAIN")
eventFrame:RegisterEvent("QUEST_TURNED_IN")
eventFrame:RegisterEvent("PLAYER_REGEN_DISABLED")
eventFrame:RegisterEvent("PLAYER_REGEN_ENABLED")
eventFrame:RegisterEvent("PLAYER_UPDATE_RESTING")

local restored = false

-- the session stopped itself because of a level-up
local function onLeveled()
  say(L["Level up! Session stopped. Name it and press SAVE to keep it."])
  UI.refreshAll()
  UI.openSavePopup(false)               -- no keyboard focus: you may be in combat
end

local function onEvent(_, event, arg1, arg2)
  if event == "ADDON_LOADED" then
    if arg1 ~= ADDON_NAME then return end
    DB.ensure()
    local st = DB.settings()
    DWD.SetLanguage(st.language)
    Core.strict = st.strictKills
    Core.onClassify = function(amount, verdict, reason)
      if DB.settings().debug then
        say(string.format("debug: %d XP -> %s (%s)", amount, verdict, reason))
      end
    end
    UI.create({ start = startSession, stop = stopSession, save = saveSession, discard = discardSession,
                defaultName = defaultName })
    UI.buildTabs()
    DWD.Extras.build()
    DWD.Options.register()
    UI.applyAppearance()
    UI.restorePosition()
    UI.applyLockState()
    UI.setExpanded(false)                 -- always starts minimized
    DWD.Extras.updateVisibility()
    UI.refreshAll()
  elseif event == "PLAYER_ENTERING_WORLD" then
    if not Core.last then Core.prime() end
    if not restored then
      restored = true
      if DWDDB and DWDDB.session then Core.import(DWDDB.session) end
      if (Core.S.state == "stopped" or Core.S.state == "levelup") and not Core.S.archived then
        if (Core.S.kills or 0) > 0 then UI.openSavePopup(false) else Core.reset() end
      end
      if not DB.settings().tourSeen then DWD.Tour.offer() end
    end
    DWD.Extras.inCombat = (InCombatLockdown and InCombatLockdown()) and true or false
    DWD.Extras.updateVisibility()
    UI.refreshAll()
  elseif event == "PLAYER_XP_UPDATE" then
    if arg1 ~= nil and not isSecret(arg1) and arg1 ~= "player" then return end
    local wasRunning = Core.S.state == "running"
    Core.onXPUpdate(GetTime())
    if wasRunning and Core.S.state == "levelup" then onLeveled() end
    UI.refreshTimer()
  elseif event == "PLAYER_LEVEL_UP" then
    local wasRunning = Core.S.state == "running"
    Core.onLevelUpEvent(GetTime())
    if wasRunning then onLeveled() end
    UI.refreshAll()
  elseif event == "CHAT_MSG_COMBAT_XP_GAIN" then
    -- the event itself is the kill signal; the text only gives the mob name for the kill log
    local ok, name, lvl = pcall(Core.mobFromMessage, arg1)
    if not ok then name, lvl = nil, nil end
    Core.onKillSignal(GetTime(), name, lvl)
  elseif event == "QUEST_TURNED_IN" then
    Core.onQuestTurnedIn(GetTime(), arg2)   -- (questID, xpReward, moneyReward)
  elseif event == "PLAYER_REGEN_DISABLED" or event == "PLAYER_REGEN_ENABLED" then
    DWD.Extras.inCombat = event == "PLAYER_REGEN_DISABLED"
    DWD.Extras.updateVisibility()
  elseif event == "PLAYER_UPDATE_RESTING" then
    DWD.Extras.updateVisibility()
  elseif event == "PLAYER_LOGOUT" then
    -- an unsaved session survives the logout as STOPPED; the name popup comes back after login
    DB.ensure()
    local now = GetTime()
    if Core.S.state == "running" then Core.flush(now) end
    DWDDB.session = Core.export(now)
  end
end
eventFrame:SetScript("OnEvent", onEvent)

local tickAcc, pageAcc = 0, 0
local function onUpdate(_, elapsed)
  tickAcc = tickAcc + (elapsed or 0)
  if tickAcc < 0.25 then return end
  pageAcc = pageAcc + tickAcc
  tickAcc = 0
  local now = GetTime()
  Core.update(now)
  if not DWD.ui.anchored then UI.normalizeAnchor() end
  DWD.Extras.tick()
  local shown = DWD.ui.frame and DWD.ui.frame:IsShown()
  if shown then UI.refreshTimer() end
  if pageAcc >= 1 then
    pageAcc = 0
    if shown and DWD.ui.expanded and UI.activeTab ~= "settings" and Core.S.state == "running" then
      UI.refreshPage()
    end
  end
end
eventFrame:SetScript("OnUpdate", onUpdate)

----------------------------------------------------------------------------------------------------
-- Slash command
----------------------------------------------------------------------------------------------------

local function printHelp()
  say("DWD " .. DWD_VERSION .. " - Ding When Done")
  say("  /dwd - " .. L["show or hide the window"])
  say("  /dwd start | stop | save - " .. L["same as the buttons"])
  say("  /dwd discard - " .. L["throw the stopped session away"])
  say("  /dwd tour - " .. L["guided tour"])
  say("  /dwd settings - " .. L["open the settings"])
  say("  /dwd about - " .. L["DWD's page in the game's Options > AddOns"])
  say("  /dwd demo - " .. L["demo mode on / off (made-up data)"])
  say("  /dwd expand | collapse - " .. L["big window with history, compare, settings"])
  say("  /dwd history | compare | settings - " .. L["open that tab"])
  say("  /dwd lock | unlock - " .. L["lock the window position"])
  say("  /dwd status - " .. L["print the current numbers"])
  say("  /dwd check - " .. L["diagnostic dump (is XP readable? do kill messages arrive?)"])
  say("  /dwd lang auto|en|de - " .. L["language"])
  say("  /dwd skin modern|blizzard - " .. L["style"])
  say("  /dwd opacity <30-100> - " .. L["background opacity"])
  say("  /dwd strict on|off - " .. L["count kills only with kill message (on) or every non-quest XP (off)"])
  say("  /dwd debug on|off - " .. L["print how each XP gain was classified"])
end

local function printStatus()
  local c = Core.compute(GetTime())
  local parts = { c.state, "kills " .. c.kills, "XP " .. c.xpGained, "time " .. UI.duration(c.elapsed) }
  if c.xpLeft then parts[#parts + 1] = "XP left " .. tostring(c.xpLeft) end
  if c.timeLeft then
    parts[#parts + 1] = "to level " .. UI.duration(c.timeLeft)
    parts[#parts + 1] = "kills left " .. tostring(c.killsLeft)
  end
  say(table.concat(parts, ", "))
end

SLASH_DWD1 = "/dwd"
SlashCmdList["DWD"] = function(msg)
  DB.ensure()
  local raw = tostring(msg or ""):gsub("^%s+", ""):gsub("%s+$", "")
  local cmd, rest = string.match(raw, "^(%S+)%s*(.-)$")
  cmd = string.lower(cmd or "")
  rest = string.lower(rest or "")
  local st = DB.settings()
  if cmd == "" or cmd == "toggle" then
    UI.show(not (DWD.ui.frame and DWD.ui.frame:IsShown()))
  elseif cmd == "show" then UI.show(true)
  elseif cmd == "hide" then UI.show(false)
  elseif cmd == "start" then UI.show(true) startSession()
  elseif cmd == "stop" then stopSession()
  elseif cmd == "save" then UI.show(true) stopSession()
  elseif cmd == "discard" or cmd == "reset" then discardSession()
  elseif cmd == "tour" then DWD.Tour.start()
  elseif cmd == "expand" then UI.show(true) UI.setExpanded(true)
  elseif cmd == "collapse" or cmd == "mini" then UI.setExpanded(false)
  elseif cmd == "about" then DWD.Options.open()
  elseif cmd == "demo" then DWD.Demo.set(not DWD.Demo.on)
  elseif cmd == "history" or cmd == "compare" or cmd == "settings" then
    UI.show(true) UI.setExpanded(true) UI.selectTab(cmd)
  elseif cmd == "lock" then UI.setLocked(true) say(L["Window locked."])
  elseif cmd == "unlock" then UI.setLocked(false) say(L["Window unlocked."])
  elseif cmd == "status" then printStatus()
  elseif cmd == "check" then runCheck()
  elseif cmd == "lang" or cmd == "language" then
    local map = { en = "enUS", enus = "enUS", de = "deDE", dede = "deDE", auto = "auto" }
    if map[rest] then UI.setLanguage(map[rest]) end
    say(string.format(L["Active language: %s"], DWD.LANGUAGE_NAMES[DWD.LOCALE] or DWD.LOCALE))
  elseif cmd == "skin" or cmd == "style" then
    if rest == "blizzard" then rest = "classic" end
    if rest == "modern" or rest == "classic" then
      st.skin = rest
      UI.applyAppearance()
      UI.refreshAll()
    end
    say("skin " .. (st.skin == "classic" and "blizzard" or st.skin))
  elseif cmd == "opacity" then
    local n = tonumber(rest)
    if n then
      if n < 30 then n = 30 elseif n > 100 then n = 100 end
      st.bgOpacity = n
      Style.applyBackgroundOpacity(n)
      say("opacity " .. n)
    else
      say("/dwd opacity <30-100>")
    end
  elseif cmd == "strict" then
    if rest == "on" or rest == "off" then
      st.strictKills = (rest == "on")
      Core.strict = st.strictKills
    end
    say(Core.strict and L["Counting: kill = XP + kill message (strict)"] or L["Counting: every XP gain except quests (lenient)"])
  elseif cmd == "debug" then
    if rest == "on" or rest == "off" then st.debug = (rest == "on") end
    say("debug " .. (st.debug and "on" or "off"))
  elseif cmd == "help" or cmd == "?" then
    printHelp()
  else
    say(L["Unknown command. Type /dwd help"])
  end
end

-- the game's addon compartment (named in the TOC)
function DWD_OnAddonCompartmentClick()
  UI.show()
end

-- test hooks (no effect in game)
DWD.refreshUI = UI.refreshAll
DWD.startSession, DWD.stopSession, DWD.saveSession, DWD.discardSession = startSession, stopSession, saveSession, discardSession
DWD.formatDuration = UI.duration
DWD.onEvent, DWD.onUpdate = onEvent, onUpdate
