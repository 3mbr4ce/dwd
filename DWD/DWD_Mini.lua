-- DWD: Ding When Done - the small window: time, kills left, one button. It is built by one function that also
-- makes the live preview in Settings > Small window. Every part can be hidden (miniHidden) and the rows can be
-- moved (miniOrder). Without logo, name, /dwd and lock the title bar goes away and + and X move into the body.
local _, DWD = ...

local L = DWD.L
local T, Core, DB, UI = DWD.Theme, DWD.Core, DWD.DB, DWD.UI
local ui = UI.ui

local Mini = {}
DWD.Mini = Mini

Mini.HEADER_ELEMENTS = { "icon", "title", "slash", "lock" }
Mini.ROWS = {
  readout = { "time", "kills", "status" },
  controls = { "button", "clock" },
  detail = { "detail", "total" },
  hint = { "hint" },
}
Mini.NAMES = {          -- English, shown translated
  icon = "Logo", title = "Name", slash = "/dwd", lock = "Lock button",
  time = "Time to next level", kills = "Kills left", status = "Status",
  button = "Start / Stop button", clock = "Session clock",
  detail = "Numbers", total = "XP of this session", hint = "Hint line",
}

local instances = {}
Mini.instances = instances

local function hiddenSet() return DB.settings().miniHidden end
local function fontScale() return (DB.settings().fontScale or 100) / 100 end

----------------------------------------------------------------------------------------------------
-- Build
----------------------------------------------------------------------------------------------------

-- a text that follows the setting "Text size"
local function text(parent, size, key, justify)
  local fs = T.text(parent, size, key, justify)
  fs.size = size
  return fs
end
local function resize(fs, size)
  size = size or fs.size
  if not fs:SetFont(T.FONT, size, "") then fs:SetFont(STANDARD_TEXT_FONT or T.FONT, size, "") end
end

local function lockButton(parent)
  local b = T.button(parent, "", 24, 24, "btn")
  local function bar(w, h, x, y)
    local t = b:CreateTexture(nil, "OVERLAY")
    t:SetSize(w, h)
    t:SetPoint("CENTER", x, y)
    return t
  end
  b.parts = { bar(10, 7, 0, -3), bar(2, 5, -3, 3), bar(2, 5, 3, 3), bar(8, 2, 0, 6) }
  function b:SetLocked(on)
    self.locked = on
    for _, t in ipairs(self.parts) do T.solid(t, on and "gold" or "ink") end
    self.parts[3]:SetShown(on and true or false)        -- an open lock has one side open
  end
  T.paint(function() b:SetLocked(b.locked) end)
  return b
end

