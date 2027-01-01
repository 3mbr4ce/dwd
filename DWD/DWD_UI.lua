-- DWD: Ding When Done - formatting, records, the big window (Session | Home | History | Compare ... Settings),
-- the name popup. The pages are in DWD_Pages.lua, the settings in DWD_Settings.lua, the small window in DWD_Mini.lua.
local _, DWD = ...

local L = DWD.L
local T, Core, Stats, DB = DWD.Theme, DWD.Core, DWD.Stats, DWD.DB

local UI = {}
DWD.UI = UI
local ui = {}
UI.ui, DWD.ui = ui, ui

UI.VERSION = "5.0.0"
DWD.VERSION = UI.VERSION
DWD.TAGLINE = "Ding When Done"
UI.W, UI.H, UI.TOP_H, UI.SIDE_W = 900, 560, 46, 196
UI.pages, UI.activeTab = {}, "home"

----------------------------------------------------------------------------------------------------
-- Formatting
----------------------------------------------------------------------------------------------------

function UI.say(msg)
  if DEFAULT_CHAT_FRAME and DEFAULT_CHAT_FRAME.AddMessage then
    DEFAULT_CHAT_FRAME:AddMessage("|cffffd100DWD:|r " .. tostring(msg))
  end
end

function UI.duration(totalSeconds)
  local sec = math.floor((totalSeconds or 0) + 0.5)
  if sec < 0 then sec = 0 end
  if sec >= 360000 then return ">99:59:59" end
  local h = math.floor(sec / 3600)
  local m = math.floor((sec % 3600) / 60)
  local s = sec % 60
  if h > 0 then return string.format("%d:%02d:%02d", h, m, s) end
  return string.format("%d:%02d", m, s)
end

-- integer with thousands separator (1,234 / 1.234)
function UI.int(n)
  if not n then return "--" end
  local neg = n < 0
  local s = tostring(math.floor(math.abs(n) + 0.5))
  local sep = DWD.LOCALE == "deDE" and "." or ","
  local out = s:reverse():gsub("(%d%d%d)", "%1" .. sep):reverse()
  if out:sub(1, 1) == sep then out = out:sub(2) end
  return (neg and "-" or "") .. out
end

-- small numbers get one decimal (decimal comma in German)
function UI.num(n)
  if not n then return "--" end
  if math.abs(n) >= 1000 then return UI.int(n) end
  local s = string.format("%.1f", n)
  if DWD.LOCALE == "deDE" then s = s:gsub("%.", ",") end
  return s
end

function UI.signed(n, formatter)
  if not n then return "--" end
  local f = formatter or UI.num
  if n > 0 then return "+" .. f(n) end
  if n < 0 then return "-" .. f(-n) end
  return f(0)
end

function UI.date(t)
  if not t or not date then return "--" end
  local ok, s = pcall(date, DWD.LOCALE == "deDE" and "%d.%m. %H:%M" or "%m/%d %H:%M", t)
  return ok and s or "--"
end

-- how long ago: "4 h ago", "Yesterday"
function UI.ago(t)
  if not t or not time then return "--" end
  local s = math.max(0, time() - t)
  if s < 60 then return string.format(L["%d s ago"], s) end
  if s < 3600 then return string.format(L["%d min ago"], math.floor(s / 60)) end
  if s < 86400 then return string.format(L["%d h ago"], math.floor(s / 3600)) end
  if s < 2 * 86400 then return L["Yesterday"] end
  if s < 60 * 86400 then return string.format(L["%d days ago"], math.floor(s / 86400)) end
  return UI.date(t)
end

----------------------------------------------------------------------------------------------------
-- Records: history + the live (not yet saved) session
----------------------------------------------------------------------------------------------------

UI.sel = { a = nil, b = nil }      -- record ids picked for Compare ("live" = current session)

function UI.now()
  return DWD.Demo.on and DWD.Demo.compute() or Core.compute(GetTime())
end

function UI.liveRecord()
  if DWD.Demo.on then return DWD.Demo.live end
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

function UI.recordName(r)
  if not r then return L["(none)"] end
  if r.live then return L["This session"] end
  return r.name or r.zone or ("#" .. tostring(r.id))
end

