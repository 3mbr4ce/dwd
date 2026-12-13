-- DWD: Ding When Done - core logic (no UI, no frames, so it can be tested headless)
--
-- Session state machine:   ready --START--> running --STOP--> stopped
--                                              |--(level up)--> levelup
--                          any state --RESET--> ready
--
-- Counting rule: ONLY mob-kill XP is counted. See README "How kills are told apart from quest XP".
--   * The XP amount always comes from real UnitXP()/UnitXPMax() deltas (PLAYER_XP_UPDATE), never
--     from chat text, so it is locale-independent and includes the rested bonus.
--   * A delta counts as a KILL only if a CHAT_MSG_COMBAT_XP_GAIN event (the "<mob> dies, you gain N
--     experience" line) fired within KILL_WINDOW seconds of it.
--   * A delta is EXCLUDED as quest XP if a QUEST_TURNED_IN event happened within QUEST_WINDOW seconds
--     and either the quest XP is unknown or equals the delta (quest XP wins over a kill signal).
--
-- v0.2: every counted kill is written to a kill log (sequence, time into the session, XP, mob name when
-- the game lets us read it). The mob name is only a label for the log: it never decides whether XP counts.
-- A finished session becomes a "record" (Core.record) that DWD keeps in its history.
local _, DWD = ...

local Core = {}
DWD.Core = Core

Core.KILL_WINDOW = 0.75    -- seconds around an XP delta in which a kill signal must arrive
Core.QUEST_WINDOW = 2.5    -- seconds around an XP delta in which a quest turn-in excludes it
Core.LEVELUP_GRACE = 1.5   -- seconds after a level-up in which the level-up delta is still queued
Core.MAX_LOG = 400         -- kills kept in the kill log of one session
Core.strict = true         -- true: a delta without a kill signal is NOT counted (recommended)
Core.onClassify = nil      -- optional debug hook: function(amount, verdict, reason)

local SIGNAL_KEEP = 10     -- seconds an unused signal / quest mark is remembered
local MAX_LIST = 60

local function isSecret(v)
  return (issecretvalue and issecretvalue(v)) and true or false
end
Core.isSecret = isSecret

-- Safe number read: returns number, or nil + "secret" | "invalid" | "error" | "missing".
local function readNumber(fn, ...)
  if not fn then return nil, "missing" end
  local ok, v = pcall(fn, ...)
  if not ok then return nil, "error" end
  if isSecret(v) then return nil, "secret" end
  if type(v) ~= "number" then return nil, "invalid" end
  return v
end

local function readString(fn, ...)
  if not fn then return nil end
  local ok, v = pcall(fn, ...)
  if not ok or isSecret(v) or type(v) ~= "string" or v == "" then return nil end
  return v
end
Core.readString = readString

local function readFlag(fn, ...)
  if not fn then return false end
  local ok, v = pcall(fn, ...)
  if not ok or isSecret(v) then return false end
  return v and true or false
end

local function newSession()
  return {
    state = "ready",     -- "ready" | "running" | "stopped" | "levelup"
    level = nil,
    startXP = nil,
    startMax = nil,
    startNeeded = nil,   -- XP still needed when START was pressed (UnitXPMax - UnitXP)
    startedAt = nil,
    stopAt = nil,
    activeSeconds = 0,
    kills = 0,
    xpGained = 0,
    xpLeft = nil,        -- XP still missing to the next level (frozen on STOP)
    excludedQuest = 0,   -- XP deltas ignored because of a quest turn-in
    excludedOther = 0,   -- XP deltas ignored because no kill signal came with them
    gapSkips = 0,        -- XP changes skipped because the game hid the value (secret)
    startClock = nil,    -- time() at START (wall clock, for the history date)
    zone = nil,
    char = nil,
    log = {},            -- { { t = seconds into the session, xp = n, n = "mob name" or nil, l = mob level }, ... }
    archived = false,    -- true once this session was written to the history
  }
end

local S = newSession()
local pending, signals, marks = {}, {}, {}
Core.S = S
Core.last = nil          -- { xp, max, gap } last readable XP baseline
Core.stats = { xpEvents = 0, signals = 0, quests = 0, unreadable = nil, secretEvents = 0 }

local function clearLists()
  pending, signals, marks = {}, {}, {}
end

local function replaceSession(fresh)
  for k in pairs(S) do S[k] = nil end
  for k, v in pairs(fresh) do S[k] = v end
end

----------------------------------------------------------------------------------------------------
-- Reading the game
----------------------------------------------------------------------------------------------------

function Core.readXP()
  local xp, e1 = readNumber(UnitXP, "player")
  local max, e2 = readNumber(UnitXPMax, "player")
  if not xp or not max then return nil, nil, e1 or e2 end
  return xp, max
end

function Core.readLevel()
  return (readNumber(UnitLevel, "player"))
end

-- "xpoff" (XP gain switched off), "max" (max level / no XP bar) or nil
function Core.noXPReason()
  if readFlag(IsXPUserDisabled) then return "xpoff" end
  if readFlag(IsPlayerAtEffectiveMaxLevel) then return "max" end
  local lvl = Core.readLevel()
  local cap = readNumber(GetMaxPlayerLevel)
  if lvl and cap and cap > 0 and lvl >= cap then return "max" end
  local _, max = Core.readXP()
  if max and max <= 0 then return "max" end
  return nil
end

-- Take a fresh XP baseline. Returns true or false, reason.
function Core.prime()
  local xp, max, err = Core.readXP()
  if xp then
    Core.last = { xp = xp, max = max }
    Core.stats.unreadable = nil
    return true
  end
  Core.stats.unreadable = err
  return false, err
end

----------------------------------------------------------------------------------------------------
-- Session control
----------------------------------------------------------------------------------------------------

function Core.start(now)
  if S.state ~= "ready" then return false, "state" end
  local why = Core.noXPReason()
  if why then return false, why end
  local xp, max, err = Core.readXP()
  if not xp then return false, err or "invalid" end
  Core.last = { xp = xp, max = max }
  Core.stats.unreadable = nil
  clearLists()
  replaceSession(newSession())
  S.state = "running"
  S.level = Core.readLevel()
  S.startXP, S.startMax = xp, max
  S.startNeeded = max - xp
  S.startedAt = now
  S.xpLeft = max - xp
  S.startClock = time and time() or nil
  S.zone = readString(GetRealZoneText) or readString(GetZoneText)
  S.char = readString(UnitName, "player")
  return true
end

local function freeze(now)
  S.activeSeconds = S.activeSeconds + math.max(0, now - (S.startedAt or now))
  S.stopAt = now
end

function Core.stop(now)
  if S.state ~= "running" then return false end
  freeze(now)
  S.state = "stopped"
  if Core.last then S.xpLeft = Core.last.max - Core.last.xp end
  return true
end

-- Level-up while running: auto-stop, RESET is required before the next START.
function Core.levelUp(now)
  if S.state ~= "running" then return false end
  freeze(now)
  S.state = "levelup"
  S.xpLeft = 0
  return true
end

function Core.reset()
  replaceSession(newSession())
  clearLists()
  Core.prime()
  return true
end

----------------------------------------------------------------------------------------------------
-- Mob names (only a label for the kill log)
----------------------------------------------------------------------------------------------------

-- Turns a global format string like "%s dies, you gain %d experience." into "^(.-) dies, you gain (%d+)".
local function formatToPattern(fmt)
  if type(fmt) ~= "string" or isSecret(fmt) then return nil end
  fmt = fmt:gsub("%%%d%$([sd])", "%%%1")            -- "%1$s" -> "%s"
  local cut = fmt:find("%%d")
  if not cut then return nil end
  fmt = fmt:sub(1, cut + 1)
  fmt = fmt:gsub("([%(%)%.%+%-%*%?%[%]%^%$])", "%%%1")
  fmt = fmt:gsub("%%s", "(.-)"):gsub("%%d", "(%%d+)")
  return "^" .. fmt
end
Core.formatToPattern = formatToPattern

local killPatterns
local function getKillPatterns()
  if killPatterns then return killPatterns end
  killPatterns = {}
  for _, g in ipairs({ "COMBATLOG_XPGAIN_FIRSTPERSON", "COMBATLOG_XPGAIN_EXHAUSTION1",
                       "COMBATLOG_XPGAIN_EXHAUSTION2", "COMBATLOG_XPGAIN_EXHAUSTION4",
                       "COMBATLOG_XPGAIN_EXHAUSTION5" }) do
    local p = formatToPattern(_G and _G[g])
    if p then killPatterns[#killPatterns + 1] = p end
  end
  return killPatterns
end

-- Best effort: mob name (and level) for a kill message. Never errors, returns nil when unknown.
function Core.mobFromMessage(msg)
  local name
  if type(msg) == "string" and not isSecret(msg) then
    for _, p in ipairs(getKillPatterns()) do
      local ok, n = pcall(string.match, msg, p)
      if ok and n and n ~= "" then name = n break end
    end
  end
  local lvl
  local tname = readString(UnitName, "target")
  if tname and readFlag(UnitIsDead, "target") then
    if not name then name = tname end
    if name == tname then lvl = readNumber(UnitLevel, "target") end
  end
  return name, lvl
end

----------------------------------------------------------------------------------------------------
-- Events
----------------------------------------------------------------------------------------------------

local function prune(list, now)
  local out = {}
  for _, e in ipairs(list) do
    if not e.used and now - e.t <= SIGNAL_KEEP then out[#out + 1] = e end
  end
  while #out > MAX_LIST do table.remove(out, 1) end
  return out
end

-- CHAT_MSG_COMBAT_XP_GAIN fired: the game says "a mob died and gave XP".
-- name / lvl are optional labels for the kill log.
function Core.onKillSignal(now, name, lvl)
  Core.stats.signals = Core.stats.signals + 1
  signals[#signals + 1] = { t = now, name = name, lvl = lvl }
  if #signals > MAX_LIST then table.remove(signals, 1) end
end

-- QUEST_TURNED_IN(questID, xpReward, moneyReward)
function Core.onQuestTurnedIn(now, xpReward)
  Core.stats.quests = Core.stats.quests + 1
  local amt
  if isSecret(xpReward) or type(xpReward) ~= "number" then
    amt = nil                      -- unknown XP: any delta right here is treated as quest XP
  elseif xpReward <= 0 then
    return                         -- this quest gave no XP, nothing to exclude
  else
    amt = xpReward
  end
  marks[#marks + 1] = { t = now, amt = amt }
  if #marks > MAX_LIST then table.remove(marks, 1) end
end

function Core.onLevelUpEvent(now)
  Core.levelUp(now)
end

-- PLAYER_XP_UPDATE
function Core.onXPUpdate(now)
  Core.stats.xpEvents = Core.stats.xpEvents + 1
  local xp, max, err = Core.readXP()
  if not xp then
    Core.stats.unreadable = err
    Core.stats.secretEvents = Core.stats.secretEvents + 1
    if Core.last then Core.last.gap = true end
    return
  end
  Core.stats.unreadable = nil
  local L = Core.last
  if not L then
    Core.last = { xp = xp, max = max }
    return
  end
  if L.gap then
    -- the game hid XP for a while: take a new baseline instead of guessing what happened
    if S.state == "running" then S.gapSkips = S.gapSkips + 1 end
    Core.last = { xp = xp, max = max }
    if S.state == "running" then S.xpLeft = max - xp end
    return
  end
  local gain, leveled = 0, false
  if max ~= L.max then
    leveled = true                              -- the XP bar maximum changed: a level was gained
    gain = (L.max - L.xp) + xp
  elseif xp > L.xp then
    gain = xp - L.xp
  end
  L.xp, L.max = xp, max
  if S.state == "running" then S.xpLeft = max - xp end
  if leveled and S.state == "running" then Core.levelUp(now) end
  local accept = S.state == "running"
    or (leveled and S.state == "levelup" and S.stopAt and (now - S.stopAt) <= Core.LEVELUP_GRACE)
  if gain > 0 and accept then
    pending[#pending + 1] = { amt = gain, t = now, leveled = leveled }
    if #pending > MAX_LIST then table.remove(pending, 1) end
  end
end

----------------------------------------------------------------------------------------------------
-- Classifying XP deltas
----------------------------------------------------------------------------------------------------

local function takeQuestMark(p)
  for _, m in ipairs(marks) do
    if not m.used and math.abs(m.t - p.t) <= Core.QUEST_WINDOW and (m.amt == nil or m.amt == p.amt) then
      m.used = true
      return true
    end
  end
  return false
end

local function takeKillSignal(p)
  local best, bestD
  for _, s in ipairs(signals) do
    if not s.used then
      local d = math.abs(s.t - p.t)
      if d <= Core.KILL_WINDOW and (not bestD or d < bestD) then best, bestD = s, d end
    end
  end
  if best then best.used = true return best end
  return nil
end

local function classify(p)
  if takeQuestMark(p) then return "exclude", "quest" end
  local sig = takeKillSignal(p)
  if sig then return "kill", "signal", sig end
  if Core.strict then return "exclude", "nosignal" end
  return "kill", "lenient"
end

local function logKill(p, sig)
  local log = S.log
  if not log then log = {} S.log = log end
  if #log >= Core.MAX_LOG then return end
  local t = 0
  if S.startedAt then t = math.max(0, p.t - S.startedAt) end
  log[#log + 1] = { t = math.floor(t * 10 + 0.5) / 10, xp = p.amt, n = sig and sig.name or nil,
                    l = sig and sig.lvl or nil }
end

-- Call every UI tick (0.25 s): settles deltas that are older than KILL_WINDOW.
function Core.update(now)
  local i = 1
  while i <= #pending do
    local p = pending[i]
    if now - p.t > Core.KILL_WINDOW then
      table.remove(pending, i)
      local verdict, reason, sig = classify(p)
      if verdict == "kill" then
        S.kills = S.kills + 1
        S.xpGained = S.xpGained + p.amt
        logKill(p, sig)
      elseif reason == "quest" then
        S.excludedQuest = S.excludedQuest + p.amt
      else
        S.excludedOther = S.excludedOther + p.amt
      end
      if Core.onClassify then Core.onClassify(p.amt, verdict, reason) end
    else
      i = i + 1
    end
  end
  signals = prune(signals, now)
  marks = prune(marks, now)
end

function Core.pendingCount()
  return #pending
end

-- Settle everything that is still queued (used before saving a session).
function Core.flush(now)
  Core.update(now + Core.KILL_WINDOW + 0.01)
end

----------------------------------------------------------------------------------------------------
-- Readout
----------------------------------------------------------------------------------------------------

function Core.elapsed(now)
  if S.state == "running" then
    return S.activeSeconds + math.max(0, now - (S.startedAt or now))
  end
  return S.activeSeconds
end

-- Everything the UI shows, derived from the session. Pure function of state + now.
function Core.compute(now)
  local c = {
    state = S.state,
    kills = S.kills,
    xpGained = S.xpGained,
    elapsed = Core.elapsed(now),
    excludedQuest = S.excludedQuest,
    excludedOther = S.excludedOther,
    startNeeded = S.startNeeded,
    pending = #pending,
    archived = S.archived,
  }
  if S.state == "ready" or S.state == "running" then
    if Core.last then c.xpLeft = Core.last.max - Core.last.xp end
  else
    c.xpLeft = S.xpLeft
  end
  c.hidden = Core.stats.unreadable ~= nil and (S.state == "ready" or S.state == "running")
  c.noXP = (S.state == "ready") and Core.noXPReason() or nil
  if S.kills > 0 and c.elapsed >= 1 and S.xpGained > 0 then
    c.xpPerMin = S.xpGained / (c.elapsed / 60)
    c.xpPerKill = S.xpGained / S.kills
    if c.xpLeft then
      if c.xpLeft <= 0 then
        c.timeLeft, c.killsLeft = 0, 0
      else
        c.timeLeft = c.xpLeft / c.xpPerMin * 60
        c.killsLeft = math.ceil(c.xpLeft / c.xpPerKill)
      end
    end
  end
  return c
end

----------------------------------------------------------------------------------------------------
-- Session records (history / compare)
----------------------------------------------------------------------------------------------------

local function copyLog(log)
  local out = {}
  for i, e in ipairs(log or {}) do
    out[i] = { t = e.t, xp = e.xp, n = e.n, l = e.l }
  end
  return out
end

-- A self-contained snapshot of the session (also of a running one). nil while READY.
function Core.record(now)
  if S.state == "ready" then return nil end
  return {
    name = nil,
    date = S.startClock,
    char = S.char,
    level = S.level,
    zone = S.zone,
    duration = Core.elapsed(now),
    kills = S.kills,
    xp = S.xpGained,
    startNeeded = S.startNeeded,
    excludedQuest = S.excludedQuest,
    excludedOther = S.excludedOther,
    endState = S.state,
    log = copyLog(S.log),
  }
end

-- True when the session is finished, settled and not yet written to the history.
-- After a level-up DWD waits LEVELUP_GRACE so the XP of the killing blow is still logged.
function Core.readyToArchive(now)
  if S.archived or #pending > 0 then return false end
  if S.state == "stopped" then return true end
  if S.state == "levelup" then
    return not S.stopAt or not now or (now - S.stopAt) > Core.LEVELUP_GRACE
  end
  return false
end

function Core.markArchived()
  S.archived = true
end

----------------------------------------------------------------------------------------------------
-- Saved session (SavedVariables) and diagnostics
----------------------------------------------------------------------------------------------------

local EXPORT_KEYS = { "state", "level", "startXP", "startMax", "startNeeded", "activeSeconds", "kills",
  "xpGained", "xpLeft", "excludedQuest", "excludedOther", "gapSkips", "startClock" }

function Core.export(now)
  local t = {}
  for _, k in ipairs(EXPORT_KEYS) do t[k] = S[k] end
  t.zone, t.char, t.archived = S.zone, S.char, S.archived and true or nil
  t.log = copyLog(S.log)
  if S.state == "running" then
    t.state = "stopped"                       -- a running timer cannot continue across a logout
    t.activeSeconds = Core.elapsed(now)
    if Core.last then t.xpLeft = Core.last.max - Core.last.xp end
  end
  return t
end

function Core.import(t)
  if type(t) ~= "table" then return false end
  local st = t.state
  if st ~= "ready" and st ~= "stopped" and st ~= "levelup" then return false end
  local fresh = newSession()
  for _, k in ipairs(EXPORT_KEYS) do
    local v = t[k]
    if k ~= "state" and type(v) == "number" and not isSecret(v) then fresh[k] = v end
  end
  if type(t.zone) == "string" then fresh.zone = t.zone end
  if type(t.char) == "string" then fresh.char = t.char end
  if type(t.log) == "table" then
    for _, e in ipairs(t.log) do
      if type(e) == "table" and type(e.xp) == "number" and type(e.t) == "number" then
        fresh.log[#fresh.log + 1] = { t = e.t, xp = e.xp, n = type(e.n) == "string" and e.n or nil,
                                      l = type(e.l) == "number" and e.l or nil }
      end
    end
  end
  fresh.archived = t.archived == true
  fresh.state = st
  local lvl = Core.readLevel()
  if st == "stopped" and lvl and fresh.level and lvl ~= fresh.level then
    fresh.state, fresh.xpLeft = "levelup", 0
  end
  replaceSession(fresh)
  clearLists()
  return true
end

-- Raw facts for /dwd check
function Core.diag()
  local d = { stats = Core.stats, strict = Core.strict }
  d.xp, d.max, d.xpErr = Core.readXP()
  d.level = Core.readLevel()
  d.noXP = Core.noXPReason()
  d.rested, d.restedErr = readNumber(GetXPExhaustion)
  if d.restedErr == "invalid" then d.rested, d.restedErr = nil, nil end   -- nil = no rested XP
  d.session = S
  d.pending = #pending
  return d
end