-- root: the frame to build into. preview = the copy in the settings: its parts can be clicked and dragged
function Mini.build(root, preview)
  local inst = { root = root, preview = preview, el = {}, rows = {}, hot = {} }
  local el = inst.el

  local head = T.box(root, "head")
  inst.header = head
  T.see(head.bg)
  head.line = T.tex(head, "line", "BORDER")
  head.line:SetHeight(1) head.line:SetPoint("BOTTOMLEFT") head.line:SetPoint("BOTTOMRIGHT")
  el.icon = head:CreateTexture(nil, "ARTWORK")
  el.icon:SetTexture(T.MEDIA .. "Logo")
  el.title = text(head, 16, "gold")
  el.title:SetText("DWD")
  el.slash = text(head, 12.5, "dim")
  el.slash:SetText("/dwd")
  el.lock = lockButton(head)

  -- + and X stay when the title bar is hidden
  inst.close = T.closeButton(root, 24)
  inst.expand = T.button(root, "+", 24, 24, "btn")
  inst.close:SetFrameLevel(head:GetFrameLevel() + 5)
  inst.expand:SetFrameLevel(head:GetFrameLevel() + 5)

  inst.body = CreateFrame("Frame", nil, root)
  for name in pairs(Mini.ROWS) do
    local r = CreateFrame("Frame", nil, inst.body)
    r.name = name
    inst.rows[name] = r
  end
  local function block(key)
    local b = CreateFrame("Frame", nil, inst.rows.readout)
    b.caption = text(b, 12.5, "dim")
    b.caption:SetPoint("TOPLEFT")
    b.value = T.text(b, 26, key)
    b.value:SetPoint("TOPLEFT", b.caption, "BOTTOMLEFT", 0, -4)
    return b
  end
  el.time, el.kills = block("gold"), block("ink")
  el.status = text(inst.rows.readout, 12.5, "dim", "RIGHT")
  el.button = T.button(inst.rows.controls, "", nil, 28, "go")
  el.button.label.size = 12.5
  el.clock = text(inst.rows.controls, 12.5, "dim", "RIGHT")
  inst.sep = T.tex(inst.rows.detail, "line", "BORDER")
  inst.sep:SetHeight(1)
  inst.sep:SetPoint("TOPLEFT", 12, 0) inst.sep:SetPoint("TOPRIGHT", -12, 0)
  el.total = text(inst.rows.detail, 12.5, "up", "RIGHT")
  el.detail = text(inst.rows.detail, 12.5, "ink")
  el.hint = text(inst.rows.hint, 11.5, "dim")

  if preview then Mini.addHotspots(inst) end
  instances[#instances + 1] = inst
  return inst
end

function Mini.create()
  local f = UI.window("DWDMainFrame", "DIALOG")
  ui.frame = f
  f:SetSize(402, 170)
  f:RegisterForDrag("LeftButton")
  f:SetScript("OnDragStart", function(self)
    if DB.settings().locked or DWD.Tour.active then return end
    self:StartMoving()
  end)
  f:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() Mini.keepAnchor() end)
  -- closed by X or Escape: remember it. Not when a rule hides it, and not when the whole interface is hidden (Alt+Z)
  f:SetScript("OnHide", function(self) if not ui.ruleHide and not self:IsShown() then DB.settings().shown = false end end)
  T.onEscape(f, 3, function() Mini.show(false) end, nil, true)

  ui.miniRoot = CreateFrame("Frame", nil, f)
  ui.miniRoot:SetPoint("TOPLEFT", 1, -1)
  ui.miniRoot:SetPoint("TOPRIGHT", -1, -1)
  local m = Mini.build(ui.miniRoot, false)
  ui.mini = m
  m.close.onClick = function() Mini.show(false) end
  T.tip(m.close, function() return L["Close"], L["/dwd or the minimap button brings it back."] end)
  m.expand.onClick = function() UI.showBig() end
  T.tip(m.expand, function() return L["Big window"], L["Home, History, Compare and Settings."] end)
  m.el.lock.onClick = function()
    local v = not DB.settings().locked
    Mini.setLocked(v)
    UI.say(v and L["Window locked."] or L["Window unlocked."])
    UI.refresh()
  end
  T.tip(m.el.lock, function()
    if DB.settings().locked then return L["Locked"], L["Click to move the window again."] end
    return L["Lock"], L["You cannot move the window by accident."]
  end)
  m.el.button.onClick = UI.mainAction
  T.tip(m.el.button, function()
    local st = UI.now().state
    if st == "ready" then return L["Start"], L["Starts a session and remembers the XP you still need."] end
    if st == "running" then return L["Stop and save"], L["Stops the session and asks for a name."] end
    return L["Save session"], L["Gives it a name and keeps it in your history."]
  end)
end

-- Mini.show(true / false), or Mini.show() to toggle
function Mini.show(v)
  if not ui.frame then return end
  if v == nil then v = not ui.frame:IsShown() end
  DB.settings().shown = v and true or false
  if v then Mini.applyAll() end
  DWD.Extras.updateVisibility()
  UI.refreshAll()
end

function Mini.setLocked(v)
  DB.settings().locked = v and true or false
  for _, inst in ipairs(instances) do inst.el.lock:SetLocked(DB.settings().locked) end
end

----------------------------------------------------------------------------------------------------
-- Position: the top-left corner is fixed, so the window always grows downwards
----------------------------------------------------------------------------------------------------

local function anchorTopLeft(left, top)
  ui.frame:ClearAllPoints()
  ui.frame:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left, top)
  DB.ensure().position = { left = left, top = top }
  ui.anchored = true
end

-- turns whatever anchor the frame has into TOPLEFT (false while the frame has no position yet)
function Mini.keepAnchor()
  local left, top = ui.frame:GetLeft(), ui.frame:GetTop()
  if not left or not top then return false end
  anchorTopLeft(left, top)
  return true
end

function Mini.restorePosition()
  local f, p = ui.frame, DWDDB and DWDDB.position
  f:ClearAllPoints()
  if type(p) == "table" and type(p.left) == "number" and type(p.top) == "number" then return anchorTopLeft(p.left, p.top) end
  ui.anchored = false
  if type(p) == "table" and type(p.point) == "string" and type(p.relPoint) == "string"
      and type(p.x) == "number" and type(p.y) == "number" then
    f:SetPoint(p.point, UIParent, p.relPoint, p.x, p.y)     -- v0.1 / v0.2 position
  else f:SetPoint("TOP", UIParent, "CENTER", 0, 150) end
  Mini.keepAnchor()
