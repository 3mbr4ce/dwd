-- DWD: Ding When Done - the three tabs of the big window: History, Compare (+ advanced), Settings
local _, DWD = ...

local L = DWD.L
local Core, Stats, Style, DB, UI = DWD.Core, DWD.Stats, DWD.Style, DWD.DB, DWD.UI
local ui = UI.ui

----------------------------------------------------------------------------------------------------
-- Records: history + the live (not yet saved) session
----------------------------------------------------------------------------------------------------

UI.sel = { a = nil, b = nil }      -- record ids picked for Compare ("live" = current session)

function UI.liveRecord()
  if DWD.Demo and DWD.Demo.on then return DWD.Demo.live end
  local S = Core.S
  if S.state == "ready" or S.archived or (S.kills or 0) == 0 then return nil end
  local r = Core.record(GetTime())
  if not r then return nil end
  r.id = "live"
  r.live = true
  return r
end

function UI.getRecord(id)
  if id == nil then return nil end
  if id == "live" then return UI.liveRecord() end
  return (DB.findRecord(id))
end

-- live session first, then the history (newest first)
function UI.candidates()
  local out = {}
  local live = UI.liveRecord()
  if live then out[1] = live end
  for _, r in ipairs(DB.history()) do out[#out + 1] = r end
  return out
end

function UI.recordLabel(r)
  if not r then return L["(none)"] end
  if r.live then return L["Current session"] end
  if r.name then return string.format("#%d · %s", r.id, r.name) end
  return string.format("#%d · %s", r.id, UI.date(r.date))
end

function UI.setSlot(slot, id)
  local other = slot == "a" and "b" or "a"
  if id ~= nil and UI.sel[other] == id then UI.sel[other] = UI.sel[slot] end
  UI.sel[slot] = id
  UI.refreshPage()
end

-- a saved session replaced the live one: keep it picked
function UI.onRecordArchived(rec)
  for _, slot in ipairs({ "a", "b" }) do
    if UI.sel[slot] == "live" then UI.sel[slot] = rec.id end
  end
end

local function validateSelection()
  for _, slot in ipairs({ "a", "b" }) do
    if UI.sel[slot] ~= nil and not UI.getRecord(UI.sel[slot]) then UI.sel[slot] = nil end
  end
end

local function bestRecord()
  local best, bestRate
  for _, r in ipairs(DB.history()) do
    if r.kills > 0 then
      local rate = Stats.rates(r).xpPerMin
      if not bestRate or rate > bestRate then best, bestRate = r, rate end
    end
  end
  return best, bestRate
end

local function recordTooltip(r)
  local rt = Stats.rates(r)
  local lines = {
    UI.recordLabel(r),
    UI.date(r.date),
    string.format("%s · %s %s", r.char or "?", L["Level"], r.level and tostring(r.level) or "?"),
    r.zone or "",
    string.format(L["%s · %d kills · %s XP"], UI.duration(r.duration), r.kills, UI.int(r.xp)),
    string.format(L["%s XP/min · %s XP/kill"], UI.num(rt.xpPerMin), UI.num(rt.xpPerKill)),
  }
  if rt.ignored > 0 then lines[#lines + 1] = string.format(L["Ignored non-kill XP: %s"], UI.int(rt.ignored)) end
  if r.endState == "levelup" then lines[#lines + 1] = L["Ended with a level-up"] end
  return table.concat(lines, "\n")
end

-- "click again to confirm" for destructive buttons
local function armConfirm(btn, key, confirmKey, fn)
  btn:SetScript("OnClick", function(self)
    local now = GetTime()
    if self.armedAt and now - self.armedAt < 4 then
      self.armedAt = nil
      UI.lt(self, key)
      fn()
    else
      self.armedAt = now
      UI.lt(self, confirmKey)
      if C_Timer and C_Timer.After then
        C_Timer.After(4, function()
          if self.armedAt == now then self.armedAt = nil UI.lt(self, key) end
        end)
      end
    end
  end)
  btn:HookScript("OnHide", function(self)
    if self.armedAt then self.armedAt = nil UI.lt(self, key) end
  end)
end

----------------------------------------------------------------------------------------------------
-- HISTORY
----------------------------------------------------------------------------------------------------

local function buildHistory()
  local page = UI.newPage("history")
  local P = {}

  P.title = Style.text(page, 12, "amberText")
  P.title:SetPoint("TOPLEFT", page, "TOPLEFT", 10, -10)

  local cols = {
    { w = 28, key = "#" }, { w = 150, key = "Name" }, { w = 76, key = "Date" }, { w = 30, key = "Lvl" },
    { w = 50, key = "Time", justify = "RIGHT" }, { w = 40, key = "Kills", justify = "RIGHT" },
    { w = 56, key = "XP", justify = "RIGHT" }, { w = 52, key = "XP/min", justify = "RIGHT" },
  }
  P.list = UI.list(page, 40, 18, cols, {
    header = true,
    tooltip = recordTooltip,
    onClick = function(item)
      if IsShiftKeyDown and IsShiftKeyDown() and not item.live then UI.openRenamePopup(item) end
    end,
    onRowCreated = function(row)
      local function small(text, variant)
        local b = Style.button(row, 20, 16, text, variant)
        return b
      end
      row.del = small("x", "dangerHover")
      row.del:SetPoint("RIGHT", row, "RIGHT", -2, 0)
      row.del:SetTooltip("Delete this session")
      row.bBtn = small("B", "slate")
      row.bBtn:SetPoint("RIGHT", row.del, "LEFT", -6, 0)
      row.bBtn:SetTooltip("Compare as session B")
      row.aBtn = small("A", "slate")
      row.aBtn:SetPoint("RIGHT", row.bBtn, "LEFT", -2, 0)
      row.aBtn:SetTooltip("Compare as session A")
      row.edit = Style.button(row, 20, 16, "", "slate")
      row.edit.icon = row.edit:CreateTexture(nil, "OVERLAY")
      row.edit.icon:SetSize(12, 12)
      row.edit.icon:SetTexture("Interface\\Buttons\\UI-GuildButton-PublicNote-Up")
      row.edit.icon:SetPoint("CENTER")
      row.edit:SetPoint("RIGHT", row.aBtn, "LEFT", -6, 0)
      row.edit:SetTooltip("Rename this session")
      row.edit:SetScript("OnClick", function()
        if row.item and not row.item.live then UI.openRenamePopup(row.item) end
      end)
      row.aBtn:SetScript("OnClick", function()
        if row.item then UI.setSlot("a", UI.sel.a == row.item.id and nil or row.item.id) end
      end)
      row.bBtn:SetScript("OnClick", function()
        if row.item then UI.setSlot("b", UI.sel.b == row.item.id and nil or row.item.id) end
      end)
      row.del:SetScript("OnClick", function()
        if row.item and not row.item.live then
          DB.deleteRecord(row.item.id)
          validateSelection()
          UI.refreshPage()
        end
      end)
    end,
    render = function(row, r)
      local rt = Stats.rates(r)
      local c = row.cells
      c[1]:SetText(r.live and "*" or tostring(r.id))
      c[2]:SetText(r.live and L["Current session"] or (r.name or r.zone or "?"))
      c[3]:SetText(r.live and L["now"] or UI.date(r.date))
      c[4]:SetText(r.level and tostring(r.level) or "?")
      c[5]:SetText(UI.duration(r.duration))
      c[6]:SetText(tostring(r.kills))
      c[7]:SetText(UI.int(r.xp))
      c[8]:SetText(UI.num(rt.xpPerMin))
      local color = r.live and "emeraldTxt" or (P.bestId == r.id and "amberText" or "textPri")
      for _, fs in ipairs(c) do Style.setColor(fs, color) end
      row.aBtn:SetSelected(UI.sel.a == r.id)
      row.bBtn:SetSelected(UI.sel.b == r.id)
      if r.live then row.del:Hide() row.edit:Hide() else row.del:Show() row.edit:Show() end
    end,
  })
  P.list:SetPoint("TOPLEFT", page, "TOPLEFT", 8, -32)
  P.list:SetPoint("TOPRIGHT", page, "TOPRIGHT", -8, -32)

  P.best = Style.text(page, 11, "amberText")
  P.best:SetPoint("TOPLEFT", P.list, "BOTTOMLEFT", 2, -8)
  P.hint = UI.label(page, "Pencil: rename · A / B: add to Compare · x: delete · hover a row for details", 10, "textMuted")
  P.hint:SetPoint("TOPLEFT", P.best, "BOTTOMLEFT", 0, -4)

  P.clear = UI.button(page, 120, 20, "Clear history", "dangerHover")
  P.clear:SetPoint("TOPRIGHT", P.list, "BOTTOMRIGHT", 0, -8)
  armConfirm(P.clear, "Clear history", "Sure? Click again", function()
    DB.clearHistory()
    validateSelection()
    UI.say(L["History cleared."])
    UI.refreshPage()
  end)

  function P.refresh()
    validateSelection()
    local data = UI.candidates()
    local best, bestRate = bestRecord()
    P.bestId = best and best.id
    P.title:SetText(string.format(L["Last sessions (%d / %d)"], #DB.history(), DB.MAX_HISTORY))
    if best then
      P.best:SetText(string.format(L["Best: %s · %s XP/min"], UI.recordLabel(best), UI.num(bestRate)))
    else
      P.best:SetText("")
    end
    P.list:SetEmptyText(L["No sessions yet. Press START, kill mobs, press STOP: the session is saved here."])
    P.list:SetData(data, true)
  end

  -- the list grows with the window (resize grip)
  P.onResize = function(_, h)
    P.list:SetVisibleRows(math.floor((h - 32 - 48 - 18 - 4) / 18))
  end

  P.frame = page
  P.height = function() return UI.PAGE_H.history end
  UI.registerPage("history", P)
end

----------------------------------------------------------------------------------------------------
-- COMPARE
----------------------------------------------------------------------------------------------------

local MAIN_H = 360

-- rows of the comparison table: label (key or function), cell(side) -> text, diff -> text, colour
local function signedDuration(n)
  return UI.signed(n, UI.duration)
end

local function better(diff, higherIsBetter)
  if not diff or math.abs(diff) < 1e-9 then return "textSec" end
  if (diff > 0) == higherIsBetter then return "emeraldTxt" end
  return "redText"
end

local function pctText(a, b)
  if not a or not b or a == 0 then return "" end
  local p = (b - a) / a * 100
  return string.format(" (%s%%)", UI.signed(p))
end

local ROWS = {
  { key = "Session", cell = function(r) return UI.recordLabel(r) end },
  { key = "Character", cell = function(r)
      return string.format("%s · %s", r.char or "?", r.level and ("L" .. r.level) or "?") end },
  { key = "Zone", cell = function(r) return r.zone or "?" end },
  { key = "Duration", cell = function(r, rt) return UI.duration(r.duration) end,
    diff = function(c, A, B) return signedDuration(B.duration - A.duration), "textSec" end },
  { key = "Mob kills", cell = function(r) return UI.int(r.kills) end,
    diff = function(c, A, B) return UI.signed(B.kills - A.kills, UI.int), "textSec" end },
  { key = "XP from kills", cell = function(r) return UI.int(r.xp) end,
    diff = function(c, A, B) return UI.signed(B.xp - A.xp, UI.int), "textSec" end },
  { key = "XP per minute", strong = true, cell = function(r, rt) return UI.num(rt.xpPerMin) end,
    diff = function(c, A, B)
      local d = c.b.xpPerMin - c.a.xpPerMin
      return UI.signed(d) .. pctText(c.a.xpPerMin, c.b.xpPerMin), better(d, true)
    end },
  { key = "XP per hour", cell = function(r, rt) return UI.int(rt.xpPerHour) end,
    diff = function(c) local d = c.b.xpPerHour - c.a.xpPerHour return UI.signed(d, UI.int), better(d, true) end },
  { key = "XP per kill", cell = function(r, rt) return UI.num(rt.xpPerKill) end,
    diff = function(c)
      if not c.a.xpPerKill or not c.b.xpPerKill then return "--", "textSec" end
      local d = c.b.xpPerKill - c.a.xpPerKill
      return UI.signed(d) .. pctText(c.a.xpPerKill, c.b.xpPerKill), better(d, true)
    end },
  { key = "Kills per minute", cell = function(r, rt) return UI.num(rt.killsPerMin) end,
    diff = function(c) local d = c.b.killsPerMin - c.a.killsPerMin return UI.signed(d), better(d, true) end },
  { key = "Seconds per kill", cell = function(r, rt) return UI.num(rt.secPerKill) end,
    diff = function(c)
      if not c.a.secPerKill or not c.b.secPerKill then return "--", "textSec" end
      local d = c.b.secPerKill - c.a.secPerKill
      return UI.signed(d), better(d, false)
    end },
  { key = "Ignored XP (quests, other)", cell = function(r, rt) return UI.int(rt.ignored) end },
  { label = function(A, B) return string.format(L["XP in %s (A's time)"], UI.duration(A.duration)) end,
    cell = function(r, rt, side, c, A, B) return UI.int(side == "a" and A.xp or c.bAtA) end,
    diff = function(c, A, B) local d = c.bAtA - A.xp return UI.signed(d, UI.int), better(d, true) end },
  { label = function(A, B) return string.format(L["XP in %s (B's time)"], UI.duration(B.duration)) end,
    cell = function(r, rt, side, c, A, B) return UI.int(side == "b" and B.xp or c.aAtB) end,
    diff = function(c, A, B) local d = B.xp - c.aAtB return UI.signed(d, UI.int), better(d, true) end },
  { key = "Time for 1,000 XP", cell = function(r, rt)
      return rt.xpPerMin > 0 and UI.duration(1000 / rt.xpPerMin * 60) or "--" end,
    diff = function(c)
      if c.a.xpPerMin <= 0 or c.b.xpPerMin <= 0 then return "--", "textSec" end
      local d = 60000 / c.b.xpPerMin - 60000 / c.a.xpPerMin
      return signedDuration(d), better(d, false)
    end },
}

-- Advanced details window (right of DWD): kill log / mobs / details for A or B, tall list
local function buildSide(P)
  local side = ui.side
  P.side = side
  P.advView, P.advSide = "log", "a"

  local inner = CreateFrame("Frame", nil, side)
  P.sideInner = inner
  local function placeInner()
    local pad = UI.inset()
    inner:ClearAllPoints()
    inner:SetPoint("TOPLEFT", side, "TOPLEFT", pad, -pad)
    inner:SetPoint("BOTTOMRIGHT", side, "BOTTOMRIGHT", -pad, pad)
  end
  placeInner()
  Style.onSkinChanged(placeInner)

  local head = Style.panel("Frame", nil, inner, "header")
  head:SetPoint("TOPLEFT", inner, "TOPLEFT", 0, 0)
  head:SetPoint("TOPRIGHT", inner, "TOPRIGHT", 0, 0)
  head:SetHeight(30)
  P.sideTitle = UI.label(head, "In-depth", 13, "amberText")
  P.sideTitle:SetPoint("LEFT", head, "LEFT", 10, 0)
  P.sideBar = UI.tabBar(head, { { text = "A", value = "a" }, { text = "B", value = "b" } }, 24, 20,
    function(v) P.advSide = v P.refreshSide() end)
  P.sideBar:SetPoint("TOPRIGHT", head, "TOPRIGHT", -8, -5)
  P.sideBar:SetWidth(56)
  P.sideBar:Select("a")

  P.viewBar = UI.tabBar(inner, {
    { key = "Kill log", value = "log" }, { key = "Mobs", value = "mobs" }, { key = "Details", value = "details" },
  }, 96, 20, function(v) P.advView = v P.refreshSide() end)
  P.viewBar:SetPoint("TOPLEFT", head, "BOTTOMLEFT", 6, -6)
  P.viewBar:Select("log")

  P.sideNote = Style.text(inner, 10.5, "textPri")
  P.sideNote:SetPoint("TOPLEFT", P.viewBar, "BOTTOMLEFT", 2, -8)
  P.sideNote:SetPoint("RIGHT", inner, "RIGHT", -8, 0)
  P.sideNote:SetJustifyH("LEFT")
  if P.sideNote.SetWordWrap then P.sideNote:SetWordWrap(false) end

  local logCols = {
    { w = 30, key = "#" }, { w = 48, key = "Time" }, { w = 132, key = "Mob" },
    { w = 44, key = "XP", justify = "RIGHT" }, { w = 54, key = "Total", justify = "RIGHT" },
  }
  P.logCols = logCols
  P.advList = UI.list(inner, 40, 17, logCols, { header = true, arrowsBelow = true, render = function(row, item)
    row.cells[1]:SetWidth(item.wide and 240 or logCols[1].w - 4)
    for i, fs in ipairs(row.cells) do
      fs:SetText(item[i] or "")
      Style.setColor(fs, item.color and item.color[i] or "textPri")
    end
  end })
  P.advList:SetPoint("TOPLEFT", inner, "TOPLEFT", 6, -86)
  P.advList:SetPoint("TOPRIGHT", inner, "TOPRIGHT", -6, -86)

  side.onLayout = function(height)
    local pad = UI.inset()
    local avail = height - 2 * pad - 86 - 30
    P.advList:SetVisibleRows(math.floor((avail - 17 - 4) / 17))
  end

  function P.refreshSide()
    local r = UI.getRecord(UI.sel[P.advSide])
    P.sideBar:Select(P.advSide)
    P.viewBar:Select(P.advView)
    local data = {}
    local unknown = L["Unknown mob"]
    local cols = P.advList.headerRow.cells
    if P.advView == "log" then
      UI.lt(cols[1], "#") UI.lt(cols[2], "Time") UI.lt(cols[3], "Mob") UI.lt(cols[4], "XP") UI.lt(cols[5], "Total")
      local sum = 0
      for i, e in ipairs(r and r.log or {}) do
        sum = sum + e.xp
        local name = e.n or unknown
        if e.l then name = string.format("%s (%d)", name, e.l) end
        data[#data + 1] = { tostring(i), UI.duration(e.t), name, UI.int(e.xp), UI.int(sum),
                            color = { "textMuted", "textSec", e.n and "textPri" or "textMuted", "emeraldTxt", "textSec" } }
      end
    elseif P.advView == "mobs" then
      UI.lt(cols[1], "Kills") UI.lt(cols[2], "XP") UI.lt(cols[3], "Mob") UI.lt(cols[4], "avg") UI.lt(cols[5], "Share")
      for _, m in ipairs(r and Stats.mobs(r, unknown) or {}) do
        local name = m.lvl and string.format("%s (%d)", m.name, m.lvl) or m.name
        data[#data + 1] = { tostring(m.kills), UI.int(m.xp), name, UI.num(m.avg), UI.num(m.share) .. "%",
                            color = { "textSec", "emeraldTxt", "textPri", "textSec", "amberText" } }
      end
    else
      for i = 1, 5 do UI.plain(cols[i], "") end
      if r then
        local d, rt = Stats.deep(r), Stats.rates(r)
        local function add(key, value, color)
          data[#data + 1] = { L[key], "", "", "", value, wide = true, color = { "textSec", nil, nil, nil, color or "textPri" } }
        end
        add("Kills in the log", UI.int(d.n))
        add("XP per kill: lowest", UI.num(d.minXP))
        add("XP per kill: average", UI.num(d.avgXP or rt.xpPerKill))
        add("XP per kill: median", UI.num(d.medianXP))
        add("XP per kill: highest", UI.num(d.maxXP))
        add("First kill after", d.firstKill and UI.duration(d.firstKill) or "--")
        add("Average time between kills", d.avgGap and UI.duration(d.avgGap) or "--")
        add("Longest time without a kill", d.longestGap and UI.duration(d.longestGap) or "--")
        add("XP/min first half", UI.num(d.firstHalfPerMin))
        add("XP/min second half", UI.num(d.secondHalfPerMin))
        if d.firstHalfPerMin and d.firstHalfPerMin > 0 and d.secondHalfPerMin then
          local t = (d.secondHalfPerMin - d.firstHalfPerMin) / d.firstHalfPerMin * 100
          add("Trend (second vs first half)", UI.signed(t) .. "%", t >= 0 and "emeraldTxt" or "redText")
        end
        add("XP per minute", UI.num(rt.xpPerMin))
        add("XP per hour", UI.int(rt.xpPerHour))
        add("Kills per minute", UI.num(rt.killsPerMin))
        if r.startNeeded then add("XP needed at START", UI.int(r.startNeeded)) end
        if rt.levelTime then add("Time for that level at this pace", UI.duration(rt.levelTime)) end
      end
    end
    P.advList:SetEmptyText(r and L["No kill log for this session (recorded before v0.2)."]
      or L["Pick a session as A or B."])
    P.advList:SetData(data, true)
    if r then
      UI.plain(P.sideNote, string.format("%s: %s", P.advSide == "a" and "A" or "B", UI.recordLabel(r)))
    else
      UI.lt(P.sideNote, "Pick a session as A or B.")
    end
  end
end

-- simulator below the comparison table (advanced comparison only)
local function buildSimulator(page, P, top)
  local sim = CreateFrame("Frame", nil, page)
  sim:SetPoint("TOPLEFT", page, "TOPLEFT", 0, top)
  sim:SetPoint("TOPRIGHT", page, "TOPRIGHT", 0, top)
  sim:SetHeight(UI.SIM_H)
  P.sim = sim

  local line = sim:CreateTexture(nil, "BORDER")
  line:SetHeight(1)
  line:SetPoint("TOPLEFT", sim, "TOPLEFT", 8, 0)
  line:SetPoint("TOPRIGHT", sim, "TOPRIGHT", -8, 0)
  local function skinLine()
    local c = Style.isClassic() and { 0.5, 0.42, 0.24 } or Style.PALETTE.borderMid
    line:SetColorTexture(c[1], c[2], c[3], 0.9)
  end
  skinLine()
  Style.onSkinChanged(skinLine)

  P.simTitle = UI.label(sim, "Simulator", 12, "amberText")
  P.simTitle:SetPoint("TOPLEFT", sim, "TOPLEFT", 10, -8)
  P.simSub = UI.label(sim, "Same plan, at the pace of A and B.", 10, "textMuted")
  P.simSub:SetPoint("LEFT", P.simTitle, "RIGHT", 8, 0)

  local function minutes(v)
    if v >= 60 then return string.format("%d:%02d h", math.floor(v / 60), v % 60) end
    return string.format(L["%d min"], v)
  end
  local function onSim(field)
    return function(v) DB.settings()[field] = v P.refreshSim() end
  end
  P.sDur = UI.slider(sim, 270, "Session length", 5, 480, 5, minutes, onSim("simDuration"))
  P.sDur:SetPoint("TOPLEFT", sim, "TOPLEFT", 10, -30)
  P.sEvery = UI.slider(sim, 270, "Play time between breaks", 0, 120, 5, function(v)
    return v == 0 and L["no breaks"] or minutes(v) end, onSim("simEvery"))
  P.sEvery:SetPoint("TOPLEFT", P.sDur, "BOTTOMLEFT", 0, -10)
  P.sBreak = UI.slider(sim, 270, "Break length", 0, 30, 1, function(v)
    return v == 0 and L["no breaks"] or minutes(v) end, onSim("simBreak"))
  P.sBreak:SetPoint("TOPLEFT", P.sEvery, "BOTTOMLEFT", 0, -10)

  local SIM_ROWS = {
    { key = "Active play", f = function(s) return UI.duration(s.active) end },
    { key = "Breaks", f = function(s) return UI.duration(s.breakTime) end },
    { key = "Projected XP", f = function(s) return UI.int(s.xp) end, v = function(s) return s.xp end },
    { key = "Projected kills", f = function(s) return UI.int(s.kills) end },
    { key = "XP per hour (with breaks)", f = function(s) return UI.int(s.xpPerHour) end },
    { key = "XP lost to breaks", f = function(s) return UI.int(s.lostXP) end },
    { key = "Ding after (with breaks)", f = function(s) return s.dingAt and UI.duration(s.dingAt) or "--" end },
  }
  local x0 = 300
  P.simRows = {}
  local y = -28
  local hA = Style.text(sim, 10, "textMuted")
  hA:SetPoint("TOPLEFT", sim, "TOPLEFT", x0 + 150, y)
  hA:SetWidth(70) hA:SetJustifyH("RIGHT") hA:SetText("A")
  local hB = Style.text(sim, 10, "textMuted")
  hB:SetPoint("TOPLEFT", sim, "TOPLEFT", x0 + 224, y)
  hB:SetWidth(70) hB:SetJustifyH("RIGHT") hB:SetText("B")
  y = y - 16
  for i, spec in ipairs(SIM_ROWS) do
    local lab = UI.label(sim, spec.key, 10.5, "textSec")
    lab:SetPoint("TOPLEFT", sim, "TOPLEFT", x0, y)
    lab:SetWidth(150)
    if lab.SetWordWrap then lab:SetWordWrap(false) end
    local a = Style.text(sim, 10.5, "textPri")
    a:SetPoint("TOPLEFT", sim, "TOPLEFT", x0 + 150, y)
    a:SetWidth(70) a:SetJustifyH("RIGHT")
    local b = Style.text(sim, 10.5, "textPri")
    b:SetPoint("TOPLEFT", sim, "TOPLEFT", x0 + 224, y)
    b:SetWidth(70) b:SetJustifyH("RIGHT")
    P.simRows[i] = { spec = spec, a = a, b = b }
    y = y - 16
  end
  P.simVerdict = Style.text(sim, 11.5, "emeraldTxt")
  P.simVerdict:SetPoint("TOPLEFT", sim, "TOPLEFT", x0, y - 6)
  P.simVerdict:SetWidth(296)
  P.simVerdict:SetJustifyH("LEFT")

  local st = DB.settings()
  P.sDur:SetValueQuiet(st.simDuration)
  P.sEvery:SetValueQuiet(st.simEvery)
  P.sBreak:SetValueQuiet(st.simBreak)

  function P.refreshSim()
    local s = DB.settings()
    local A, B = UI.getRecord(UI.sel.a), UI.getRecord(UI.sel.b)
    local total, every, pause = s.simDuration * 60, s.simEvery * 60, s.simBreak * 60
    local sa = A and Stats.simulate(A, total, every, pause)
    local sb = B and Stats.simulate(B, total, every, pause)
    for _, row in ipairs(P.simRows) do
      row.a:SetText(sa and row.spec.f(sa) or "--")
      row.b:SetText(sb and row.spec.f(sb) or "--")
      local ca, cb = "textPri", "textPri"
      if row.spec.v and sa and sb then
        local va, vb = row.spec.v(sa), row.spec.v(sb)
        if va > vb then ca = "emeraldTxt" elseif vb > va then cb = "emeraldTxt" end
      end
      Style.setColor(row.a, ca)
      Style.setColor(row.b, cb)
    end
    if sa and sb then
      local d = sb.xp - sa.xp
      if math.abs(d) < 1 then
        P.simVerdict:SetText(L["Same XP with this plan."])
        Style.setColor(P.simVerdict, "textSec")
      else
        P.simVerdict:SetText(string.format(L["%s makes %s XP more with this plan."], d > 0 and "B" or "A",
          UI.int(math.abs(d))))
        Style.setColor(P.simVerdict, "emeraldTxt")
      end
    elseif sa or sb then
      local one = sa or sb
      P.simVerdict:SetText(string.format(L["%s XP in %s with these breaks."], UI.int(one.xp), UI.duration(total)))
      Style.setColor(P.simVerdict, "textSec")
    else
      P.simVerdict:SetText(L["Pick a session to simulate."])
      Style.setColor(P.simVerdict, "textMuted")
    end
  end
end

local function buildCompare()
  local page = UI.newPage("compare")
  local P = {}

  -- slot pickers: A [<] label [>]   B [<] label [>]   [Reset]
  local function slotPicker(slot, x)
    local tag = Style.text(page, 13, "amberText")
    tag:SetPoint("TOPLEFT", page, "TOPLEFT", x, -12)
    tag:SetText(slot == "a" and "A" or "B")
    local prev = Style.button(page, 18, 18, "<", "slate")
    prev:SetPoint("LEFT", tag, "LEFT", 14, 0)
    local text = Style.text(page, 11, "textPri")
    text:SetPoint("LEFT", prev, "RIGHT", 4, 0)
    text:SetWidth(168)
    text:SetJustifyH("CENTER")
    if text.SetWordWrap then text:SetWordWrap(false) end
    local nxt = Style.button(page, 18, 18, ">", "slate")
    nxt:SetPoint("LEFT", text, "RIGHT", 4, 0)
    local function step(dir)
      local list = UI.candidates()
      if #list == 0 then return end
      local cur = 0
      for i, r in ipairs(list) do if r.id == UI.sel[slot] then cur = i end end
      local other = UI.sel[slot == "a" and "b" or "a"]
      local idx = cur
      for _ = 1, #list do
        idx = idx + dir
        if idx < 1 then idx = #list elseif idx > #list then idx = 1 end
        if list[idx].id ~= other or #list == 1 then break end
      end
      UI.setSlot(slot, list[idx].id)
    end
    prev:SetScript("OnClick", function() step(1) end)   -- older
    nxt:SetScript("OnClick", function() step(-1) end)   -- newer
    prev:SetTooltip("Older session")
    nxt:SetTooltip("Newer session")
    P[slot .. "Text"] = text
    P[slot .. "Prev"], P[slot .. "Next"] = prev, nxt
  end
  slotPicker("a", 8)
  slotPicker("b", 252)

  P.reset = UI.button(page, 92, 20, "Reset", "slate")
  P.reset:SetPoint("TOPRIGHT", page, "TOPRIGHT", -8, -10)
  P.reset:SetScript("OnClick", function() UI.sel.a, UI.sel.b = nil, nil UI.refreshPage() end)
  P.reset:SetTooltip("Clear both sessions and compare anew")

  -- table: column cards (background) + a text layer above them, so every value stays readable
  local X_LABEL, X_A, X_B, X_D = 8, 186, 326, 466
  local COL_W = 136
  local TOP = -38
  local ROW_H = 16
  local tableH = 18 + #ROWS * ROW_H + 6

  P.cardA = Style.panel("Frame", nil, page, "card")
  P.cardA:SetPoint("TOPLEFT", page, "TOPLEFT", X_A - 4, TOP + 2)
  P.cardA:SetSize(COL_W + 4, tableH)
  P.cardB = Style.panel("Frame", nil, page, "card")
  P.cardB:SetPoint("TOPLEFT", page, "TOPLEFT", X_B - 4, TOP + 2)
  P.cardB:SetSize(COL_W + 4, tableH)
  P.tableArea = CreateFrame("Frame", nil, page)        -- only used as a tour target
  P.tableArea:SetPoint("TOPLEFT", page, "TOPLEFT", 4, TOP + 4)
  P.tableArea:SetSize(600, tableH + 2)
  local textLayer = CreateFrame("Frame", nil, page)
  textLayer:SetAllPoints(page)
  textLayer:SetFrameLevel(P.cardA:GetFrameLevel() + 5)
  P.tableFrame = textLayer

  local function cell(x, y, w, justify, color, size)
    local fs = Style.text(textLayer, size or 10.5, color or "textPri")
    fs:SetPoint("TOPLEFT", page, "TOPLEFT", x, y)
    fs:SetWidth(w)
    fs:SetJustifyH(justify or "LEFT")
    if fs.SetWordWrap then fs:SetWordWrap(false) end
    return fs
  end
  P.headA = cell(X_A, TOP - 2, COL_W - 6, "RIGHT", "amberText", 11)
  P.headB = cell(X_B, TOP - 2, COL_W - 6, "RIGHT", "amberText", 11)
  P.headD = cell(X_D, TOP - 2, 134, "RIGHT", "textMuted", 10.5)
  UI.lt(P.headD, "Difference (B - A)")

  P.rows = {}
  for i, spec in ipairs(ROWS) do
    local y = TOP - 18 - (i - 1) * ROW_H
    local r = {
      spec = spec,
      label = cell(X_LABEL, y, 176, "LEFT", "textSec"),
      a = cell(X_A, y, COL_W - 6, "RIGHT", "textPri"),
      b = cell(X_B, y, COL_W - 6, "RIGHT", "textPri"),
      d = cell(X_D, y, 134, "RIGHT", "textSec"),
    }
    if spec.key then UI.lt(r.label, spec.key) end
    if spec.strong then
      r.a.dwdSize, r.b.dwdSize, r.d.dwdSize = 12, 12, 11
      Style.applyText(r.a) Style.applyText(r.b) Style.applyText(r.d)
    end
    P.rows[i] = r
  end

  local vy = TOP - tableH - 6
  P.verdict = cell(X_LABEL, vy, 592, "LEFT", "emeraldTxt", 14)
  P.verdict2 = cell(X_LABEL, vy - 20, 592, "LEFT", "textPri", 11)
  P.verdict3 = cell(X_LABEL, vy - 36, 592, "LEFT", "textMuted", 10.5)

  buildSimulator(page, P, -MAIN_H)
  buildSide(P)

  local function clearTable()
    for _, r in ipairs(P.rows) do
      r.a:SetText("") r.b:SetText("") r.d:SetText("")
      if r.spec.label then r.label:SetText("") end
    end
  end

  function P.refresh()
    validateSelection()
    local A, B = UI.getRecord(UI.sel.a), UI.getRecord(UI.sel.b)
    P.aText:SetText(A and UI.recordLabel(A) or L["pick a session"])
    P.bText:SetText(B and UI.recordLabel(B) or L["pick a session"])
    Style.setColor(P.aText, A and "textPri" or "textMuted")
    Style.setColor(P.bText, B and "textPri" or "textMuted")
    P.headA:SetText(L["Session A"])
    P.headB:SetText(L["Session B"])

    if not (A and B) then
      clearTable()
      for _, r in ipairs(P.rows) do
        if not r.spec.label then
          if A then r.a:SetText(r.spec.cell(A, Stats.rates(A), "a", nil, A, A) or "") end
          if B then r.b:SetText(r.spec.cell(B, Stats.rates(B), "b", nil, B, B) or "") end
        end
        Style.setColor(r.a, "textPri")
        Style.setColor(r.b, "textPri")
      end
      Style.setHighlight(P.cardA, nil)
      Style.setHighlight(P.cardB, nil)
      P.verdict:SetText(L["Pick two sessions"])
      Style.setColor(P.verdict, "amberText")
      P.verdict2:SetText(L["Use A / B in the History tab, or the arrows above."])
      P.verdict3:SetText(L["Sessions are compared by XP per minute, so different lengths are fair."])
    else
      local c = Stats.compare(A, B)
      for _, r in ipairs(P.rows) do
        local s = r.spec
        if s.label then r.label:SetText(s.label(A, B)) end
        r.a:SetText(s.cell(A, c.a, "a", c, A, B) or "")
        r.b:SetText(s.cell(B, c.b, "b", c, A, B) or "")
        if s.diff then
          local t, col = s.diff(c, A, B)
          r.d:SetText(t or "")
          Style.setColor(r.d, col or "textSec")
        else
          r.d:SetText("")
        end
        Style.setColor(r.a, (s.strong and c.winner == "a") and "emeraldTxt" or "textPri")
        Style.setColor(r.b, (s.strong and c.winner == "b") and "emeraldTxt" or "textPri")
      end
      Style.setHighlight(P.cardA, c.winner == "a" and "borderWin" or nil, c.winner == "a" and "bgWin" or nil)
      Style.setHighlight(P.cardB, c.winner == "b" and "borderWin" or nil, c.winner == "b" and "bgWin" or nil)
      if c.winner == "tie" then
        P.verdict:SetText(L["Both sessions are equally profitable"])
        Style.setColor(P.verdict, "amberText")
        P.verdict2:SetText(string.format(L["Difference below %s%% XP per minute."], UI.num(0.5)))
        P.verdict3:SetText("")
      else
        local wName = c.winner == "a" and "A" or "B"
        local W, Lr = c.winner == "a" and c.a or c.b, c.winner == "a" and c.b or c.a
        P.verdict:SetText(string.format(L["Session %s is more profitable"], wName))
        Style.setColor(P.verdict, "emeraldTxt")
        P.verdict2:SetText(string.format(L["+%s%% XP per minute (%s XP/min, %s XP/hour)"], UI.num(c.percent),
          UI.signed(W.xpPerMin - Lr.xpPerMin), UI.signed((W.xpPerMin - Lr.xpPerMin) * 60, UI.int)))
        local T = math.max(A.duration, B.duration)
        P.verdict3:SetText(string.format(L["In %s session %s makes %s XP more than the other one."],
          UI.duration(T), wName, UI.int((W.xpPerMin - Lr.xpPerMin) * T / 60)))
      end
    end

    if DB.settings().advancedCompare then
      P.sim:Show()
      P.refreshSim()
      P.refreshSide()
    else
      P.sim:Hide()
    end
  end

  P.frame = page
  P.height = function()
    return MAIN_H + (DB.settings().advancedCompare and UI.SIM_H or 0)
  end
  UI.registerPage("compare", P)
end

----------------------------------------------------------------------------------------------------
-- SETTINGS
----------------------------------------------------------------------------------------------------

function UI.applyAppearance()
  local s = DB.settings()
  Style.setSkin(s.skin)
  Style.applyBackgroundOpacity(s.bgOpacity)
  Style.setFontScale((s.fontScale or 100) / 100)
  UI.applyScale()
  DWD.Mini.applyAll()
  if DWD.Extras then DWD.Extras.applyAll() end
end

UI.ABOUT_TEXT = "Hey, I'm 3mbr4ce. Right now I spend most of my time in WoW Forever. I'm a pretty casual player, "
  .. "but I know the game, my class and addons really well.\n\n"
  .. "DWD started with one question while grinding: how long until the next ding? It shows the time and kills left "
  .. "to your next level, and names, saves and compares your grind sessions, so you can see which spot really pays off.\n\n"
  .. "I build my addons for the way I play (DSD for world PvP, DWD for grinding, AWA for mining and herbalism) "
  .. "and figured some of you might enjoy them too. Everything is free to use. If DWD makes your grinding a little "
  .. "more fun, feel free to buy me a coffee (link on my Linktree). No obligation at all, I'm glad you're here either way."

UI.LINKS = {
  { "Linktree", "https://linktr.ee/3mbr4ce" },
  { "YouTube", "https://www.youtube.com/@3mbr4ce" },
  { "DSD (GitHub)", "https://github.com/3mbr4ce/dsd" },
  { "DWD (GitHub)", "https://github.com/3mbr4ce/dwd" },
  { "AWA (GitHub)", "https://github.com/3mbr4ce/AWA" },
}

-- read-only text field: the URL can be selected and copied with Ctrl+C
local function linkBox(parent, url)
  local eb = Style.panel("EditBox", nil, parent, "track")
  eb.noOpacity = true
  Style.applyPanel(eb)
  eb:SetHeight(18)
  eb:SetAutoFocus(false)
  eb:SetTextInsets(6, 6, 0, 0)
  eb:SetFont(STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF", 11, "")
  eb:SetTextColor(0.5, 0.8, 1, 1)
  eb:SetText(url)
  eb:SetScript("OnTextChanged", function(self, user) if user then self:SetText(url) self:HighlightText() end end)
  eb:SetScript("OnEditFocusGained", function(self) self:HighlightText() end)
  eb:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
  eb:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
  return eb
end

local function buildSettings()
  local page = UI.newPage("settings")
  local P = { sub = "appearance", subs = {} }

  local function sel(v) P.sub = v P.refresh() end
  P.subBar1 = UI.tabBar(page, {
    { key = "Appearance", value = "appearance" }, { key = "Layout", value = "layout" },
    { key = "XP bar", value = "xpbar" }, { key = "Visibility", value = "visibility" },
  }, 144, 20, sel)
  P.subBar1:SetPoint("TOPLEFT", page, "TOPLEFT", 8, -8)
  P.subBar2 = UI.tabBar(page, {
    { key = "Language", value = "language" }, { key = "Comparison", value = "comparison" },
    { key = "General", value = "general" }, { key = "About", value = "about" },
  }, 144, 20, sel)
  P.subBar2:SetPoint("TOPLEFT", P.subBar1, "BOTTOMLEFT", 0, -4)

  local function subPage(name)
    local f = Style.panel("Frame", nil, page, "card")
    f:SetPoint("TOPLEFT", page, "TOPLEFT", 8, -58)
    f:SetPoint("BOTTOMRIGHT", page, "BOTTOMRIGHT", -8, 8)
    f:Hide()
    P.subs[name] = f
    return f
  end
  local function desc(parent, key, width)
    local fs = UI.label(parent, key, 10, "textMuted")
    fs:SetWidth(width or 560)
    if fs.SetWordWrap then fs:SetWordWrap(true) end
    return fs
  end
  local function caption(parent, key)
    return UI.label(parent, key, 11, "amberText")
  end
  local pct = function(v) return v .. "%" end
  local px = function(v) return v .. " px" end

  -- Appearance -----------------------------------------------------------------------------------
  local ap = subPage("appearance")
  local styleCap = caption(ap, "Style")
  styleCap:SetPoint("TOPLEFT", ap, "TOPLEFT", 12, -12)
  P.skinBar = UI.tabBar(ap, {
    { key = "Modern", value = "modern" }, { key = "Blizzard", value = "classic" },
  }, 130, 22, function(v)
    DB.settings().skin = v
    UI.applyAppearance()
    UI.refreshAll()
  end)
  P.skinBar:SetPoint("TOPLEFT", styleCap, "BOTTOMLEFT", 0, -6)
  local skinDesc = desc(ap, "Modern: flat dark look. Blizzard: dialog border, tinted background, red buttons and gold text like the classic UI.")
  skinDesc:SetPoint("TOPLEFT", P.skinBar, "BOTTOMLEFT", 0, -6)

  P.sOpacity = UI.slider(ap, 260, "Background opacity", 30, 100, 5, pct, function(v)
    DB.settings().bgOpacity = v
    Style.applyBackgroundOpacity(v)
  end)
  P.sOpacity:SetPoint("TOPLEFT", ap, "TOPLEFT", 12, -100)
  P.sScale = UI.slider(ap, 260, "Window size", 70, 150, 5, pct, function(v)
    DB.settings().scale = v
    UI.applyScale()
  end)
  P.sScale:SetPoint("TOPLEFT", P.sOpacity, "BOTTOMLEFT", 0, -10)
  P.sFont = UI.slider(ap, 260, "Font size", 80, 140, 5, pct, function(v)
    DB.settings().fontScale = v
    Style.setFontScale(v / 100)
  end)
  P.sFont:SetPoint("TOPLEFT", P.sScale, "BOTTOMLEFT", 0, -10)
  P.resetLook = UI.button(ap, 160, 20, "Reset appearance", "slate")
  P.resetLook:SetPoint("TOPLEFT", P.sFont, "BOTTOMLEFT", 0, -14)
  P.resetLook:SetScript("OnClick", function()
    local s = DB.settings()
    for _, k in ipairs({ "skin", "bgOpacity", "scale", "fontScale" }) do s[k] = DB.DEFAULTS[k] end
    UI.applyAppearance()
    UI.refreshAll()
  end)
  local lookTip = desc(ap, "Tip: the Layout tab removes or moves parts of the small window, Visibility hides DWD in combat or fades it out.", 260)
  lookTip:SetPoint("TOPLEFT", ap, "TOPLEFT", 300, -100)

  -- Layout (live mini window editor) -------------------------------------------------------------
  local lp = subPage("layout")
  local layHint = desc(lp, "This is your small DWD window, live. Click any part to remove it (or bring it back). Drag the = grip to move a row. With icon, title, /dwd and lock removed the title bar disappears.")
  layHint:SetPoint("TOPLEFT", lp, "TOPLEFT", 12, -8)
  local template = BackdropTemplateMixin and "BackdropTemplate" or nil
  P.previewRoot = Style.panel("Frame", nil, lp, "app", template)
  P.previewRoot:SetPoint("TOPLEFT", lp, "TOPLEFT", 34, -40)
  P.preview = DWD.Mini.build(P.previewRoot, { preview = true })
  P.preview.close:SetActiveEnabled(true)
  P.preview.expand:SetActiveEnabled(true)

  P.sMiniW = UI.slider(lp, 250, "Small window width", 300, 520, 10, px, function(v)
    DB.settings().miniWidth = v
    DWD.Mini.applyAll()
  end)
  P.sMiniW:SetPoint("TOPLEFT", P.previewRoot, "BOTTOMLEFT", -22, -12)
  P.sNum = UI.slider(lp, 250, "Number size", 12, 26, 1, function(v) return v .. " pt" end, function(v)
    DB.settings().numberSize = v
    DWD.Mini.applyAll()
  end)
  P.sNum:SetPoint("LEFT", P.sMiniW, "RIGHT", 40, 0)
  P.cbCompact = UI.checkbox(lp, "Compact spacing", function(v)
    DB.settings().miniCompact = v
    DWD.Mini.applyAll()
  end)
  P.cbCompact:SetPoint("TOPLEFT", P.sMiniW, "BOTTOMLEFT", 0, -10)
  P.showAll = UI.button(lp, 150, 20, "Show everything", "slate")
  P.showAll:SetPoint("TOPLEFT", P.cbCompact, "BOTTOMLEFT", 0, -8)
  P.showAll:SetScript("OnClick", function()
    DB.settings().miniHidden = {}
    DWD.Mini.applyAll()
  end)
  P.resetLayout = UI.button(lp, 150, 20, "Reset layout", "slate")
  P.resetLayout:SetPoint("LEFT", P.showAll, "RIGHT", 8, 0)
  P.resetLayout:SetScript("OnClick", function()
    local s = DB.settings()
    for _, k in ipairs({ "miniHidden", "miniOrder", "miniWidth", "miniCompact", "numberSize" }) do
      s[k] = DB.copy(DB.DEFAULTS[k])
    end
    DWD.Mini.applyAll()
    P.refresh()
  end)

  -- XP bar ---------------------------------------------------------------------------------------
  local xp = subPage("xpbar")
  local function xpSet(field)
    return function(v) DB.settings()[field] = v DWD.Extras.applyAll() end
  end
  P.cbXP = UI.checkbox(xp, "Show the XP bar under the small window", xpSet("xpBar"))
  P.cbXP:SetPoint("TOPLEFT", xp, "TOPLEFT", 12, -12)
  local xpDesc = desc(xp, "A simple bar of separate segments, no text. Hover it to see your current and needed XP, rested XP and this session's XP.")
  xpDesc:SetPoint("TOPLEFT", P.cbXP, "BOTTOMLEFT", 20, -2)
  P.sSeg = UI.slider(xp, 260, "Segments", 1, 20, 1, tostring, xpSet("xpSegments"))
  P.sSeg:SetPoint("TOPLEFT", xp, "TOPLEFT", 12, -70)
  P.sXPH = UI.slider(xp, 260, "Height", 3, 24, 1, px, xpSet("xpHeight"))
  P.sXPH:SetPoint("TOPLEFT", P.sSeg, "BOTTOMLEFT", 0, -10)
  P.sXPW = UI.slider(xp, 260, "Width", 0, 800, 10, function(v)
    return v == 0 and L["like the window"] or (v .. " px") end, xpSet("xpWidth"))
  P.sXPW:SetPoint("TOPLEFT", P.sXPH, "BOTTOMLEFT", 0, -10)
  P.sXPGap = UI.slider(xp, 260, "Gap between segments", 0, 8, 1, px, xpSet("xpGap"))
  P.sXPGap:SetPoint("TOPLEFT", P.sXPW, "BOTTOMLEFT", 0, -10)
  local colCap = caption(xp, "Colour")
  colCap:SetPoint("TOPLEFT", xp, "TOPLEFT", 300, -70)
  P.xpColorBar = UI.tabBar(xp, {
    { key = "Purple", value = "purple" }, { key = "Green", value = "emerald" }, { key = "Gold", value = "amber" },
  }, 84, 20, function(v) DB.settings().xpColor = v DWD.Extras.applyAll() end)
  P.xpColorBar:SetPoint("TOPLEFT", colCap, "BOTTOMLEFT", 0, -6)
  P.xpColorBar2 = UI.tabBar(xp, {
    { key = "Blue", value = "blue" }, { key = "Class colour", value = "class" },
  }, 84, 20, function(v) DB.settings().xpColor = v DWD.Extras.applyAll() end)
  P.xpColorBar2:SetPoint("TOPLEFT", P.xpColorBar, "BOTTOMLEFT", 0, -4)
  P.cbRested = UI.checkbox(xp, "Show rested XP", xpSet("xpRested"))
  P.cbRested:SetPoint("TOPLEFT", P.xpColorBar2, "BOTTOMLEFT", 0, -14)
  P.cbSessionXP = UI.checkbox(xp, "Highlight this session's XP", xpSet("xpSession"))
  P.cbSessionXP:SetPoint("TOPLEFT", P.cbRested, "BOTTOMLEFT", 0, -6)

  -- Visibility -----------------------------------------------------------------------------------
  local vp = subPage("visibility")
  local visCap = caption(vp, "Show DWD")
  visCap:SetPoint("TOPLEFT", vp, "TOPLEFT", 12, -12)
  P.visBar = UI.tabBar(vp, {
    { key = "Always", value = "always" }, { key = "Hide in combat", value = "hideCombat" },
    { key = "Only in combat", value = "onlyCombat" },
  }, 130, 22, function(v) DB.settings().visibility = v DWD.Extras.updateVisibility() end)
  P.visBar:SetPoint("TOPLEFT", visCap, "BOTTOMLEFT", 0, -6)
  P.cbResting = UI.checkbox(vp, "Hide while resting (inn, city)", function(v)
    DB.settings().hideResting = v DWD.Extras.updateVisibility() end)
  P.cbResting:SetPoint("TOPLEFT", P.visBar, "BOTTOMLEFT", 0, -10)
  P.cbFade = UI.checkbox(vp, "Fade out when the mouse is not over DWD", function(v)
    DB.settings().fadeIdle = v DWD.Extras.updateVisibility() end)
  P.cbFade:SetPoint("TOPLEFT", P.cbResting, "BOTTOMLEFT", 0, -6)
  P.sIdle = UI.slider(vp, 260, "Faded opacity", 0, 100, 5, pct, function(v)
    DB.settings().idleAlpha = v DWD.Extras.updateVisibility() end)
  P.sIdle:SetPoint("TOPLEFT", P.cbFade, "BOTTOMLEFT", 20, -6)
  local strataCap = caption(vp, "Layer (strata)")
  strataCap:SetPoint("TOPLEFT", P.sIdle, "BOTTOMLEFT", -20, -12)
  P.strataBar = UI.tabBar(vp, {
    { key = "Low", value = "LOW" }, { key = "Medium", value = "MEDIUM" }, { key = "High", value = "HIGH" },
    { key = "Top", value = "DIALOG" },
  }, 84, 20, function(v) DB.settings().strata = v DWD.Extras.applyAll() end)
  P.strataBar:SetPoint("TOPLEFT", strataCap, "BOTTOMLEFT", 0, -6)
  P.cbClamp = UI.checkbox(vp, "Keep the window on the screen", function(v)
    DB.settings().clamp = v DWD.Extras.applyAll() end)
  P.cbClamp:SetPoint("TOPLEFT", P.strataBar, "BOTTOMLEFT", 0, -12)
  P.cbMinimap = UI.checkbox(vp, "Minimap button", function(v)
    DB.settings().minimap = v DWD.Extras.applyAll() end)
  P.cbMinimap:SetPoint("TOPLEFT", P.cbClamp, "BOTTOMLEFT", 0, -6)
  local mmDesc = desc(vp, "Left-click: show / hide DWD. Right-click: settings. Drag it around the minimap.", 520)
  mmDesc:SetPoint("TOPLEFT", P.cbMinimap, "BOTTOMLEFT", 20, -2)

  -- Language -------------------------------------------------------------------------------------
  local lg = subPage("language")
  local langCap = caption(lg, "Language")
  langCap:SetPoint("TOPLEFT", lg, "TOPLEFT", 12, -12)
  P.langBar = UI.tabBar(lg, {
    { key = "Game client", value = "auto" },
    { text = DWD.LANGUAGE_NAMES.enUS, value = "enUS" },
    { text = DWD.LANGUAGE_NAMES.deDE, value = "deDE" },
  }, 130, 22, function(v) UI.setLanguage(v) end)
  P.langBar:SetPoint("TOPLEFT", langCap, "BOTTOMLEFT", 0, -6)
  local langDesc = desc(lg, "Switches all DWD texts right away, no /reload needed. \"Game client\" follows the language of your WoW client.")
  langDesc:SetPoint("TOPLEFT", P.langBar, "BOTTOMLEFT", 0, -8)
  P.langNow = Style.text(lg, 11, "textPri")
  P.langNow:SetPoint("TOPLEFT", langDesc, "BOTTOMLEFT", 0, -12)

  -- Comparison -----------------------------------------------------------------------------------
  local cp = subPage("comparison")
  P.cbAdvanced = UI.checkbox(cp, "Advanced comparison", function(v)
    DB.settings().advancedCompare = v
    UI.layout()
  end)
  P.cbAdvanced:SetPoint("TOPLEFT", cp, "TOPLEFT", 12, -14)
  local advDesc = desc(cp, "Opens a tall window right of DWD while you are in the Compare tab: the kill log (which mob, in which order, how much XP), XP per mob and in-depth numbers. The Compare tab also gets a simulator with sliders for session length and breaks.")
  advDesc:SetPoint("TOPLEFT", P.cbAdvanced, "BOTTOMLEFT", 20, -4)
  P.cbStrict = UI.checkbox(cp, "Strict kill counting", function(v)
    DB.settings().strictKills = v
    Core.strict = v
  end)
  P.cbStrict:SetPoint("TOPLEFT", cp, "TOPLEFT", 12, -96)
  local strictDesc = desc(cp, "On (recommended): XP only counts when the game also sends the kill message. Off: every XP gain except quest turn-ins counts (/dwd strict).")
  strictDesc:SetPoint("TOPLEFT", P.cbStrict, "BOTTOMLEFT", 20, -4)

  -- General --------------------------------------------------------------------------------------
  local gp = subPage("general")
  P.tourBtn = UI.button(gp, 160, 24, "Take the tour", "emerald")
  P.tourBtn:SetPoint("TOPLEFT", gp, "TOPLEFT", 12, -12)
  P.tourBtn:SetScript("OnClick", function() DWD.Tour.start() end)
  local tourDesc = desc(gp, "A guided walk through every button and tab.", 380)
  tourDesc:SetPoint("LEFT", P.tourBtn, "RIGHT", 10, 0)
  P.cbLock = UI.checkbox(gp, "Lock window position", function(v) UI.setLocked(v) end)
  P.cbLock:SetPoint("TOPLEFT", P.tourBtn, "BOTTOMLEFT", 0, -14)
  P.cbDebug = UI.checkbox(gp, "Debug: print every XP gain in chat", function(v)
    DB.settings().debug = v
  end)
  P.cbDebug:SetPoint("TOPLEFT", P.cbLock, "BOTTOMLEFT", 0, -6)
  P.cbDemo = UI.checkbox(gp, "Demo mode: made-up data for trying DWD out and for screenshots (nothing is saved)", function(v)
    DWD.Demo.set(v)
  end)
  P.cbDemo:SetWidth(560)
  P.cbDemo:SetPoint("TOPLEFT", P.cbDebug, "BOTTOMLEFT", 0, -6)
  P.clearAll = UI.button(gp, 140, 20, "Clear history", "dangerHover")
  P.clearAll:SetPoint("TOPLEFT", P.cbDemo, "BOTTOMLEFT", 0, -14)
  armConfirm(P.clearAll, "Clear history", "Sure? Click again", function()
    DB.clearHistory()
    validateSelection()
    UI.say(L["History cleared."])
    UI.refreshPage()
  end)
  P.histInfo = Style.text(gp, 10, "textMuted")
  P.histInfo:SetPoint("LEFT", P.clearAll, "RIGHT", 10, 0)
  local slashInfo = desc(gp, "Commands: /dwd (show/hide), /dwd start | stop | save, /dwd expand, /dwd settings, /dwd about, /dwd demo, /dwd tour, /dwd lock | unlock, /dwd status, /dwd check, /dwd help")
  slashInfo:SetPoint("TOPLEFT", P.clearAll, "BOTTOMLEFT", 0, -16)
  P.version = Style.text(gp, 10, "textMuted")
  P.version:SetPoint("TOPLEFT", slashInfo, "BOTTOMLEFT", 0, -10)

  -- About ----------------------------------------------------------------------------------------
  local ab = subPage("about")
  P.aboutIcon = ab:CreateTexture(nil, "ARTWORK")
  P.aboutIcon:SetSize(40, 40)
  P.aboutIcon:SetTexture(UI.MEDIA .. "Icon")
  P.aboutIcon:SetPoint("TOPLEFT", ab, "TOPLEFT", 12, -12)
  local aboutTitle = Style.text(ab, 14, "amberText")
  aboutTitle:SetPoint("TOPLEFT", P.aboutIcon, "TOPRIGHT", 10, -2)
  aboutTitle:SetText("DWD — Ding When Done")
  P.aboutBy = Style.text(ab, 11, "textSec")
  P.aboutBy:SetPoint("TOPLEFT", aboutTitle, "BOTTOMLEFT", 0, -4)
  P.aboutText = Style.text(ab, 10, "textPri")
  P.aboutText:SetPoint("TOPLEFT", P.aboutIcon, "BOTTOMLEFT", 0, -10)
  P.aboutText:SetWidth(560)
  P.aboutText:SetJustifyH("LEFT")
  if P.aboutText.SetWordWrap then P.aboutText:SetWordWrap(true) end
  UI.lt(P.aboutText, UI.ABOUT_TEXT)
  P.linkLabels = {}
  local prev = P.aboutText
  for i, link in ipairs(UI.LINKS) do
    local lab = Style.text(ab, 11, "textSec")
    lab:SetPoint("TOPLEFT", prev, "BOTTOMLEFT", 0, i == 1 and -10 or -5)
    lab:SetWidth(130)
    lab:SetJustifyH("LEFT")
    lab:SetText(link[1])
    local eb = linkBox(ab, link[2])
    eb:SetPoint("LEFT", lab, "RIGHT", 4, 0)
    eb:SetWidth(400)
    prev = lab
  end
  local copyHint = desc(ab, "Click a link and press Ctrl+C to copy it.", 400)
  copyHint:SetPoint("TOPLEFT", prev, "BOTTOMLEFT", 0, -8)
  P.optionsBtn = UI.button(ab, 190, 20, "Open in game Options", "slate")
  P.optionsBtn:SetPoint("TOPRIGHT", ab, "TOPRIGHT", -12, -12)
  P.optionsBtn:SetScript("OnClick", function() if DWD.Options then DWD.Options.open() end end)

  function P.refresh()
    local s = DB.settings()
    P.subBar1:Select(P.sub)
    P.subBar2:Select(P.sub)
    for name, f in pairs(P.subs) do if name == P.sub then f:Show() else f:Hide() end end
    P.skinBar:Select(s.skin)
    P.sOpacity:SetValueQuiet(s.bgOpacity)
    P.sScale:SetValueQuiet(s.scale)
    P.sFont:SetValueQuiet(s.fontScale)
    P.sMiniW:SetValueQuiet(s.miniWidth)
    P.sNum:SetValueQuiet(s.numberSize)
    P.cbCompact:SetChecked(s.miniCompact)
    P.cbXP:SetChecked(s.xpBar)
    P.sSeg:SetValueQuiet(s.xpSegments)
    P.sXPH:SetValueQuiet(s.xpHeight)
    P.sXPW:SetValueQuiet(s.xpWidth)
    P.sXPGap:SetValueQuiet(s.xpGap)
    P.xpColorBar:Select(s.xpColor)
    P.xpColorBar2:Select(s.xpColor)
    P.cbRested:SetChecked(s.xpRested)
    P.cbSessionXP:SetChecked(s.xpSession)
    P.visBar:Select(s.visibility)
    P.cbResting:SetChecked(s.hideResting)
    P.cbFade:SetChecked(s.fadeIdle)
    P.sIdle:SetValueQuiet(s.idleAlpha)
    P.strataBar:Select(s.strata)
    P.cbClamp:SetChecked(s.clamp)
    P.cbMinimap:SetChecked(s.minimap)
    P.langBar:Select(s.language)
    P.langNow:SetText(string.format(L["Active language: %s"], DWD.LANGUAGE_NAMES[DWD.LOCALE] or DWD.LOCALE))
    P.cbAdvanced:SetChecked(s.advancedCompare)
    P.cbStrict:SetChecked(s.strictKills)
    P.cbLock:SetChecked(s.locked)
    P.cbDebug:SetChecked(s.debug)
    P.cbDemo:SetChecked(DWD.Demo and DWD.Demo.on)
    P.histInfo:SetText(string.format(L["%d sessions saved"], #DB.history()))
    P.version:SetText("DWD " .. UI.VERSION .. " · 3mbr4ce")
    P.aboutBy:SetText(string.format(L["Version %s · made by %s"], UI.VERSION, "3mbr4ce"))
    if P.sub == "layout" then DWD.Mini.applyAll() end
  end

  P.frame = page
  P.height = function() return UI.PAGE_H.settings end
  UI.registerPage("settings", P)
end

function UI.buildTabs()
  buildHistory()
  buildCompare()
  buildSettings()
  UI.layout()
end