function UI.bestRecord()
  local best, bestRate
  for _, r in ipairs(DB.history()) do
    if r.kills > 0 then
      local rate = Stats.rates(r).xpPerMin
      if not bestRate or rate > bestRate then best, bestRate = r, rate end
    end
  end
  return best, bestRate
end

function UI.setSlot(slot, id)
  local other = slot == "a" and "b" or "a"
  if id ~= nil and UI.sel[other] == id then UI.sel[other] = UI.sel[slot] end
  UI.sel[slot] = id
  UI.refresh()
end

function UI.validateSelection()
  for _, slot in ipairs({ "a", "b" }) do
    if UI.sel[slot] ~= nil and not UI.getRecord(UI.sel[slot]) then UI.sel[slot] = nil end
  end
end

-- a saved session replaced the live one: keep it picked
function UI.onRecordArchived(rec)
  for _, slot in ipairs({ "a", "b" }) do
    if UI.sel[slot] == "live" then UI.sel[slot] = rec.id end
  end
  if ui.picked == "live" then ui.picked = rec.id end
end

-- "click again to confirm" for everything that deletes
function UI.confirm(btn, label, fn)
  btn.labelKey = label
  function btn:Disarm() self.armedAt = nil self:SetLabel(L[self.labelKey], true) end
  btn.onClick = function(self)
    local now = GetTime()
    if self.armedAt and now - self.armedAt < 4 then self:Disarm() fn() return end
    self.armedAt = now
    self:SetLabel(L["Sure? Click again"], true)
    if C_Timer and C_Timer.After then
      C_Timer.After(4, function() if self.armedAt == now then self:Disarm() end end)
    end
  end
  btn:HookScript("OnHide", function(self) if self.armedAt then self:Disarm() end end)
  function btn:Relabel() if not self.armedAt then self:SetLabel(L[self.labelKey], true) end end
  btn:Relabel()
end

----------------------------------------------------------------------------------------------------
-- The window
----------------------------------------------------------------------------------------------------

local function tabButton(parent, onClick)
  local b = CreateFrame("Button", nil, parent)
  b:SetHeight(UI.TOP_H - 1)
  b.bg = b:CreateTexture(nil, "BACKGROUND") b.bg:SetAllPoints()
  b.line = b:CreateTexture(nil, "ARTWORK")
  b.line:SetHeight(2) b.line:SetPoint("BOTTOMLEFT") b.line:SetPoint("BOTTOMRIGHT")
  b.label = T.text(b, 13.5, "dim", "CENTER")
  b.label:SetPoint("CENTER")
  b.hl = T.hover(b)
  function b:SetOn(on)
    self.on = on and true or false
    if on then T.solid(self.bg, "hov") T.solid(self.line, "gold") else self.bg:SetColorTexture(0, 0, 0, 0) end
    self.line:SetShown(self.on)
    T.setColor(self.label, on and "gold" or "dim")
  end
  function b:SetLabel(t)
    self.label:SetText(t)
    self:SetWidth(math.floor((self.label:GetStringWidth() or 40) + 26))
  end
  b:SetScript("OnClick", onClick)
  T.paint(function() b:SetOn(b.on) end)
  return b
end

-- a window in the DWD look: background, edge, soft shadow
function UI.window(name, strata)
  local f = CreateFrame("Frame", name, UIParent)
  f:SetFrameStrata(strata)
  f:SetToplevel(true)
  f:SetMovable(true)
  f:EnableMouse(true)
  f:SetClampedToScreen(true)
  f:Hide()
  f.bg = T.see(f:CreateTexture(nil, "BACKGROUND"))
  f.bg:SetAllPoints()
  T.paint(function() T.solid(f.bg, "win") end)
  T.border(f, "edge")
  f.shadow = T.see(f:CreateTexture(nil, "BACKGROUND", nil, -8))
  f.shadow:SetPoint("TOPLEFT", -4, 4) f.shadow:SetPoint("BOTTOMRIGHT", 4, -6)
  T.paint(function() T.solid(f.shadow, { 0, 0, 0, 0.4 }) end)
  return f
end

