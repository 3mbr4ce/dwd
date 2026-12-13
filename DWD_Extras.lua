-- DWD: Ding When Done - XP bar, visibility rules (combat / resting / fade), minimap button
local _, DWD = ...

local L = DWD.L
local Core, Style, DB, UI = DWD.Core, DWD.Style, DWD.DB, DWD.UI
local ui = UI.ui

local Extras = {}
DWD.Extras = Extras

----------------------------------------------------------------------------------------------------
-- XP bar: segmented, no text, tooltip on hover. Attached under the DWD window.
----------------------------------------------------------------------------------------------------

local MAX_SEGMENTS = 20
local XP_COLORS = {
  purple = { 0.58, 0.10, 0.62 },
  emerald = { 0.063, 0.725, 0.506 },
  amber = { 0.961, 0.620, 0.043 },
  blue = { 0.20, 0.50, 1.00 },
}

local function barColor()
  local key = DB.settings().xpColor
  if key == "class" and UnitClass then
    local ok, _, token = pcall(UnitClass, "player")
    local c = ok and token and RAID_CLASS_COLORS and RAID_CLASS_COLORS[token]
    if c then return { c.r, c.g, c.b } end
    key = "purple"
  end
  return XP_COLORS[key] or XP_COLORS.purple
end

local function buildXPBar()
  local bar = CreateFrame("Frame", "DWDXPBar", ui.frame)
  bar:EnableMouse(true)
  bar.segs = {}
  for i = 1, MAX_SEGMENTS do
    local sg = CreateFrame("Frame", nil, bar)
    sg.bg = sg:CreateTexture(nil, "BACKGROUND")
    sg.bg:SetAllPoints()
    sg.rested = sg:CreateTexture(nil, "BORDER")
    sg.fill = sg:CreateTexture(nil, "ARTWORK")
    sg.session = sg:CreateTexture(nil, "OVERLAY")
    bar.segs[i] = sg
  end
  bar:SetScript("OnEnter", function(self)
    if not GameTooltip then return end
    local xp, max = Core.readXP()
    if DWD.Demo and DWD.Demo.on then xp, max = 41230, 66500 end
    GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
    if not xp or not max or max <= 0 then
      GameTooltip:SetText(L["XP not readable right now"], 1, 1, 1)
    else
      GameTooltip:SetText(string.format(L["Level %s: %s / %s XP (%s%%)"], tostring(Core.readLevel() or "?"),
        UI.int(xp), UI.int(max), UI.num(xp / max * 100)), 1, 0.82, 0)
      GameTooltip:AddLine(string.format(L["%s XP to the next level"], UI.int(max - xp)), 1, 1, 1)
      local ok, rested = pcall(GetXPExhaustion)
      if ok and type(rested) == "number" and not Core.isSecret(rested) and rested > 0 then
        GameTooltip:AddLine(string.format(L["Rested: %s XP"], UI.int(rested)), 0.4, 0.6, 1)
      end
      if Core.S.state ~= "ready" then
        GameTooltip:AddLine(string.format(L["This session: +%s XP"], UI.int(Core.S.xpGained)), 0.2, 0.83, 0.6)
      end
    end
    GameTooltip:Show()
  end)
  bar:SetScript("OnLeave", function(self)
    if GameTooltip and GameTooltip.IsOwned and GameTooltip:IsOwned(self) then GameTooltip:Hide() end
  end)
  ui.xpbar = bar
  return bar
end

-- position of [a, b] (fractions of the level) inside segment [s0, s1] of pixel width w
local function span(tex, sg, a, b, s0, s1, w)
  local lo, hi = math.max(a, s0), math.min(b, s1)
  if hi <= lo then tex:Hide() return end
  local x = (lo - s0) / (s1 - s0) * w
  local width = (hi - lo) / (s1 - s0) * w
  tex:ClearAllPoints()
  tex:SetPoint("TOPLEFT", sg, "TOPLEFT", x, 0)
  tex:SetPoint("BOTTOMLEFT", sg, "BOTTOMLEFT", x, 0)
  tex:SetWidth(math.max(1, width))
  tex:Show()
end

