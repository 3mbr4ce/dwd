-- DWD: Ding When Done - main window, widgets and live re-translation
--
-- Minimized (default): the v0.1 timer window. "+" in the header expands it to the big window:
-- timer on top, below it the tabs History | Compare | Settings. "-" shrinks it back.
local _, DWD = ...

local L = DWD.L
local Core, Style, DB = DWD.Core, DWD.Style, DWD.DB

local UI = {}
DWD.UI = UI
local ui = {}
DWD.ui = ui
UI.ui = ui

UI.VERSION = "0.3.0"
UI.EXP_W = 620           -- inner width expanded (minimized: settings.miniWidth)
UI.TAB_H = 24
UI.PAGE_H = { history = 350, compare = 360, settings = 440 }
UI.SIM_H = 190           -- extra height of the Compare tab with advanced comparison (simulator)
UI.SIDE_W = 330          -- advanced details window right of DWD
UI.MEDIA = "Interface\\AddOns\\DWD\\Media\\"

----------------------------------------------------------------------------------------------------
-- Formatting
----------------------------------------------------------------------------------------------------

function UI.say(msg)
  local text = "|cff7fd4ffDWD|r: " .. tostring(msg)
  if DEFAULT_CHAT_FRAME and DEFAULT_CHAT_FRAME.AddMessage then DEFAULT_CHAT_FRAME:AddMessage(text) end
end

function UI.duration(totalSeconds)
  local sec = math.floor((totalSeconds or 0) + 0.5)
  if sec < 0 then sec = 0 end
  if sec >= 360000 then return ">99:59:59" end
  local h = math.floor(sec / 3600)
  local m = math.floor((sec % 3600) / 60)
  local s = sec % 60
  if h > 0 then return string.format("%d:%02d:%02d", h, m, s) end
  return string.format("%02d:%02d", m, s)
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
  if math.abs(n) >= 100 then return UI.int(n) end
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

----------------------------------------------------------------------------------------------------
-- Live translation: widgets remember their English key and get re-texted on a language switch
----------------------------------------------------------------------------------------------------

local localized = setmetatable({}, { __mode = "k" })
local localeHooks = {}

-- Set a widget's text to L[key] now and after every language switch.
function UI.lt(widget, key)
  localized[widget] = key
  if widget.isDwdButton then widget:SetLabel(L[key]) else widget:SetText(L[key]) end
  return widget
end

-- plain (not translated) text: forget an earlier UI.lt on that widget
function UI.plain(widget, text)
  localized[widget] = nil
  if widget.isDwdButton then widget:SetLabel(text) else widget:SetText(text) end
end

