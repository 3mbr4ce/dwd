-- DWD: Ding When Done - XP bar, visibility rules (combat / resting / fade), minimap button
local _, DWD = ...

local L = DWD.L
local T, Core, DB, UI = DWD.Theme, DWD.Core, DWD.DB, DWD.UI
local ui = UI.ui

local Extras = {}
DWD.Extras = Extras

----------------------------------------------------------------------------------------------------
-- XP bar: pieces without text, the numbers are in its tooltip. It hangs under the small window.
----------------------------------------------------------------------------------------------------

local MAX_SEGMENTS = 20
local XP_COLORS = {
  purple = { 0.647, 0.420, 0.918 },
  emerald = { 0.220, 0.720, 0.420 },
  amber = { 0.961, 0.650, 0.100 },
  blue = { 0.250, 0.550, 1.000 },
}

local function barColor()
  local key = DB.settings().xpColor
  if key == "class" and UnitClass then
    local ok, _, token = pcall(UnitClass, "player")
    if ok and token and not Core.isSecret(token) then return T.classColor(token) end
  end
  return XP_COLORS[key] or XP_COLORS.purple
end

-- one piece of an XP bar: empty, rested, earned, earned in this session
function Extras.segment(sg)
  sg.bg = sg:CreateTexture(nil, "BACKGROUND")
  sg.bg:SetAllPoints()
  sg.bg:SetColorTexture(0, 0, 0, 0.6)
  sg.rested = sg:CreateTexture(nil, "BORDER")
  sg.fill = sg:CreateTexture(nil, "ARTWORK")
  sg.session = sg:CreateTexture(nil, "OVERLAY")
end

-- position of [a, b] (fractions of the level) inside segment [s0, s1] of pixel width w
local function span(tex, sg, a, b, s0, s1, w)
  local lo, hi = math.max(a, s0), math.min(b, s1)
  if hi <= lo then tex:Hide() return end
  local x = (lo - s0) / (s1 - s0) * w
  tex:ClearAllPoints()
  tex:SetPoint("TOPLEFT", sg, "TOPLEFT", x, 0)
  tex:SetPoint("BOTTOMLEFT", sg, "BOTTOMLEFT", x, 0)
  tex:SetWidth(math.max(0.5, (hi - lo) / (s1 - s0) * w))
  tex:Show()
end

-- where the level stands: earned, rested up to, this session from (fractions; nil = unknown)
local function levelParts()
  if DWD.Demo.on then return DWD.Demo.xpBar() end
  local xp, max = Core.readXP()
  if not xp or not max or max <= 0 then return end
  local frac, rest, from = xp / max, nil, nil
  local ok, rested = pcall(GetXPExhaustion)
  if ok and not Core.isSecret(rested) and type(rested) == "number" then rest = math.min(1, (xp + rested) / max) end
  local S = Core.S
  if S.state ~= "ready" then from = S.startXP and S.startMax == max and S.startXP / max or 0 end
  return frac, rest, from
end

-- paints n segments; all = show rested and session XP whatever the settings say. Returns the fraction of the level
function Extras.paintSegments(segs, n, all)
  local s, col = DB.settings(), barColor()
  local frac, rest, from = levelParts()
  for i = 1, n do
    local sg = segs[i]
    local s0, s1 = (i - 1) / n, i / n
    sg.fill:SetColorTexture(col[1], col[2], col[3], 1)
    sg.rested:SetColorTexture(col[1], col[2], col[3], 0.5)
    sg.session:SetColorTexture(1, 1, 1, 0.33)
    span(sg.fill, sg, 0, frac or 0, s0, s1, sg.w)
    if frac and rest and (all or s.xpRested) then span(sg.rested, sg, frac, rest, s0, s1, sg.w) else sg.rested:Hide() end
    if frac and from and (all or s.xpSession) then span(sg.session, sg, from, frac, s0, s1, sg.w) else sg.session:Hide() end
  end
  return frac
end

