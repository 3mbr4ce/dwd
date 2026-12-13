-- DWD: Ding When Done - formatting, live re-translation and the shared widgets
-- (label, button, checkbox, slider, tab bar, list). The window itself is in DWD_UI.lua.
local _, DWD = ...

local L = DWD.L
local Core, Style, DB = DWD.Core, DWD.Style, DWD.DB

local UI = {}
DWD.UI = UI
local ui = {}
DWD.ui = ui
UI.ui = ui

UI.VERSION = "0.4.0"
DWD.VERSION = UI.VERSION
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
  DWD.DB.settings().language = code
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