end

function Mini.resetPosition()
  DB.ensure().position = nil
  Mini.restorePosition()
end

function Mini.setScale(new)
  local f = ui.frame
  if not f then return end
  local old, p = f:GetScale() or 1, DWDDB and DWDDB.position
  f:SetScale(new)
  if old ~= new and ui.anchored and type(p) == "table" and type(p.left) == "number" and old > 0 then
    anchorTopLeft(p.left * old / new, p.top * old / new)     -- keep the same spot on the screen
  end
end

----------------------------------------------------------------------------------------------------
-- Preview: click a part to hide it or bring it back, drag a row to move it
----------------------------------------------------------------------------------------------------

function Mini.addHotspots(inst)
  local function draggable(f, rowName)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", function() inst.dragging = rowName inst.rows[rowName]:SetAlpha(0.5) end)
    f:SetScript("OnDragStop", function()
      inst.dragging = nil
      inst.rows[rowName]:SetAlpha(1)
      Mini.dropRow(inst, rowName)
    end)
  end
  local rowOf = {}
  for rowName, list in pairs(Mini.ROWS) do
    for _, n in ipairs(list) do rowOf[n] = rowName end
    local r = inst.rows[rowName]
    r:EnableMouse(true)
    draggable(r, rowName)
  end
  for name in pairs(Mini.NAMES) do
    local target = inst.el[name]
    local hs = CreateFrame("Button", nil, rowOf[name] and inst.rows[rowOf[name]] or inst.header)
    hs:SetFrameLevel((hs:GetParent():GetFrameLevel() or 1) + 10)
    hs:SetPoint("TOPLEFT", target, "TOPLEFT", -3, 3)
    hs:SetPoint("BOTTOMRIGHT", target, "BOTTOMRIGHT", 3, -3)
    T.border(hs, "gold", "OVERLAY")
    for _, t in ipairs(hs.edges) do t:Hide() end
    hs:SetScript("OnEnter", function() for _, t in ipairs(hs.edges) do t:Show() end end)
    hs:SetScript("OnLeave", function() for _, t in ipairs(hs.edges) do t:Hide() end end)
    T.tip(hs, function()
      return L[Mini.NAMES[name]], hiddenSet()[name] and L["Hidden. Click to show it."] or L["Click to hide it."]
    end, "ANCHOR_TOP")
    hs:SetScript("OnClick", function()
      local h = hiddenSet()
      h[name] = (not h[name]) or nil
      if GameTooltip then GameTooltip:Hide() end
      Mini.applyAll()
    end)
    if rowOf[name] then draggable(hs, rowOf[name]) end
    inst.hot[name] = hs
  end
  inst.grips = {}
  for rowName, r in pairs(inst.rows) do
    local g = CreateFrame("Button", nil, r)
    g:SetSize(14, 20)
    for i = -1, 1 do
      local t = T.tex(g, "dim", "ARTWORK")
      t:SetSize(8, 1)
      t:SetPoint("CENTER", 0, i * 3)
    end
    T.hover(g)
    T.tip(g, function() return L["Move this row"], L["Hold the mouse button and drag it up or down."] end, "ANCHOR_LEFT")
    draggable(g, rowName)
    inst.grips[rowName] = g
  end
  -- + and X are always there: the preview shows them, but they do nothing
  inst.close:EnableMouse(false)
  inst.expand:EnableMouse(false)
end

-- after dragging, the row goes to the place nearest to the mouse
function Mini.dropRow(inst, rowName)
  if not GetCursorPosition then return end
  local _, cy = GetCursorPosition()
  cy = cy / (inst.body:GetEffectiveScale() or 1)
  local order = DB.settings().miniOrder
  local best, bestD, from
  for i, name in ipairs(order) do
    local r = inst.rows[name]
    if name == rowName then from = i end
    local top, h = r:GetTop(), r:GetHeight()
    if r:IsShown() and top and h then
      local d = math.abs(top - h / 2 - cy)
      if not bestD or d < bestD then best, bestD = i, d end
    end
  end
  if not best or not from or from == best then return end
  table.remove(order, from)
  table.insert(order, best, rowName)
  Mini.applyAll()
end

----------------------------------------------------------------------------------------------------
-- Layout
----------------------------------------------------------------------------------------------------