local function placeBig()
  local f, pos = ui.big, DWDDB and DWDDB.bigPos
  f:ClearAllPoints()
  if type(pos) == "table" and type(pos.p) == "string" and type(pos.x) == "number" and type(pos.y) == "number" then
    f:SetPoint(pos.p, UIParent, pos.rp or pos.p, pos.x, pos.y)
  else f:SetPoint("CENTER", UIParent, "CENTER", 0, 20) end
end

function UI.resetBig()
  DB.ensure().bigPos = nil
  placeBig()
end

function UI.createBig()
  local f = UI.window("DWDBigFrame", "HIGH")
  ui.big = f
  f:SetSize(UI.W, UI.H)
  placeBig()
  f:SetScript("OnHide", function() T.closeMenu() if ui.popup and ui.popup.mode == "rename" then ui.popup:Hide() end end)
  T.onEscape(f, 2, function() f:Hide() end)

  local top = T.box(f, "head")
  ui.top = top
  T.see(top.bg)
  top:SetPoint("TOPLEFT", 1, -1) top:SetPoint("TOPRIGHT", -1, -1)
  top:SetHeight(UI.TOP_H)
  top.line = T.tex(top, "line", "BORDER")
  top.line:SetHeight(1) top.line:SetPoint("BOTTOMLEFT") top.line:SetPoint("BOTTOMRIGHT")
  top:EnableMouse(true)
  top:RegisterForDrag("LeftButton")
  top:SetScript("OnDragStart", function() if not DWD.Tour.active then f:StartMoving() end end)
  top:SetScript("OnDragStop", function()
    f:StopMovingOrSizing()
    local p, _, rp, x, y = f:GetPoint()
    DB.ensure().bigPos = { p = p, rp = rp, x = x, y = y }
  end)
  local logo = top:CreateTexture(nil, "ARTWORK")
  logo:SetTexture(T.MEDIA .. "Logo")
  logo:SetSize(34, 34)
  logo:SetPoint("LEFT", 7, 0)

  ui.tabs = {}
  ui.sideTab = tabButton(top, function()
    local s = DB.settings()
    if UI.activeTab == "home" then s.sidebar = not s.sidebar UI.refresh()
    else s.sidebar = true UI.selectTab("home") end
  end)
  ui.sideTab:SetPoint("LEFT", top, "LEFT", 48, 0)
  T.tip(ui.sideTab, function() return L["Session"], L["Shows or hides the numbers of this session at the side."] end, "ANCHOR_BOTTOM")
  local sep = T.tex(top, "line", "ARTWORK")
  sep:SetSize(1, 24)
  sep:SetPoint("LEFT", ui.sideTab, "RIGHT", 6, 0)
  local prev = sep
  for _, key in ipairs({ "home", "history", "compare" }) do
    local b = tabButton(top, function() UI.selectTab(key) end)
    b:SetPoint("LEFT", prev, "RIGHT", prev == sep and 6 or 0, 0)
    ui.tabs[key], prev = b, b
  end
  ui.close = T.closeButton(top, 22)
  ui.close:SetPoint("RIGHT", -12, 0)
  ui.close.onClick = function() f:Hide() end
  T.tip(ui.close, function() return L["Close"], L["The + in the small window opens it again."] end)
  ui.tabs.settings = tabButton(top, function() UI.selectTab("settings") end)
  ui.tabs.settings:SetPoint("RIGHT", ui.close, "LEFT", -6, 0)

  ui.body = CreateFrame("Frame", nil, f)
  ui.body:SetPoint("TOPLEFT", top, "BOTTOMLEFT", 0, 0)
  ui.body:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -1, 1)
  for _, key in ipairs({ "home", "history", "compare", "settings" }) do
    local p = CreateFrame("Frame", nil, ui.body)
    p:SetAllPoints()
    p:Hide()
    UI.pages[key] = p
  end
  DWD.Pages.build()
  DWD.Settings.build(UI.pages.settings)
end

-- a dark column at the left of a page
function UI.column(parent, w)
  local c = T.box(parent, "well")
  T.see(c.bg)
  c:SetPoint("TOPLEFT") c:SetPoint("BOTTOMLEFT")
  c:SetWidth(w)
  c.edge = T.tex(c, "line", "BORDER")
  c.edge:SetWidth(1) c.edge:SetPoint("TOPRIGHT") c.edge:SetPoint("BOTTOMRIGHT")
  return c
end