function Extras.layoutXPBar()
  local bar = ui.xpbar
  if not bar or not ui.frame then return end
  local s = DB.settings()
  if not s.xpBar then bar:Hide() return end
  local n = math.max(1, math.min(MAX_SEGMENTS, s.xpSegments))
  local w = s.xpWidth > 0 and s.xpWidth or ui.frame:GetWidth()
  local h, gap = s.xpHeight, s.xpGap
  bar:ClearAllPoints()
  bar:SetPoint("TOPLEFT", ui.frame, "BOTTOMLEFT", 0, -3)
  bar:SetSize(w, h)
  local segW = (w - gap * (n - 1)) / n
  for i, sg in ipairs(bar.segs) do
    if i <= n then
      sg:ClearAllPoints()
      sg:SetPoint("TOPLEFT", bar, "TOPLEFT", (i - 1) * (segW + gap), 0)
      sg:SetSize(segW, h)
      sg.w = segW
      sg:Show()
    else
      sg:Hide()
    end
  end
  bar.n = n
  bar:Show()
  Extras.refreshXPBar()
end

function Extras.refreshXPBar()
  local bar = ui.xpbar
  if not bar or not bar:IsShown() or not bar.n then return end
  local s = DB.settings()
  local col = barColor()
  if DWD.Demo and DWD.Demo.on then
    local f, r, from = DWD.Demo.xpBar()
    for i = 1, bar.n do
      local sg = bar.segs[i]
      local s0, s1 = (i - 1) / bar.n, i / bar.n
      sg.bg:SetColorTexture(0, 0, 0, 0.55)
      sg.fill:SetColorTexture(col[1], col[2], col[3], 1)
      sg.rested:SetColorTexture(col[1], col[2], col[3], 0.35)
      sg.session:SetColorTexture(1, 1, 1, 0.28)
      span(sg.fill, sg, 0, f, s0, s1, sg.w)
      if s.xpRested then span(sg.rested, sg, f, r, s0, s1, sg.w) else sg.rested:Hide() end
      if s.xpSession then span(sg.session, sg, from, f, s0, s1, sg.w) else sg.session:Hide() end
    end
    return
  end
  local xp, max = Core.readXP()
  local frac = (xp and max and max > 0) and xp / max or 0
  local restedTo = frac
  if s.xpRested and xp and max and max > 0 then
    local ok, rested = pcall(GetXPExhaustion)
    if ok and type(rested) == "number" and not Core.isSecret(rested) then
      restedTo = math.min(1, (xp + rested) / max)
    end
  end
  local sessFrom
  local S = Core.S
  if s.xpSession and S.state ~= "ready" and xp and max and max > 0 then
    if S.startXP and S.startMax == max then sessFrom = S.startXP / max else sessFrom = 0 end
  end
  local n = bar.n
  for i = 1, n do
    local sg = bar.segs[i]
    local s0, s1 = (i - 1) / n, i / n
    sg.bg:SetColorTexture(0, 0, 0, 0.55)
    sg.fill:SetColorTexture(col[1], col[2], col[3], 1)
    sg.rested:SetColorTexture(col[1], col[2], col[3], 0.35)
    sg.session:SetColorTexture(1, 1, 1, 0.28)
    span(sg.fill, sg, 0, frac, s0, s1, sg.w)
    span(sg.rested, sg, frac, restedTo, s0, s1, sg.w)
    if sessFrom then span(sg.session, sg, sessFrom, frac, s0, s1, sg.w) else sg.session:Hide() end
  end
end

----------------------------------------------------------------------------------------------------
-- Visibility: combat / resting / fade when the mouse is away
----------------------------------------------------------------------------------------------------

Extras.inCombat = false

function Extras.updateVisibility()
  local f = ui.frame
  if not f then return end
  local s = DB.settings()
  local want = s.shown
  if want and s.visibility == "hideCombat" and Extras.inCombat then want = false end
  if want and s.visibility == "onlyCombat" and not Extras.inCombat then want = false end
  if want and s.hideResting and IsResting and IsResting() then want = false end
  if (DWD.Tour and DWD.Tour.active) or (ui.popup and ui.popup:IsShown()) then want = true end
  if want then
    if not f:IsShown() then f:Show() UI.layout() UI.refreshAll() end
  else
    ui.ruleHide = true
    f:Hide()
    ui.ruleHide = false
  end
  Extras.applyFade(true)
end

local fadeAcc = 0
function Extras.applyFade(force)
  local f = ui.frame
  if not f then return end
  local s = DB.settings()
  local alpha = 1
  if s.fadeIdle and not (DWD.Tour and DWD.Tour.active) then
    local over = (f.IsMouseOver and f:IsMouseOver())
      or (ui.side and ui.side:IsShown() and ui.side.IsMouseOver and ui.side:IsMouseOver())
      or (ui.xpbar and ui.xpbar:IsShown() and ui.xpbar.IsMouseOver and ui.xpbar:IsMouseOver())
      or (ui.popup and ui.popup:IsShown())
    if not over then alpha = (s.idleAlpha or 40) / 100 end
  end
  if force or f.dwdAlpha ~= alpha then
    f.dwdAlpha = alpha
    f:SetAlpha(alpha)
  end