function Mini.headerVisible()
  local h = hiddenSet()
  for _, n in ipairs(Mini.HEADER_ELEMENTS) do if not h[n] then return true end end
  return false
end

-- places everything; returns the height
function Mini.layout(inst)
  local s = DB.settings()
  local h, preview, compact, el, k = s.miniHidden, inst.preview, s.miniCompact, inst.el, fontScale()
  local function vis(name) return preview or not h[name] end
  -- a hidden part is gone; in the preview it is only faint, so that it can be clicked back
  local function show(name)
    el[name]:SetShown(vis(name) and true or false)
    el[name]:SetAlpha((preview and h[name]) and 0.25 or 1)
    return vis(name)
  end
  for _, e in pairs(el) do
    for _, fs in ipairs({ e, e.caption, e.label }) do if type(fs) == "table" and fs.size then resize(fs, fs.size * k) end end
  end
  local num = s.numberSize
  inst.need = 0
  resize(el.time.value, num) resize(el.kills.value, num)

  local y, headerOn = 0, preview or Mini.headerVisible()
  inst.header:SetShown(headerOn)
  inst.header:ClearAllPoints() inst.close:ClearAllPoints() inst.expand:ClearAllPoints()
  if headerOn then
    local hh = compact and 30 or 38
    local b = compact and 20 or 24
    inst.header:SetPoint("TOPLEFT") inst.header:SetPoint("TOPRIGHT")
    inst.header:SetHeight(hh)
    inst.close:SetSize(b, b) inst.expand:SetSize(b, b) el.lock:SetSize(b, b)
    inst.close:SetPoint("RIGHT", inst.header, "RIGHT", -8, 0)
    inst.expand:SetPoint("RIGHT", inst.close, "LEFT", -8, 0)
    el.lock:ClearAllPoints()
    el.lock:SetPoint("RIGHT", inst.expand, "LEFT", -8, 0)
    show("lock")
    local x = 9
    el.icon:ClearAllPoints() el.title:ClearAllPoints() el.slash:ClearAllPoints()
    el.icon:SetSize(hh - 10, hh - 10)
    el.icon:SetPoint("LEFT", x, 0)
    if show("icon") then x = x + hh - 2 end
    el.title:SetPoint("LEFT", x, 0)
    if show("title") then x = x + math.ceil(el.title:GetStringWidth() or 36) + 9 end
    el.slash:SetPoint("LEFT", x, 0)
    show("slash")
    y = -hh
  else
    inst.close:SetSize(20, 20) inst.expand:SetSize(20, 20)
    inst.close:SetPoint("TOPRIGHT", inst.body, "TOPRIGHT", -6, -6)
    inst.expand:SetPoint("RIGHT", inst.close, "LEFT", -5, 0)
  end
  inst.body:ClearAllPoints()
  inst.body:SetPoint("TOPLEFT", inst.root, "TOPLEFT", 0, y)
  inst.body:SetPoint("TOPRIGHT", inst.root, "TOPRIGHT", 0, y)

  local gap = compact and 4 or 9
  local rowY, first = compact and -6 or -11, true
  for _, name in ipairs(s.miniOrder) do
    local r, any = inst.rows[name], false
    for _, n in ipairs(Mini.ROWS[name]) do if vis(n) then any = true end end
    r:SetShown(any)
    if any then
      local right = -12 - ((first and not headerOn) and 54 or 0)        -- room for + and X without a title bar
      local rowH
      if name == "readout" then
        rowH = math.ceil(12.5 * k + 4 + num)
        local x = 12
        el.time:ClearAllPoints() el.kills:ClearAllPoints() el.status:ClearAllPoints()
        el.time:SetPoint("TOPLEFT", x, 0)
        local tw = math.max(100, math.ceil(el.time.caption:GetStringWidth() or 100), math.ceil(num * 4))
        el.time:SetSize(tw, rowH)
        if show("time") then x = x + tw + 20 end
        el.kills:SetPoint("TOPLEFT", x, 0)
        local kw = math.max(60, math.ceil(el.kills.caption:GetStringWidth() or 60), math.ceil(num * 1.8))
        el.kills:SetSize(kw, rowH)
        if show("kills") then x = x + kw end
        el.status:SetPoint("TOPRIGHT", right, 0)
        if show("status") then x = x + 10 + math.ceil(el.status:GetStringWidth() or 60) end
        inst.need = x - right          -- big numbers and texts need this much room, whatever the Width setting says
      elseif name == "controls" then
        rowH = math.floor((compact and 24 or 28) * math.max(1, k) + 0.5)
        el.button:ClearAllPoints() el.clock:ClearAllPoints()
        el.button:SetPoint("LEFT", 12, 0)
        el.button:SetHeight(rowH)
        el.button:SetLabel(el.button.label:GetText() or "", true)
        el.clock:SetPoint("RIGHT", right, 0)
        show("button") show("clock")
      elseif name == "detail" then
        local pad = first and 0 or (compact and 5 or 9)
        rowH = pad + math.ceil(12.5 * k) + 1
        el.detail:ClearAllPoints() el.total:ClearAllPoints()
        el.total:SetPoint("TOPRIGHT", right, -pad)
        el.detail:SetPoint("TOPLEFT", 12, -pad)
        if show("total") then el.detail:SetPoint("RIGHT", el.total, "LEFT", -8, 0)
        else el.detail:SetPoint("RIGHT", r, "RIGHT", right, 0) end
        show("detail")
        inst.sep:SetShown(not first)
      else
        rowH = math.ceil(11.5 * k) + 1
        el.hint:ClearAllPoints()
        el.hint:SetPoint("LEFT", 12, 0)
        el.hint:SetPoint("RIGHT", r, "RIGHT", right, 0)
        show("hint")
      end
      if first and not headerOn then rowH = math.max(rowH, 20) end
      r:ClearAllPoints()
      r:SetPoint("TOPLEFT", inst.body, "TOPLEFT", 0, rowY)
      r:SetPoint("TOPRIGHT", inst.body, "TOPRIGHT", 0, rowY)
      r:SetHeight(rowH)
      if inst.grips then
        inst.grips[name]:ClearAllPoints()
        inst.grips[name]:SetPoint("RIGHT", r, "LEFT", -5, 0)
      end
      rowY, first = rowY - rowH - gap, false
    end
  end
  local bodyH = math.max(32, -rowY - gap + (compact and 6 or 11))
  inst.body:SetHeight(bodyH)
  inst.height = -y + bodyH
  return inst.height