function UI.onLocaleChanged(fn)
  localeHooks[#localeHooks + 1] = fn
end

function UI.applyLocale()
  for w, key in pairs(localized) do
    if w.isDwdButton then w:SetLabel(L[key]) else w:SetText(L[key]) end
  end
  for _, fn in ipairs(localeHooks) do fn() end
end

function UI.setLanguage(code)
  DB.settings().language = code
  DWD.SetLanguage(code)
  UI.applyLocale()
  UI.refreshAll()
end

----------------------------------------------------------------------------------------------------
-- Widgets
----------------------------------------------------------------------------------------------------

-- text with an English key (translated live) or plain text when key is nil
function UI.label(parent, key, size, color)
  local fs = Style.text(parent, size or 11, color or "textSec")
  fs:SetJustifyH("LEFT")
  if key then UI.lt(fs, key) end
  return fs
end

function UI.button(parent, w, h, key, variant)
  local b = Style.button(parent, w, h, "", variant)
  if key then UI.lt(b, key) end
  return b
end

-- Checkbox with a translated label. onToggle(checked)
function UI.checkbox(parent, key, onToggle)
  local cb = CreateFrame("Button", nil, parent)
  cb:SetSize(300, 18)
  local box = Style.panel("Frame", nil, cb, "track")
  box:SetSize(14, 14)
  box:SetPoint("LEFT", cb, "LEFT", 0, 0)
  box.noOpacity = true
  local check = box:CreateTexture(nil, "OVERLAY")
  check:SetTexture("Interface\\Buttons\\UI-CheckBox-Check")
  check:SetPoint("CENTER", box, "CENTER", 0, 0)
  check:SetSize(20, 20)
  check:Hide()
  cb.label = UI.label(cb, key, 11, "textPri")
  cb.label:SetPoint("LEFT", box, "RIGHT", 6, 0)
  cb.checked = false
  function cb:SetChecked(v)
    self.checked = v and true or false
    if self.checked then check:Show() else check:Hide() end
  end
  cb:SetScript("OnClick", function(self)
    self:SetChecked(not self.checked)
    if onToggle then onToggle(self.checked) end
  end)
  return cb
end

-- Horizontal slider with caption (translated) and value text. onChange(value) only fires on user input.
function UI.slider(parent, width, key, minV, maxV, step, fmt, onChange)
  local holder = CreateFrame("Frame", nil, parent)
  holder:SetSize(width, 36)
  holder.caption = UI.label(holder, key, 11, "textSec")
  holder.caption:SetPoint("TOPLEFT", holder, "TOPLEFT", 0, 0)
  holder.valueText = Style.text(holder, 11, "amberText")
  holder.valueText:SetPoint("TOPRIGHT", holder, "TOPRIGHT", 0, 0)
  holder.valueText:SetJustifyH("RIGHT")

  local s = CreateFrame("Slider", nil, holder)
  s:SetOrientation("HORIZONTAL")
  s:SetPoint("TOPLEFT", holder, "TOPLEFT", 0, -16)
  s:SetPoint("TOPRIGHT", holder, "TOPRIGHT", 0, -16)
  s:SetHeight(16)
  s:SetMinMaxValues(minV, maxV)
  s:SetValueStep(step)
  if s.SetObeyStepOnDrag then s:SetObeyStepOnDrag(true) end
  s:EnableMouseWheel(true)

  -- track drawn on the slider itself (a child frame could end up above the thumb)
  local track = s:CreateTexture(nil, "BACKGROUND")
  track:SetPoint("LEFT", s, "LEFT", 0, 0)
  track:SetPoint("RIGHT", s, "RIGHT", 0, 0)
  track:SetHeight(6)

  local thumb = s:CreateTexture(nil, "OVERLAY")
  s:SetThumbTexture(thumb)
  local function skinThumb()
    local tc = Style.isClassic() and { 0, 0, 0, 0.7 } or Style.PALETTE.borderMid
    track:SetColorTexture(tc[1], tc[2], tc[3], tc[4] or 1)
    if Style.isClassic() then
      thumb:SetTexture("Interface\\Buttons\\UI-SliderBar-Button-Horizontal")
      thumb:SetSize(32, 32)
    else
      local c = Style.C("amberText")
      thumb:SetColorTexture(c[1], c[2], c[3], 1)
      thumb:SetSize(8, 16)
    end
  end
  skinThumb()
  Style.onSkinChanged(skinThumb)

  local quiet = false
  local function show(v)
    holder.valueText:SetText(fmt and fmt(v) or tostring(v))
  end
  s:SetScript("OnValueChanged", function(self, v)
    v = math.floor(v / step + 0.5) * step
    show(v)
    if not quiet and onChange then onChange(v) end
  end)
  s:SetScript("OnMouseWheel", function(self, delta)
    local v = self:GetValue() + (delta > 0 and step or -step)
    if v < minV then v = minV elseif v > maxV then v = maxV end
    self:SetValue(v)
  end)
  function holder:SetValueQuiet(v)
    quiet = true
    s:SetValue(v)
    quiet = false
    show(v)
  end
  function holder:Refresh() show(math.floor(s:GetValue() / step + 0.5) * step) end
  UI.onLocaleChanged(function() holder:Refresh() end)
  holder.slider = s
  return holder
end

-- Row of selectable buttons (tabs / radio). items = { { key = "History", value = "history" }, ... }
function UI.tabBar(parent, items, width, height, onSelect)
  local bar = CreateFrame("Frame", nil, parent)
  bar:SetSize(#items * (width + 4), height)
  bar.buttons = {}
  local prev
  for i, it in ipairs(items) do
    local b = UI.button(bar, width, height, it.key, "tabInactive")
    if it.text then b:SetLabel(it.text) end
    if prev then b:SetPoint("LEFT", prev, "RIGHT", 4, 0) else b:SetPoint("LEFT", bar, "LEFT", 0, 0) end
    b.value = it.value
    b:SetScript("OnClick", function() bar:Select(it.value) if onSelect then onSelect(it.value) end end)
    bar.buttons[i] = b
    prev = b
  end
  function bar:Select(value)
    self.value = value
    for _, b in ipairs(self.buttons) do b:SetSelected(b.value == value) end
  end
  return bar
end

-- Virtual list: fixed rows, mouse wheel / arrows scroll. columns = { { w = 40, justify = "LEFT" }, ... }
-- render(row, item, index) fills row.cells[i] and anything else.
function UI.list(parent, rows, rowH, columns, opts)
  opts = opts or {}
  local lst = Style.panel("Frame", nil, parent, "well")
  lst.rowsN, lst.rowH, lst.offset, lst.data = rows, rowH, 0, {}
  local headerH = opts.header and rowH or 0
  lst:SetHeight(headerH + rows * rowH + 4)
  lst:EnableMouseWheel(true)

  local function makeCells(row, color)
    row.cells = {}
    local x = 4
    for i, col in ipairs(columns) do
      local fs = Style.text(row, col.size or 10.5, color or col.color or "textPri")
      fs:SetPoint("LEFT", row, "LEFT", x, 0)
      fs:SetWidth(col.w - 4)
      fs:SetJustifyH(col.justify or "LEFT")
      if fs.SetWordWrap then fs:SetWordWrap(false) end
      row.cells[i] = fs
      x = x + col.w
    end
  end

  if opts.header then
    local h = CreateFrame("Frame", nil, lst)
    h:SetPoint("TOPLEFT", lst, "TOPLEFT", 2, -2)
    h:SetPoint("TOPRIGHT", lst, "TOPRIGHT", -2, -2)
    h:SetHeight(rowH)
    makeCells(h, "textMuted")
    for i, col in ipairs(columns) do
      if col.key then UI.lt(h.cells[i], col.key) end
    end
    lst.headerRow = h
  end

  lst.rows = {}
  for r = 1, rows do
    local row = Style.panel("Button", nil, lst, (r % 2 == 0) and "rowEven" or "rowOdd")
    row:SetPoint("TOPLEFT", lst, "TOPLEFT", 2, -2 - headerH - (r - 1) * rowH)
    row:SetPoint("TOPRIGHT", lst, "TOPRIGHT", -2, -2 - headerH - (r - 1) * rowH)
    row:SetHeight(rowH)
    makeCells(row)
    row.index = r
    if opts.onRowCreated then opts.onRowCreated(row) end
    if opts.onClick then
      row:SetScript("OnClick", function(self) if self.item then opts.onClick(self.item, self) end end)
    end
    if opts.tooltip then
      row:SetScript("OnEnter", function(self)
        if not self.item or not GameTooltip then return end
        local tip = opts.tooltip(self.item)
        if tip then
          GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
          GameTooltip:SetText(tip, 1, 1, 1, 1, true)
          GameTooltip:Show()
        end
      end)
      row:SetScript("OnLeave", function(self)
        if GameTooltip and GameTooltip.IsOwned and GameTooltip:IsOwned(self) then GameTooltip:Hide() end
      end)
    end
    lst.rows[r] = row
  end

  lst.emptyText = Style.text(lst, 11, "textMuted")
  lst.emptyText:SetPoint("LEFT", lst, "LEFT", 12, 0)
  lst.emptyText:SetPoint("RIGHT", lst, "RIGHT", -12, 0)

  -- scroll info + arrows (top right, outside the list)
  lst.up = UI.button(lst, 18, 16, nil, "slate")
  lst.up:SetLabel("^")
  lst.down = UI.button(lst, 18, 16, nil, "slate")
  lst.down:SetLabel("v")
  if opts.arrowsBelow then
    lst.down:SetPoint("TOPRIGHT", lst, "BOTTOMRIGHT", 0, -3)
  else
    lst.down:SetPoint("BOTTOMRIGHT", lst, "TOPRIGHT", 0, 3)
  end
  lst.up:SetPoint("RIGHT", lst.down, "LEFT", -2, 0)
  lst.pos = Style.text(lst, 10, "textMuted")
  lst.pos:SetPoint("RIGHT", lst.up, "LEFT", -6, 0)

  function lst:Render()
    local n = #self.data
    local maxOff = math.max(0, n - self.rowsN)
    if self.offset > maxOff then self.offset = maxOff end
    if self.offset < 0 then self.offset = 0 end
    for r, row in ipairs(self.rows) do
      if r > self.rowsN then row:Hide() row.item = nil else
      local idx = self.offset + r
      local item = self.data[idx]
      row.item = item
      if item then
        row:Show()
        opts.render(row, item, idx)
      else
        row:Hide()
      end
      end
    end
    if n == 0 then self.emptyText:Show() else self.emptyText:Hide() end
    if n > self.rowsN then
      self.pos:SetText(string.format("%d-%d / %d", self.offset + 1, math.min(n, self.offset + self.rowsN), n))
      self.up:Show() self.down:Show()
      self.up:SetActiveEnabled(self.offset > 0)
      self.down:SetActiveEnabled(self.offset < maxOff)
    else
      self.pos:SetText(n > 0 and tostring(n) or "")
      self.up:Hide() self.down:Hide()
    end
  end
  -- show only the first n of the created rows (used by the side window, which changes height)
  function lst:SetVisibleRows(n)
    n = math.max(1, math.min(n, #self.rows))
    self.rowsN = n
    for r, row in ipairs(self.rows) do if r > n then row:Hide() end end
    self:SetHeight(headerH + n * self.rowH + 4)
    self:Render()
  end
  function lst:SetData(data, keepOffset)
    self.data = data or {}
    if not keepOffset then self.offset = 0 end
    self:Render()
  end
  function lst:SetEmptyText(t) self.emptyText:SetText(t or "") end
  lst.up:SetScript("OnClick", function() lst.offset = lst.offset - lst.rowsN lst:Render() end)
  lst.down:SetScript("OnClick", function() lst.offset = lst.offset + lst.rowsN lst:Render() end)
  lst:SetScript("OnMouseWheel", function(self, delta)
    self.offset = self.offset - delta * 3
    self:Render()
  end)
  return lst
end

----------------------------------------------------------------------------------------------------
-- Timer readout (mini window instances, see DWD_Mini.lua)
----------------------------------------------------------------------------------------------------

function UI.refreshTimer()
  if not ui.frame then return end
  local c = Core.compute(GetTime())
  for _, inst in ipairs(DWD.Mini.instances) do
    if not inst.preview or inst.root:IsShown() then DWD.Mini.refresh(inst, c) end
  end
  if DWD.Extras and DWD.Extras.refreshXPBar then DWD.Extras.refreshXPBar() end
end

----------------------------------------------------------------------------------------------------
-- Pages (filled by DWD_Tabs.lua)
----------------------------------------------------------------------------------------------------

UI.pages = {}        -- name -> { frame = , refresh = fn, height = fn }
UI.activeTab = "history"

function UI.registerPage(name, page)
  UI.pages[name] = page
end

function UI.refreshPage()
  if not ui.expanded then return end
  local p = UI.pages[UI.activeTab]
  if p and p.refresh then p.refresh() end
end

function UI.refreshAll()
  UI.refreshTimer()
  UI.refreshPage()
end

----------------------------------------------------------------------------------------------------
-- Position: the top-left corner is fixed, so the window always grows downwards
----------------------------------------------------------------------------------------------------

local function anchorTopLeft(left, top)
  local f = ui.frame
  f:ClearAllPoints()
  f:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left, top)
  DB.ensure().position = { left = left, top = top }
  ui.anchored = true
end

-- converts whatever anchor the frame has into TOPLEFT (returns false while the frame has no position yet)
function UI.normalizeAnchor()
  local f = ui.frame
  if not f or not f.GetLeft then return false end
  local left, top = f:GetLeft(), f:GetTop()
  if not left or not top then return false end
  anchorTopLeft(left, top)
  return true
end

function UI.restorePosition()
  local f = ui.frame
  local p = DWDDB and DWDDB.position
  f:ClearAllPoints()
  if type(p) == "table" and type(p.left) == "number" and type(p.top) == "number" then
    anchorTopLeft(p.left, p.top)
    return
  end
  ui.anchored = false
  if type(p) == "table" and type(p.point) == "string" and type(p.relPoint) == "string"
      and type(p.x) == "number" and type(p.y) == "number" then
    f:SetPoint(p.point, UIParent, p.relPoint, p.x, p.y)     -- v0.1 / v0.2 position
  else
    f:SetPoint("TOP", UIParent, "CENTER", 0, 150)
  end
  UI.normalizeAnchor()
end

function UI.applyScale()
  local f = ui.frame
  if not f then return end
  local new = (DB.settings().scale or 100) / 100
  local old = f:GetScale() or 1
  local p = DWDDB and DWDDB.position
  f:SetScale(new)
  if ui.anchored and type(p) == "table" and type(p.left) == "number" and old > 0 and new > 0 then
    anchorTopLeft(p.left * old / new, p.top * old / new)     -- keep the same spot on screen
  end
end

----------------------------------------------------------------------------------------------------
-- Layout
----------------------------------------------------------------------------------------------------

local function inset()
  return Style.isClassic() and 11 or 1
end
UI.inset = inset

function UI.sideWanted()
  return ui.expanded and UI.activeTab == "compare" and DB.settings().advancedCompare and ui.frame:IsShown()
end

function UI.layout()
  local f = ui.frame
  if not f then return end
  local s = DB.settings()
  local pad = inset()
  local innerW = ui.expanded and UI.EXP_W or s.miniWidth

  ui.miniRoot:ClearAllPoints()
  ui.miniRoot:SetPoint("TOPLEFT", f, "TOPLEFT", pad, -pad)
  ui.miniRoot:SetWidth(innerW)
  local mh = DWD.Mini.layout(ui.mini, innerW)
  ui.miniRoot:SetHeight(mh)
  local h = mh + 6

  for _, p in pairs(UI.pages) do
    if p.frame then p.frame:Hide() end
  end
  if ui.expanded then
    ui.tabs:Show()
    ui.content:Show()
    local ph = UI.PAGE_H[UI.activeTab] or 340
    local p = UI.pages[UI.activeTab]
    if p and p.height then ph = p.height() end
    ui.content:SetHeight(ph)
    if p and p.frame then p.frame:Show() end
    h = h + UI.TAB_H + 4 + ph + 6
    ui.mini.expand:SetLabel("-")
  else
    ui.tabs:Hide()
    ui.content:Hide()
    ui.mini.expand:SetLabel("+")
  end
  f:SetSize(innerW + pad * 2, h + pad * 2)

  -- advanced details window (right of DWD, same height)
  if ui.side then
    if UI.sideWanted() then
      ui.side:SetHeight(h + pad * 2)
      ui.side:Show()
      if ui.side.onLayout then ui.side.onLayout(h + pad * 2) end
    else
      ui.side:Hide()
    end
  end
  if DWD.Extras and DWD.Extras.layoutXPBar then DWD.Extras.layoutXPBar() end
end

function UI.setExpanded(v)
  ui.expanded = v and true or false
  UI.layout()
  UI.refreshAll()
end

function UI.selectTab(name)
  UI.activeTab = name
  if ui.tabs then ui.tabs:Select(name) end
  UI.layout()
  UI.refreshPage()
end

----------------------------------------------------------------------------------------------------
-- Window
----------------------------------------------------------------------------------------------------

function UI.applyLockState()
  local locked = DB.settings().locked
  for _, inst in ipairs(DWD.Mini.instances) do
    inst.el.lock:SetVariant(locked and "amber" or "slate")
  end
end

function UI.setLocked(v)
  DB.settings().locked = v and true or false
  UI.applyLockState()
end

function UI.show(show)
  if not ui.frame then return end
  DB.settings().shown = show and true or false
  if DWD.Extras and DWD.Extras.updateVisibility then
    DWD.Extras.updateVisibility()
  elseif show then
    ui.frame:Show()
  else
    ui.frame:Hide()
  end
  if show then UI.layout() UI.refreshAll() end
end

-- "/dwd" in the title bar: a little joke for the people around you
function UI.easterEgg()
  local cls = Core.readString(UnitClass, "player") or "?"
  local msg = "i am a noob " .. cls
  local send = (C_ChatInfo and C_ChatInfo.SendChatMessage) or SendChatMessage
  if send then pcall(send, msg, "SAY") end
end

-- actions from DWD.lua: { start = fn, stop = fn, save = fn(name), discard = fn, defaultName = fn }
function UI.create(actions)
  if ui.frame then return ui.frame end
  UI.actions = actions
  local template = BackdropTemplateMixin and "BackdropTemplate" or nil
  local f = Style.panel("Frame", "DWDMainFrame", UIParent, "app", template)
  f:SetSize(UI.EXP_W, 170)
  f:SetPoint("CENTER")
  f:SetFrameStrata("DIALOG")
  f:SetMovable(true)
  f:EnableMouse(true)
  f:RegisterForDrag("LeftButton")
  f:SetScript("OnDragStart", function(self)
    if DB.settings().locked or (DWD.Tour and DWD.Tour.active) then return end
    self:StartMoving()
  end)
  f:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing()
    UI.normalizeAnchor()
  end)
  f:SetClampedToScreen(true)
  f:Hide()
  -- Intentionally NOT registered in UISpecialFrames so ESCAPE never closes DWD.
  ui.frame = f

  -- the mini window block (timer)
  ui.miniRoot = CreateFrame("Frame", nil, f)
  ui.mini = DWD.Mini.build(ui.miniRoot, { actions = {
    start = actions.start, stop = actions.stop, slash = UI.easterEgg,
  } })
  local m = ui.mini
  m.close:SetScript("OnClick", function() UI.show(false) end)
  m.close:SetTooltip("Hide the window (/dwd shows it again)")
  m.expand:SetScript("OnClick", function() UI.setExpanded(not ui.expanded) end)
  m.expand:SetTooltip(function()
    return ui.expanded and L["Minimize"] or L["Expand: history, compare, settings"]
  end)
  m.el.lock:SetTooltip(function()
    return DB.settings().locked and L["Unlock window position"] or L["Lock window position"]
  end)
  m.el.lock:SetScript("OnClick", function()
    local v = not DB.settings().locked
    UI.setLocked(v)
    UI.say(v and L["Window locked."] or L["Window unlocked."])
    if UI.activeTab == "settings" then UI.refreshPage() end
  end)
  -- shortcuts used by the tour and older code
  ui.closeBtn, ui.expandBtn, ui.lockBtn = m.close, m.expand, m.el.lock
  ui.startBtn, ui.stopBtn = m.el.start, m.el.stop
  ui.titleText, ui.slashTag, ui.headerIcon = m.el.title, m.el.slash, m.el.icon
  ui.timeBlock, ui.killsBlock, ui.statusText = m.el.time, m.el.kills, m.el.status
  ui.clockText, ui.detailText, ui.totalText, ui.hintText = m.el.clock, m.el.detail, m.el.total, m.el.hint

  -- Tabs + page area (expanded only)
  ui.tabs = UI.tabBar(f, {
    { key = "History", value = "history" },
    { key = "Compare", value = "compare" },
    { key = "Settings", value = "settings" },
  }, 110, UI.TAB_H, function(v) UI.selectTab(v) end)
  ui.tabs:SetPoint("TOPLEFT", ui.miniRoot, "BOTTOMLEFT", 6, -6)

  ui.content = Style.panel("Frame", nil, f, "well")
  ui.content:SetPoint("TOPLEFT", ui.tabs, "BOTTOMLEFT", 0, -4)
  ui.content:SetPoint("RIGHT", ui.miniRoot, "RIGHT", -6, 0)
  ui.content:SetHeight(340)
  ui.tabs:Select(UI.activeTab)

  -- advanced details window (filled by DWD_Tabs.lua)
  ui.side = Style.panel("Frame", "DWDSideFrame", f, "app", template)
  ui.side:SetPoint("TOPLEFT", f, "TOPRIGHT", 4, 0)
  ui.side:SetWidth(UI.SIDE_W)
  ui.side:EnableMouse(true)
  ui.side:Hide()

  UI.buildPopup()

  Style.onSkinChanged(function() UI.layout() end)
  UI.layout()
  return f
end

-- page frame inside the content area
function UI.newPage(name)
  local p = CreateFrame("Frame", nil, ui.content)
  p:SetAllPoints(ui.content)
  p:Hide()
  return p
end

----------------------------------------------------------------------------------------------------
-- Name popup: STOP -> name -> SAVE (saves and starts fresh). Also used to rename history entries.
----------------------------------------------------------------------------------------------------

function UI.buildPopup()
  local template = BackdropTemplateMixin and "BackdropTemplate" or nil
  local p = Style.panel("Frame", "DWDNamePopup", ui.frame, "app", template)
  p:SetSize(340, 118)
  p:SetPoint("TOP", ui.frame, "TOP", 0, -30)
  p:SetFrameLevel(ui.frame:GetFrameLevel() + 40)
  p:EnableMouse(true)
  p:Hide()
  ui.popup = p

  p.title = Style.text(p, 13, "amberText")
  p.title:SetPoint("TOPLEFT", p, "TOPLEFT", 16, -16)
  p.sub = Style.text(p, 10, "textMuted")
  p.sub:SetPoint("TOPLEFT", p.title, "BOTTOMLEFT", 0, -3)
  p.sub:SetPoint("RIGHT", p, "RIGHT", -16, 0)
  p.sub:SetJustifyH("LEFT")

  local eb = Style.panel("EditBox", nil, p, "track")
  eb.noOpacity = true
  Style.applyPanel(eb)
  eb:SetPoint("TOPLEFT", p, "TOPLEFT", 16, -52)
  eb:SetPoint("TOPRIGHT", p, "TOPRIGHT", -16, -52)
  eb:SetHeight(22)
  eb:SetAutoFocus(false)
  eb:SetMaxLetters(48)
  eb:SetTextInsets(6, 6, 0, 0)
  eb:SetFont(STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF", 12, "")
  eb:SetTextColor(1, 1, 1, 1)
  p.edit = eb

  p.save = UI.button(p, 90, 22, "SAVE", "emerald")
  p.save:SetPoint("BOTTOMLEFT", p, "BOTTOMLEFT", 16, 14)
  p.discard = UI.button(p, 110, 22, "DISCARD", "dangerHover")
  p.discard:SetPoint("LEFT", p.save, "RIGHT", 6, 0)
  p.later = UI.button(p, 80, 22, "Later", "slate")
  p.later:SetPoint("BOTTOMRIGHT", p, "BOTTOMRIGHT", -16, 14)

  local function doSave()
    local name = (eb:GetText() or ""):gsub("^%s+", ""):gsub("%s+$", "")
    if name == "" then name = p.defaultName or "?" end
    if p.mode == "rename" then
      DB.renameRecord(p.recordId, name)
      p:Hide()
      UI.refreshPage()
    else
      p:Hide()
      UI.actions.save(name)
    end
  end
  p.save:SetScript("OnClick", doSave)
  eb:SetScript("OnEnterPressed", doSave)
  eb:SetScript("OnEscapePressed", function(self) self:ClearFocus() p:Hide() end)
  p.later:SetScript("OnClick", function() eb:ClearFocus() p:Hide() end)
  p.discard:SetScript("OnClick", function(self)
    local now = GetTime()
    if self.armedAt and now - self.armedAt < 4 then
      self.armedAt = nil
      UI.lt(self, "DISCARD")
      p:Hide()
      UI.actions.discard()
    else
      self.armedAt = now
      UI.lt(self, "Sure? Click again")
    end
  end)
  p:SetScript("OnHide", function()
    eb:ClearFocus()
    p.discard.armedAt = nil
    UI.lt(p.discard, "DISCARD")
  end)
end

-- mode "save": name for the stopped session. focus = put the cursor in the text field.
function UI.openSavePopup(focus)
  local p = ui.popup
  if not p then return end
  p.mode = "save"
  p.defaultName = UI.actions.defaultName()
  UI.lt(p.title, "Save session")
  UI.lt(p.sub, "Give it a name. SAVE keeps it in the history and starts a fresh session.")
  UI.lt(p.save, "SAVE")
  UI.lt(p.later, "Later")
  p.discard:Show()
  p.edit:SetText(p.defaultName)
  p:Show()
  if focus then
    p.edit:SetFocus()
    p.edit:HighlightText()
  end
end

function UI.openRenamePopup(rec)
  local p = ui.popup
  if not p or not rec or rec.live then return end
  p.mode = "rename"
  p.recordId = rec.id
  p.defaultName = rec.name or UI.recordLabel(rec)
  UI.lt(p.title, "Rename session")
  UI.plain(p.sub, string.format("#%d · %s", rec.id, UI.date(rec.date)))
  UI.lt(p.save, "SAVE")
  UI.lt(p.later, "Cancel")
  p.discard:Hide()
  p.edit:SetText(p.defaultName)
  p:Show()
  p.edit:SetFocus()
  p.edit:HighlightText()
end