function UI.selectTab(name)
  if not UI.pages[name] then return end
  T.closeMenu()
  UI.activeTab = name
  for key, p in pairs(UI.pages) do p:SetShown(key == name) end
  UI.refresh()
end

function UI.bigShown() return ui.big and ui.big:IsShown() or false end

-- showBig(true / false), or showBig() to toggle; tab = the page to open
function UI.showBig(v, tab)
  if not ui.big then return end
  if v == nil then v = not ui.big:IsShown() end
  ui.big:SetShown(v)
  if v then UI.selectTab(tab or UI.activeTab) end
end

-- the page that is open in the big window
local TITLES = { home = "Home", history = "History", compare = "Compare", settings = "Settings" }
local refreshing = false
function UI.refresh()
  if not UI.bigShown() or refreshing then return end
  refreshing = true
  local ok, err = pcall(function()
    ui.sideTab:SetLabel(L["Session"])
    ui.sideTab:SetOn(UI.activeTab == "home" and DB.settings().sidebar)
    for key, b in pairs(ui.tabs) do b:SetLabel(L[TITLES[key]]) b:SetOn(key == UI.activeTab) end
    UI.pages[UI.activeTab]:Refresh()
  end)
  refreshing = false
  if not ok then
    if DWD.testing then error(err) end
    if DB.settings().debug then UI.say("page error: " .. tostring(err)) end
  end
end

function UI.refreshTimer()
  if not ui.frame then return end
  DWD.Mini.refreshAll()
  DWD.Extras.refreshXPBar()
end

function UI.refreshAll()
  UI.refreshTimer()
  UI.refresh()
end

-- look, sizes, everything that depends on a setting
function UI.applyAppearance()
  local s = DB.settings()
  T.opacity = math.max(30, math.min(100, s.bgOpacity)) / 100
  T.setLook(s.skin == "classic" and "blizzard" or "modern")
  local scale = math.max(70, math.min(150, s.scale)) / 100
  DWD.Mini.setScale(scale)
  if ui.big then ui.big:SetScale(scale) end
  if ui.popup then ui.popup:SetScale(scale) end
end

function UI.setLanguage(code)
  DB.settings().language = code
  DWD.SetLanguage(code)
  DWD.Mini.applyAll()
  if ui.popup then ui.popup:Texts() end
  DWD.Tour.refresh()
  UI.refreshAll()
end

----------------------------------------------------------------------------------------------------
-- Name popup: Stop -> name -> Save (saves and starts fresh). Also renames sessions in the history.
----------------------------------------------------------------------------------------------------

function UI.buildPopup()
  local p = UI.window("DWDNamePopup", "FULLSCREEN")
  p:SetSize(402, 150)
  ui.popup = p
  p.bg.see, p.shadow.see = nil, nil      -- always solid
  T.onEscape(p, 1, function() p:Hide() end)
  p:RegisterForDrag("LeftButton")
  p:SetScript("OnDragStart", function(self) self:StartMoving() end)
  p:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)
  p.title = T.text(p, 16, "gold")
  p.title:SetPoint("TOPLEFT", 14, -14)
  p.sub = T.text(p, 12, "dim")
  p.sub:SetPoint("TOPLEFT", p.title, "BOTTOMLEFT", 0, -5)
  p.sub:SetPoint("RIGHT", p, "RIGHT", -14, 0)
  p.close = T.closeButton(p, 20)
  p.close:SetPoint("TOPRIGHT", -10, -10)
  p.close.onClick = function() p:Hide() end
  T.tip(p.close, function()
    if p.mode == "rename" then return L["Cancel"] end
    return L["Later"], L["The session waits for you. Save it any time with the button in the small window."]
  end)
  p.edit = T.input(p, 372, "", 28, 48)
  p.edit:SetPoint("TOPLEFT", 14, -62)
  p.save = T.button(p, "", nil, 28, "go")
  p.save:SetPoint("BOTTOMLEFT", 14, 14)
  p.discard = T.button(p, "", nil, 24, "quiet")
  p.discard:SetPoint("BOTTOMRIGHT", -14, 16)
  UI.confirm(p.discard, "Throw away", function() p:Hide() UI.actions.discard() end)

  local function doSave()
    local name = (p.edit:GetText() or ""):gsub("^%s+", ""):gsub("%s+$", "")
    if name == "" then name = p.defaultName or "?" end
    local mode = p.mode
    p:Hide()
    if mode == "rename" then
      DB.renameRecord(p.recordId, name)
      UI.refresh()
    else UI.actions.save(name) end
  end
  p.save.onClick = doSave
  p.edit.onEnter = doSave
  p.edit:SetScript("OnEscapePressed", function(self) self:ClearFocus() p:Hide() end)
  p:HookScript("OnHide", function() p.edit:ClearFocus() end)

  function p:Texts()
    self.save:SetLabel(L["Save"], true)
    self.discard:Relabel()
    self.title:SetText(L[self.mode == "rename" and "Rename this session" or "Name this session"])
  end