end

-- places all copies again: after a change of settings, language or state
function Mini.applyAll()
  local w = DB.settings().miniWidth
  local c = UI.now()
  for _, inst in ipairs(instances) do
    Mini.refresh(inst, c)
    local height = Mini.layout(inst)
    local w = math.max(w, inst.need)
    if inst.preview then inst.root:SetSize(w, height)
    else
      ui.miniRoot:SetHeight(height)
      ui.frame:SetSize(w + 2, height + 2)
    end
  end
  DWD.Extras.layoutXPBar()
end

----------------------------------------------------------------------------------------------------
-- Values
----------------------------------------------------------------------------------------------------

function Mini.refresh(inst, c)
  local el = inst.el
  local state = c.state
  el.time.caption:SetText(L["Time to next level"])
  el.kills.caption:SetText(L["Kills left"])
  local label, color = UI.status(c)
  el.status:SetText(label)
  T.setColor(el.status, color)

  el.time.value:SetText(state == "levelup" and L["Ding!"] or c.timeLeft and UI.duration(c.timeLeft) or "--:--")
  el.kills.value:SetText(c.killsLeft and state ~= "levelup" and tostring(c.killsLeft) or "--")
  el.clock:SetText(string.format(L["Session %s"], UI.duration(c.elapsed)))

  -- the button, as wide as its text
  local text = UI.mainLabel(c)
  if el.button.label:GetText() ~= text then el.button:SetLabel(text, true) end
  el.button:SetEnabledLook(inst.preview or UI.mainEnabled(c))

  local detail = ""
  if state == "ready" then
    if c.xpLeft then detail = string.format(L["%s XP left to the next level"], UI.int(c.xpLeft)) end
  elseif c.xpPerMin then
    detail = string.format(L["%s XP/min · %s XP/kill · %d kills"], UI.int(c.xpPerMin), UI.int(c.xpPerKill), c.kills)
  else
    detail = string.format(L["%d kills · %s XP left"], c.kills, UI.int(c.xpLeft or 0))
  end
  el.detail:SetText(detail)
  el.total:SetText(state == "ready" and "" or UI.int(c.xpGained) .. " XP")
  local hint = UI.hint(c)
  if hint == "" and c.xpLeft and state == "running" then
    hint = string.format(L["%s XP left to the next level"], UI.int(c.xpLeft))
  end
  el.hint:SetText(hint)
end

function Mini.refreshAll()
  local c = UI.now()
  for _, inst in ipairs(instances) do
    if inst.root:IsVisible() or not inst.preview then Mini.refresh(inst, c) end
  end
end