end

-- called from the main OnUpdate (4x per second)
function Extras.tick()
  Extras.applyFade(false)
end

----------------------------------------------------------------------------------------------------
-- Minimap button (no library needed)
----------------------------------------------------------------------------------------------------

-- one live line for the minimap tooltip
function Extras.liveLine()
  local c = (DWD.Demo and DWD.Demo.on) and DWD.Demo.compute() or Core.compute(GetTime())
  if c.state == "running" then
    return string.format(L["Running %s · %s XP · %s to level"], UI.duration(c.elapsed), UI.int(c.xpGained),
      c.timeLeft and UI.duration(c.timeLeft) or "--:--")
  elseif c.state == "stopped" or c.state == "levelup" then
    return string.format(L["Not saved yet: %s XP in %s"], UI.int(c.xpGained), UI.duration(c.elapsed))
  end
  return string.format(L["Ready · %d sessions saved"], #DB.history())
end

local function placeMinimapButton()
  local b = ui.minimapButton
  if not b then return end
  local a = math.rad(DB.settings().minimapAngle or 220)
  local r = ((Minimap:GetWidth() or 140) / 2) + 10
  b:ClearAllPoints()
  b:SetPoint("CENTER", Minimap, "CENTER", math.cos(a) * r, math.sin(a) * r)
end

local function buildMinimapButton()
  if not Minimap then return end
  local b = CreateFrame("Button", "DWDMinimapButton", Minimap)
  b:SetSize(31, 31)
  b:SetFrameStrata("MEDIUM")
  b:SetFrameLevel(8)
  b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  b:RegisterForDrag("LeftButton")
  b:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
  local bg = b:CreateTexture(nil, "BACKGROUND")
  bg:SetTexture("Interface\\Minimap\\UI-Minimap-Background")
  bg:SetSize(20, 20)
  bg:SetPoint("TOPLEFT", 7, -5)
  local icon = b:CreateTexture(nil, "ARTWORK")
  icon:SetTexture(UI.MEDIA .. "Icon")
  icon:SetSize(18, 18)
  icon:SetPoint("TOPLEFT", 7, -6)
  local border = b:CreateTexture(nil, "OVERLAY")
  border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
  border:SetSize(53, 53)
  border:SetPoint("TOPLEFT")

  b:SetScript("OnClick", function(_, button)
    if button == "RightButton" then
      UI.show(true)
      UI.setExpanded(true)
      UI.selectTab("settings")
    else
      UI.show()
    end
  end)
  b:SetScript("OnDragStart", function(self)
    self:SetScript("OnUpdate", function()
      local mx, my = Minimap:GetCenter()
      local px, py = GetCursorPosition()
      local scale = Minimap:GetEffectiveScale()
      px, py = px / scale, py / scale
      DB.settings().minimapAngle = math.deg(math.atan2(py - my, px - mx)) % 360
      placeMinimapButton()
    end)
  end)
  b:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil) end)
  b:SetScript("OnEnter", function(self)
    if not GameTooltip then return end
    GameTooltip:SetOwner(self, "ANCHOR_LEFT")
    GameTooltip:SetText("DWD — Ding When Done", 1, 0.82, 0)
    GameTooltip:AddLine(Extras.liveLine(), 1, 1, 1)
    GameTooltip:AddLine(L["Left-click: open"], 0.8, 0.8, 0.8)
    GameTooltip:AddLine(L["Right-click: settings"], 0.8, 0.8, 0.8)
    GameTooltip:AddLine(L["Drag: move the button"], 0.6, 0.6, 0.6)
    GameTooltip:Show()
  end)
  b:SetScript("OnLeave", function(self)
    if GameTooltip and GameTooltip.IsOwned and GameTooltip:IsOwned(self) then GameTooltip:Hide() end
  end)
  ui.minimapButton = b
  placeMinimapButton()
end

----------------------------------------------------------------------------------------------------

function Extras.applyAll()
  local f = ui.frame
  if not f then return end
  local s = DB.settings()
  f:SetFrameStrata(s.strata or "DIALOG")
  if ui.side then ui.side:SetFrameStrata(s.strata or "DIALOG") end
  f:SetClampedToScreen(s.clamp and true or false)
  if ui.minimapButton then
    if s.minimap then ui.minimapButton:Show() placeMinimapButton() else ui.minimapButton:Hide() end
  end
  Extras.layoutXPBar()
  Extras.updateVisibility()
end

function Extras.build()
  buildXPBar()
  buildMinimapButton()
  Extras.applyAll()
end