end

local function openPopup(mode, name, sub, focus)
  local p = ui.popup
  p.mode, p.defaultName = mode, name
  p:Texts()
  p.sub:SetText(sub)
  p.discard:SetShown(mode == "save")
  p.edit:SetText(name)
  p:ClearAllPoints()
  if UI.bigShown() then p:SetPoint("CENTER", ui.big, "CENTER", 0, 20)
  elseif ui.frame:IsShown() then p:SetPoint("TOPLEFT", ui.frame, "TOPLEFT", 0, -20)
  else p:SetPoint("CENTER", UIParent, "CENTER", 0, 120) end
  p:Show()
  if focus then p.edit:SetFocus() p.edit:HighlightText() end
end

-- focus = put the cursor into the text field (not after a level-up: you may be in a fight)
function UI.openSavePopup(focus)
  if not ui.popup then return end
  local c = UI.now()
  openPopup("save", UI.actions.defaultName(),
    string.format(L["%s · %d kills · %s XP"], UI.duration(c.elapsed), c.kills, UI.int(c.xpGained)), focus)
end

function UI.openRenamePopup(rec)
  if not ui.popup or not rec or rec.live then return end
  ui.popup.recordId = rec.id
  openPopup("rename", UI.recordName(rec), string.format("%s · %s", rec.zone or "?", UI.date(rec.date)), true)
end

-- actions from DWD.lua: { start, stop, save(name), discard, defaultName }
function UI.create(actions)
  if ui.frame then return end
  UI.actions = actions
  DWD.Mini.create()
  UI.buildPopup()
  UI.createBig()
end

-- the one button: Start, Stop and save, Save session
function UI.mainAction()
  if Core.S.state == "ready" and not DWD.Demo.on then UI.actions.start() else UI.actions.stop() end
end

function UI.mainLabel(c)
  if c.state == "ready" then return L["Start"] elseif c.state == "running" then return L["Stop and save"] end
  return L["Save session"]
end

-- can the button do anything right now?
function UI.mainEnabled(c)
  return not (c.state == "ready" and (c.noXP or c.hidden))
end

-- status word and its colour
function UI.status(c)
  if c.noXP == "max" then return L["Max level"], "dim" end
  if c.noXP == "xpoff" then return L["XP is off"], "dim" end
  if c.hidden then return L["XP hidden"], "gold" end
  if c.state == "running" then return L["Running"], "up" end
  if c.state == "levelup" then return L["Level up!"], "gold" end
  if c.state == "stopped" then return c.archived and L["Stopped"] or L["Not saved"], "gold" end
  return L["Ready"], "dim"
end

-- one helpful line about what to do next, "" when there is nothing to say
function UI.hint(c)
  if c.noXP == "max" then return L["Max level reached. Nothing to grind."] end
  if c.noXP == "xpoff" then return L["XP gain is switched off for this character."] end
  if c.hidden then return L["The game hides your XP right now. Try /dwd check."] end
  if c.state == "ready" then return L["Press Start, then kill mobs."] end
  if c.state == "levelup" then return L["Ding! Save the session to keep it."] end
  if c.state == "stopped" then return L["Stopped. Save the session to keep it."] end
  if c.kills == 0 then return L["Waiting for the first kill..."] end
  if (c.excludedQuest + c.excludedOther) > 0 then
    return string.format(L["Not counted: %s XP (quests: %s)"], UI.int(c.excludedQuest + c.excludedOther), UI.int(c.excludedQuest))
  end
  return ""
end
