-- DWD: Ding When Done - SavedVariables (DWDDB): settings and the session history
local _, DWD = ...

local DB = {}
DWD.DB = DB

DB.VERSION = 4
DB.MAX_HISTORY = 50

DB.DEFAULTS = {
  locked = false,          -- window cannot be dragged
  shown = true,            -- window visible (X / /dwd)
  bgOpacity = 100,         -- background opacity in percent (30-100)
  strictKills = true,      -- kill = XP delta + kill message; false = every non-quest XP delta counts
  debug = false,           -- print how every XP delta was classified
  skin = "modern",         -- "modern" | "classic" (the Blizzard look)
  scale = 100,             -- window size in percent (70-150)
  fontScale = 100,         -- font size in percent (80-140)
  language = "auto",       -- "auto" | "enUS" | "deDE"
  sidebar = true,          -- Home: the column of this session
  showAll = false,         -- Settings: "Show all settings"
  simDuration = 60,        -- Plan a session: total minutes
  simEvery = 30,           -- minutes of play between breaks
  simBreak = 5,            -- minutes per break
  -- mini window layout
  miniHidden = {},         -- element name -> true when removed
  miniOrder = { "readout", "controls", "detail", "hint" },
  miniWidth = 400,
  miniCompact = false,
  numberSize = 26,
  -- XP bar under the mini window
  xpBar = false,
  xpSegments = 10,
  xpHeight = 8,
  xpWidth = 0,             -- 0 = as wide as the window
  xpGap = 2,
  xpColor = "purple",      -- purple | emerald | amber | blue | class
  xpRested = true,         -- show rested XP as a lighter part
  xpSession = true,        -- highlight the XP gained in this session
  -- visibility
  visibility = "always",   -- always | hideCombat | onlyCombat
  hideResting = false,
  fadeIdle = false,        -- fade out when the mouse is not over the window
  idleAlpha = 40,
  strata = "DIALOG",       -- LOW | MEDIUM | HIGH | DIALOG
  clamp = true,
  -- minimap button
  minimap = true,
  minimapAngle = 220,
  -- tour
  tourSeen = false,
}

local function copy(v)
  if type(v) ~= "table" then return v end
  local t = {}
  for k, x in pairs(v) do t[k] = copy(x) end
  return t
end
DB.copy = copy

function DB.ensure()
  if type(DWDDB) ~= "table" then DWDDB = {} end
  local db = DWDDB
  if type(db.settings) ~= "table" then db.settings = {} end
  for k, v in pairs(DB.DEFAULTS) do
    if db.settings[k] == nil or type(db.settings[k]) ~= type(v) then db.settings[k] = copy(v) end
  end
  if (tonumber(db.dbVersion) or 0) < 4 then
    -- 5.0.0: Start and Stop are one button; the numbers got bigger (only when you never changed them)
    local s, h = db.settings, db.settings.miniHidden
    if h.start and h.stop then h.button = true end
    h.start, h.stop = nil, nil
    if s.numberSize == 17 then s.numberSize = DB.DEFAULTS.numberSize end
    s.advancedCompare, s.expWidth, s.expExtraH = nil, nil, nil
  end
  -- the row order must hold every row exactly once
  local order, seen = {}, {}
  for _, r in ipairs(db.settings.miniOrder) do
    if not seen[r] and (r == "readout" or r == "controls" or r == "detail" or r == "hint") then
      seen[r] = true
      order[#order + 1] = r
    end
  end
  for _, r in ipairs(DB.DEFAULTS.miniOrder) do
    if not seen[r] then order[#order + 1] = r end
  end
  db.settings.miniOrder = order
  if type(db.history) ~= "table" then db.history = {} end
  if type(db.nextId) ~= "number" then db.nextId = 1 end
  local clean = {}
  for _, r in ipairs(db.history) do
    if type(r) == "table" and type(r.id) == "number" and type(r.xp) == "number"
        and type(r.duration) == "number" and type(r.kills) == "number" then
      if type(r.log) ~= "table" then r.log = {} end
      if type(r.name) ~= "string" then r.name = nil end
      clean[#clean + 1] = r
      if r.id >= db.nextId then db.nextId = r.id + 1 end
    end
  end
  db.history = clean
  db.dbVersion = DB.VERSION
  return db
end

function DB.settings()
  return DB.ensure().settings
end

function DB.history()
  if DWD.Demo and DWD.Demo.on then return DWD.Demo.history end
  return DB.ensure().history
end

-- demo mode never changes saved data
local function demoBlocked()
  if DWD.Demo and DWD.Demo.on then
    if DWD.UI then DWD.UI.say(DWD.L["Sample data: nothing is saved."]) end
    return true
  end
  return false
end

function DB.addRecord(rec)
  if demoBlocked() then return rec end
  local db = DB.ensure()
  rec.id = db.nextId
  db.nextId = db.nextId + 1
  table.insert(db.history, 1, rec)
  while #db.history > DB.MAX_HISTORY do table.remove(db.history) end
  return rec
end

function DB.findRecord(id)
  for i, r in ipairs(DB.history()) do
    if r.id == id then return r, i end
  end
  return nil
end

function DB.deleteRecord(id)
  if demoBlocked() then return false end
  local _, i = DB.findRecord(id)
  if i then table.remove(DB.ensure().history, i) return true end
  return false
end

function DB.renameRecord(id, name)
  if demoBlocked() then return false end
  local r = DB.findRecord(id)
  if r then r.name = name return true end
  return false
end

function DB.clearHistory()
  if demoBlocked() then return end
  DB.ensure().history = {}
end