local function buildXPBar()
  local bar = CreateFrame("Frame", "DWDXPBar", ui.frame)
  bar:EnableMouse(true)
  bar.segs = {}
  for i = 1, MAX_SEGMENTS do
    bar.segs[i] = CreateFrame("Frame", nil, bar)
    Extras.segment(bar.segs[i])
  end
  bar:SetScript("OnEnter", function(self)
    if not GameTooltip then return end
    local xp, max = Core.readXP()
    local level, sess = Core.readLevel(), Core.S.state ~= "ready" and Core.S.xpGained or nil
    if DWD.Demo.on then xp, max, level, sess = 41230, 66500, DWD.Demo.live.level, DWD.Demo.live.xp end
    GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
    if not xp or not max or max <= 0 then
      GameTooltip:SetText(L["XP not readable right now"], 1, 1, 1)
    else
      GameTooltip:SetText(string.format(L["Level %s: %s / %s XP (%s%%)"], tostring(level or "?"),
        UI.int(xp), UI.int(max), UI.num(xp / max * 100)), 1, 0.82, 0)
      GameTooltip:AddLine(string.format(L["%s XP left to the next level"], UI.int(max - xp)), 1, 1, 1)
      local ok, rested = pcall(GetXPExhaustion)
      if ok and not Core.isSecret(rested) and type(rested) == "number" and rested > 0 then
        GameTooltip:AddLine(string.format(L["Rested: %s XP"], UI.int(rested)), 0.4, 0.6, 1)
      end
      if sess then GameTooltip:AddLine(string.format(L["This session: +%s XP"], UI.int(sess)), 0.44, 0.86, 0.42) end
    end
    GameTooltip:Show()
  end)
  bar:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
  ui.xpbar = bar
end

-- n pieces with gaps across width w
function Extras.placeSegments(bar, n, w, h, gap)
  local segW = (w - gap * (n - 1)) / n
  for i, sg in ipairs(bar.segs) do
    sg:SetShown(i <= n)
    if i <= n then
      sg:ClearAllPoints()
      sg:SetPoint("TOPLEFT", bar, "TOPLEFT", (i - 1) * (segW + gap), 0)
      sg:SetSize(segW, h)
      sg.w = segW
    end
  end
end

function Extras.layoutXPBar()
  local bar = ui.xpbar
  if not bar then return end
  local s = DB.settings()
  bar:SetShown(s.xpBar)
  if not s.xpBar then return end
  local n = math.max(1, math.min(MAX_SEGMENTS, s.xpSegments))
  local w = s.xpWidth > 0 and s.xpWidth or ui.frame:GetWidth()
  bar:ClearAllPoints()
  bar:SetPoint("TOPLEFT", ui.frame, "BOTTOMLEFT", 0, -3)
  bar:SetSize(w, s.xpHeight)
  Extras.placeSegments(bar, n, w, s.xpHeight, s.xpGap)
  bar.n = n
  Extras.refreshXPBar()
end

function Extras.refreshXPBar()
  local bar = ui.xpbar
  if bar and bar.n and bar:IsShown() then Extras.paintSegments(bar.segs, bar.n) end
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
  if DWD.Tour.active then want = true end
  if want then
    if not f:IsShown() then DWD.Mini.applyAll() f:Show() end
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
  if s.fadeIdle and not DWD.Tour.active then
    local over = f:IsMouseOver() or (ui.xpbar and ui.xpbar:IsShown() and ui.xpbar:IsMouseOver())
      or ui.popup:IsShown() or (UI.bigShown() and UI.activeTab == "settings")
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
  local c = UI.now()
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
  icon:SetTexture(T.MEDIA .. "Icon")
  icon:SetSize(18, 18)
  icon:SetPoint("TOPLEFT", 7, -6)
  local border = b:CreateTexture(nil, "OVERLAY")
  border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
  border:SetSize(53, 53)
  border:SetPoint("TOPLEFT")

  b:SetScript("OnClick", function(_, button)
    if button == "RightButton" then UI.showBig(true, "settings") else DWD.Mini.show() end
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
    GameTooltip:SetText("DWD - Ding When Done", 1, 0.82, 0)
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
