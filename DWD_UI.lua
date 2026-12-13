-- DWD: Ding When Done - main window, position, layout, name popup
--
-- Minimized (default): the timer window. "+" in the header expands it to the big window:
-- timer on top, below it the tabs History | Compare | Settings. "-" shrinks it back.
local _, DWD = ...

local L = DWD.L
local Core, Style, DB = DWD.Core, DWD.Style, DWD.DB
local UI = DWD.UI
local ui = UI.ui

----------------------------------------------------------------------------------------------------
-- Timer readout (mini window instances, see DWD_Mini.lua)
----------------------------------------------------------------------------------------------------

function UI.refreshTimer()
  if not ui.frame then return end
  local c = (DWD.Demo and DWD.Demo.on) and DWD.Demo.compute() or Core.compute(GetTime())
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
  local innerW = ui.expanded and math.max(UI.EXP_W, s.expWidth or UI.EXP_W) or s.miniWidth

  ui.miniRoot:ClearAllPoints()
  ui.miniRoot:SetPoint("TOPLEFT", f, "TOPLEFT", pad, -pad)
  ui.miniRoot:SetWidth(innerW)
  local mh = DWD.Mini.layout(ui.mini, innerW, ui.expanded)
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
    ph = ph + math.max(0, s.expExtraH or 0)
    ui.content:SetHeight(ph)
    if p and p.onResize then p.onResize(innerW, ph) end
    if p and p.frame then p.frame:Show() end
    h = h + UI.TAB_H + 4 + ph + 6
    ui.mini.expand:SetLabel("-")
  else
    ui.tabs:Hide()
    ui.content:Hide()
    ui.mini.expand:SetLabel("+")
  end
  if ui.grip then
    if ui.expanded then ui.grip:Show() else ui.grip:Hide() end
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

-- show(true / false), or show() to toggle
function UI.show(show)
  if not ui.frame then return end
  if show == nil then show = not ui.frame:IsShown() end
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
  -- ESC closes DWD like any game window
  if UISpecialFrames then table.insert(UISpecialFrames, "DWDMainFrame") end
  f:SetScript("OnHide", function()
    -- hidden by X / ESC (not by a visibility rule): remember it
    if not ui.ruleHide then DB.settings().shown = false end
    if ui.popup then ui.popup:Hide() end
  end)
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
  UI.buildGrip()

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
      if C_Timer and C_Timer.After then
        C_Timer.After(4, function()
          if self.armedAt == now then self.armedAt = nil UI.lt(self, "DISCARD") end
        end)
      end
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

----------------------------------------------------------------------------------------------------
-- Resize grip (big window only): wider and taller, saved in the settings
----------------------------------------------------------------------------------------------------

UI.MAX_W, UI.MAX_EXTRA_H = 1100, 600

function UI.buildGrip()
  local g = CreateFrame("Button", nil, ui.frame)
  g:SetSize(16, 16)
  g:SetPoint("BOTTOMRIGHT", ui.frame, "BOTTOMRIGHT", -3, 3)
  g:SetFrameLevel(ui.frame:GetFrameLevel() + 20)
  g:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
  g:SetHighlightTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight")
  g:SetPushedTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Down")
  g:Hide()
  g:SetScript("OnMouseDown", function(self, button)
    if button and button ~= "LeftButton" then return end
    local s = DB.settings()
    local x, y = GetCursorPosition()
    self.start = { x = x, y = y, w = math.max(UI.EXP_W, s.expWidth), h = s.expExtraH,
                   scale = ui.frame:GetEffectiveScale() or 1 }
    self:SetScript("OnUpdate", function(me)
      local st = me.start
      if not st then return end
      local cx, cy = GetCursorPosition()
      local dw = (cx - st.x) / st.scale
      local dh = (st.y - cy) / st.scale
      local w = math.floor(math.max(UI.EXP_W, math.min(UI.MAX_W, st.w + dw)))
      local h = math.floor(math.max(0, math.min(UI.MAX_EXTRA_H, st.h + dh)))
      if w ~= s.expWidth or h ~= s.expExtraH then
        s.expWidth, s.expExtraH = w, h
        UI.layout()
      end
    end)
  end)
  g:SetScript("OnMouseUp", function(self)
    self.start = nil
    self:SetScript("OnUpdate", nil)
    UI.refreshPage()
  end)
  g:SetScript("OnEnter", function(self)
    if GameTooltip then
      GameTooltip:SetOwner(self, "ANCHOR_TOP")
      GameTooltip:SetText(L["Drag to resize. Double-click: default size."], 1, 1, 1, 1, true)
      GameTooltip:Show()
    end
  end)
  g:SetScript("OnLeave", function(self)
    if GameTooltip and GameTooltip.IsOwned and GameTooltip:IsOwned(self) then GameTooltip:Hide() end
  end)
  g:SetScript("OnDoubleClick", function()
    local s = DB.settings()
    s.expWidth, s.expExtraH = UI.EXP_W, 0
    UI.layout()
  end)
  ui.grip = g
end
