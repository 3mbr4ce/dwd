-- DWD: Ding When Done - styling: two skins, font scaling, background opacity
--
-- "modern"  : the flat dark-slate look (palette and button themes from the AWA dashboard, v0.1 look).
-- "classic" : Blizzard vanilla look: dialog border, dark tinted tiled background, red panel buttons,
--             gold text.
-- Every panel, text and button DWD creates is registered here, so skin, font size and background
-- opacity can be switched live from the Settings tab.
local _, DWD = ...

local Style = {}
DWD.Style = Style

local PALETTE = {
  bgApp      = { 0.043, 0.059, 0.090, 0.98 }, -- #0B0F17
  bgHeader   = { 0.055, 0.078, 0.125, 1.00 }, -- #0E1420
  bgCard     = { 0.067, 0.094, 0.153, 0.98 }, -- #111827
  bgWell     = { 0.051, 0.075, 0.122, 1.00 }, -- #0D131F
  bgRowEven  = { 0.067, 0.094, 0.153, 0.65 }, -- #111827
  bgRowOdd   = { 0.051, 0.075, 0.122, 0.65 }, -- #0D131F
  bgRowSel   = { 0.118, 0.161, 0.231, 0.95 },
  bgWin      = { 0.063, 0.240, 0.170, 0.42 }, -- emerald tint (winner)
  borderSub  = { 0.118, 0.161, 0.231, 1.00 }, -- #1E293B
  borderMid  = { 0.200, 0.255, 0.333, 1.00 }, -- #334155
  borderWin  = { 0.204, 0.827, 0.600, 1.00 }, -- #34D399
  textPri    = { 0.945, 0.961, 0.976, 1.00 }, -- #F1F5F9
  textSec    = { 0.580, 0.639, 0.722, 1.00 }, -- #94A3B8
  textMuted  = { 0.392, 0.455, 0.545, 1.00 }, -- #64748B
  amberText  = { 0.988, 0.827, 0.302, 1.00 }, -- #FCD34D
  emeraldTxt = { 0.204, 0.827, 0.600, 1.00 }, -- #34D399
  redText    = { 0.973, 0.443, 0.443, 1.00 }, -- #F87171
}
Style.PALETTE = PALETTE

-- text colours in the classic skin (Blizzard gold / white / grey)
local CLASSIC_COLORS = {
  textPri    = { 1.00, 1.00, 1.00, 1 },
  textSec    = { 0.86, 0.86, 0.86, 1 },
  textMuted  = { 0.60, 0.60, 0.60, 1 },
  amberText  = { 1.00, 0.82, 0.00, 1 },
  emeraldTxt = { 0.25, 1.00, 0.25, 1 },
  redText    = { 1.00, 0.30, 0.30, 1 },
  borderWin  = { 0.25, 1.00, 0.25, 1 },
  bgWin      = { 0.10, 0.45, 0.10, 0.30 },
}

-- panel roles: { modern bg, modern border, classic bg, classic border } (border nil = no border)
local ROLES = {
  app    = { "bgApp", "borderMid", { 0, 0, 0, 0 }, nil },
  header = { "bgHeader", "borderSub", { 0, 0, 0, 0.30 }, nil },
  well   = { "bgWell", "borderSub", { 0, 0, 0, 0.45 }, { 0.50, 0.42, 0.24, 0.85 } },
  card   = { "bgCard", "borderSub", { 0.10, 0.06, 0.02, 0.55 }, { 0.50, 0.42, 0.24, 0.85 } },
  rowEven = { "bgRowEven", nil, { 1, 1, 1, 0.05 }, nil },
  rowOdd = { "bgRowOdd", nil, { 0, 0, 0, 0 }, nil },
  rowSel = { "bgRowSel", "borderMid", { 1, 0.82, 0, 0.16 }, { 1, 0.82, 0, 0.5 } },
  track  = { "borderSub", "borderMid", { 0, 0, 0, 0.6 }, { 0.50, 0.42, 0.24, 0.85 } },
  win    = { "bgWin", "borderWin", "bgWin", "borderWin" },
}

local BUTTON_THEMES = {
  emerald = {
    bg = { 0.063, 0.725, 0.506, 1 }, hoverBg = { 0.204, 0.827, 0.600, 1 },
    border = { 0.063, 0.725, 0.506, 1 }, hoverBorder = { 0.204, 0.827, 0.600, 1 },
    text = { 0.012, 0.024, 0.090, 1 },
    disabledBg = { 0.043, 0.153, 0.125, 0.85 }, disabledBorder = { 0.067, 0.369, 0.349, 0.45 },
    disabledText = { 0.431, 0.906, 0.718, 0.50 }, noShadow = true,
  },
  amber = {
    bg = { 0.961, 0.620, 0.043, 1 }, hoverBg = { 0.984, 0.749, 0.141, 1 },
    border = { 0.961, 0.620, 0.043, 1 }, hoverBorder = { 0.984, 0.749, 0.141, 1 },
    text = { 0.012, 0.024, 0.090, 1 },
    disabledBg = { 0.059, 0.090, 0.165, 0.90 }, disabledBorder = { 0.118, 0.161, 0.231, 1 },
    disabledText = { 0.392, 0.455, 0.545, 1 }, noShadow = true,
  },
  slate = {
    bg = { 0.086, 0.122, 0.188, 1 }, hoverBg = { 0.118, 0.161, 0.231, 1 },
    border = { 0.200, 0.255, 0.333, 0.9 }, hoverBorder = { 0.278, 0.333, 0.412, 1 },
    text = { 0.886, 0.910, 0.941, 1 },
    disabledBg = { 0.059, 0.090, 0.165, 0.75 }, disabledBorder = { 0.118, 0.161, 0.231, 0.8 },
    disabledText = { 0.392, 0.455, 0.545, 0.8 },
  },
  tabInactive = {
    bg = { 0.055, 0.078, 0.125, 1 }, hoverBg = { 0.118, 0.161, 0.231, 1 },
    border = { 0.118, 0.161, 0.231, 1 }, hoverBorder = { 0.200, 0.255, 0.333, 1 },
    text = { 0.796, 0.835, 0.882, 1 },
    disabledBg = { 0.055, 0.078, 0.125, 1 }, disabledBorder = { 0.118, 0.161, 0.231, 1 },
    disabledText = { 0.392, 0.455, 0.545, 1 },
  },
  filterActive = {
    bg = { 0.118, 0.161, 0.231, 1 }, hoverBg = { 0.145, 0.200, 0.285, 1 },
    border = { 0.278, 0.333, 0.412, 1 }, hoverBorder = { 0.961, 0.620, 0.043, 0.6 },
    text = { 0.988, 0.827, 0.302, 1 },
    disabledBg = { 0.118, 0.161, 0.231, 1 }, disabledBorder = { 0.278, 0.333, 0.412, 1 },
    disabledText = { 0.988, 0.827, 0.302, 1 },
  },
  dangerHover = {
    bg = { 0.067, 0.094, 0.153, 1 }, hoverBg = { 0.180, 0.067, 0.110, 1 },
    border = { 0.118, 0.161, 0.231, 1 }, hoverBorder = { 0.957, 0.247, 0.369, 0.65 },
    text = { 0.580, 0.639, 0.722, 1 },
    disabledBg = { 0.067, 0.094, 0.153, 1 }, disabledBorder = { 0.118, 0.161, 0.231, 1 },
    disabledText = { 0.392, 0.455, 0.545, 1 },
  },
}
Style.BUTTON_THEMES = BUTTON_THEMES

Style.skin = "modern"
Style.fontScale = 1
local bgAlphaMul = 1

local panels = setmetatable({}, { __mode = "k" })
local texts = setmetatable({}, { __mode = "k" })
local buttons = setmetatable({}, { __mode = "k" })
local skinHooks = {}

local function isClassic() return Style.skin == "classic" end
Style.isClassic = isClassic

-- colour by palette key, for the active skin
function Style.C(key)
  if type(key) == "table" then return key end
  if isClassic() and CLASSIC_COLORS[key] then return CLASSIC_COLORS[key] end
  return PALETTE[key] or PALETTE.textPri
end
local C = Style.C

----------------------------------------------------------------------------------------------------
-- Panels
----------------------------------------------------------------------------------------------------

local function ensureEdges(frame)
  if frame.borderEdges then return end
  local function edge(p1, p2, horiz)
    local t = frame:CreateTexture(nil, "BORDER")
    t:SetPoint(p1, frame, p1, 0, 0)
    t:SetPoint(p2, frame, p2, 0, 0)
    if horiz then t:SetHeight(1) else t:SetWidth(1) end
    return t
  end
  frame.borderEdges = {
    edge("TOPLEFT", "TOPRIGHT", true), edge("BOTTOMLEFT", "BOTTOMRIGHT", true),
    edge("TOPLEFT", "BOTTOMLEFT", false), edge("TOPRIGHT", "BOTTOMRIGHT", false),
  }
end

local function setEdges(frame, color, thickness)
  ensureEdges(frame)
  local e = frame.borderEdges
  if not color then
    for _, t in ipairs(e) do t:Hide() end
    return
  end
  local w = thickness or 1
  e[1]:SetHeight(w) e[2]:SetHeight(w) e[3]:SetWidth(w) e[4]:SetWidth(w)
  for _, t in ipairs(e) do
    t:SetColorTexture(color[1], color[2], color[3], color[4] or 1)
    t:Show()
  end
end
Style.setEdges = setEdges

local CLASSIC_BACKDROP = {
  bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background-Dark",
  edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
  tile = true, tileSize = 32, edgeSize = 32,
  insets = { left = 11, right = 12, top = 12, bottom = 11 },
}

function Style.applyPanel(frame)
  local role = ROLES[frame.dwdRole or "card"] or ROLES.card
  if not frame.bgTex then
    frame.bgTex = frame:CreateTexture(nil, "BACKGROUND")
    frame.bgTex:SetAllPoints()
  end
  local classic = isClassic()
  local bg = classic and role[3] or role[1]
  local br = classic and role[4] or role[2]
  if frame.dwdHighlight then
    bg, br = frame.dwdHighlightBg or bg, frame.dwdHighlight
  end
  local bgc, brc = C(bg), br and C(br) or nil
  local a = (bgc[4] or 1)
  if not frame.noOpacity then a = a * bgAlphaMul end
  frame.bgTex:SetColorTexture(bgc[1], bgc[2], bgc[3], a)
  setEdges(frame, brc, frame.dwdHighlight and 2 or 1)
  -- the main window gets the real Blizzard dialog border in the classic skin
  if frame.dwdRole == "app" and frame.SetBackdrop then
    if classic then
      frame:SetBackdrop(CLASSIC_BACKDROP)
      if frame.SetBackdropColor then frame:SetBackdropColor(1, 1, 1, bgAlphaMul) end
      if frame.SetBackdropBorderColor then frame:SetBackdropBorderColor(1, 1, 1, 1) end
      frame.bgTex:SetColorTexture(0, 0, 0, 0)
      setEdges(frame, nil)
    else
      frame:SetBackdrop(nil)
    end
  end
end

-- role: app | header | well | card | rowEven | rowOdd | rowSel | track | win
function Style.panel(frameType, name, parent, role, template)
  local f = CreateFrame(frameType or "Frame", name, parent, template)
  f.dwdRole = role or "card"
  panels[f] = true
  Style.applyPanel(f)
  return f
end

function Style.setRole(frame, role)
  frame.dwdRole = role
  Style.applyPanel(frame)
end

-- Green "this one wins" border (nil to clear)
function Style.setHighlight(frame, borderKey, bgKey)
  frame.dwdHighlight = borderKey
  frame.dwdHighlightBg = bgKey
  Style.applyPanel(frame)
end

function Style.applyBackgroundOpacity(percent)
  local p = tonumber(percent) or 100
  if p < 0 then p = 0 elseif p > 100 then p = 100 end
  bgAlphaMul = p / 100
  for f in pairs(panels) do Style.applyPanel(f) end
end

----------------------------------------------------------------------------------------------------
-- Texts
----------------------------------------------------------------------------------------------------

local function fontPath()
  return STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF"
end

function Style.applyText(fs)
  local size = (fs.dwdSize or 11) * (Style.fontScale or 1)
  fs:SetFont(fontPath(), size, fs.dwdFlags or "")
  local c = C(fs.dwdColor or "textPri")
  fs:SetTextColor(c[1], c[2], c[3], c[4] or 1)
end

-- size in points at 100 % font size; color = palette key
function Style.text(parent, size, color, layer, flags)
  local fs = parent:CreateFontString(nil, layer or "OVERLAY", "GameFontHighlightSmall")
  fs.dwdSize, fs.dwdColor, fs.dwdFlags = size or 11, color or "textPri", flags
  texts[fs] = true
  Style.applyText(fs)
  return fs
end

function Style.setColor(fs, key)
  if not fs then return end
  fs.dwdColor = key
  local c = C(key)
  fs:SetTextColor(c[1], c[2], c[3], c[4] or 1)
end

function Style.setFontScale(scale)
  Style.fontScale = scale or 1
  for fs in pairs(texts) do Style.applyText(fs) end
end

----------------------------------------------------------------------------------------------------
-- Buttons
----------------------------------------------------------------------------------------------------

local function shadeColor(c, factor)
  return { c[1] * factor, c[2] * factor, c[3] * factor, c[4] or 1 }
end

local function isButtonFeedbackOn()
  local db = DWDDB
  return not (type(db) == "table" and type(db.settings) == "table" and db.settings.buttonFeedback == false)
end

local function paintFlat(btn, bg, border)
  btn.bgTex:SetColorTexture(bg[1], bg[2], bg[3], bg[4] or 1)
  setEdges(btn, border, 1)
end

local function setLabelColor(btn, c)
  btn.label:SetTextColor(c[1], c[2], c[3], c[4] or 1)
end

local function placeContent(btn, dx, dy)
  btn.label:ClearAllPoints()
  btn.label:SetPoint("CENTER", btn, "CENTER", dx, dy)
  if btn.icon then
    btn.icon:ClearAllPoints()
    btn.icon:SetPoint("CENTER", btn, "CENTER", dx, dy)
  end
end

local CLASSIC_BTN = "Interface\\Buttons\\UI-Panel-Button-"

local function applyClassicVisuals(btn)
  btn.bgTex:SetColorTexture(0, 0, 0, 0)
  setEdges(btn, nil)
  btn.insetTop:Hide()
  btn.insetLeft:Hide()
  local pressed = btn.isPressed and btn.isEnabledState
  local state = (not btn.isEnabledState) and "Disabled" or (pressed or btn.isSelected) and "Down" or "Up"
  btn.cTex:SetTexture(CLASSIC_BTN .. state)
  btn.cTex:SetTexCoord(0, 0.625, 0, 0.6875)
  btn.cTex:Show()
  if btn.isEnabledState and (btn.isHovered or btn.isSelected) then btn.cHi:Show() else btn.cHi:Hide() end
  if pressed then placeContent(btn, 1, -1) else placeContent(btn, 0, 0) end
  btn.label:SetShadowOffset(1, -1)
  btn.label:SetShadowColor(0, 0, 0, 1)
  if not btn.isEnabledState then
    setLabelColor(btn, { 0.5, 0.5, 0.5, 1 })
  elseif btn.isHovered or btn.isSelected then
    setLabelColor(btn, { 1, 1, 1, 1 })
  else
    setLabelColor(btn, { 1, 0.82, 0, 1 })
  end
  if btn.icon then
    if btn.isEnabledState then btn.icon:SetVertexColor(1, 1, 1) else btn.icon:SetVertexColor(0.5, 0.5, 0.5) end
  end
end

-- Shared visual state for every DWD button: normal / hover / pressed / disabled / selected.
local function applyButtonVisuals(btn)
  if isClassic() then return applyClassicVisuals(btn) end
  btn.cTex:Hide()
  btn.cHi:Hide()
  local variant = btn.variant or "slate"
  if btn.isSelected then variant = "filterActive" end
  local theme = BUTTON_THEMES[variant] or BUTTON_THEMES.slate
  local pressed = btn.isPressed and btn.isEnabledState and isButtonFeedbackOn()
  if pressed then placeContent(btn, 1, -1) else placeContent(btn, 0, 0) end
  if pressed then btn.insetTop:Show() btn.insetLeft:Show() else btn.insetTop:Hide() btn.insetLeft:Hide() end
  if pressed then
    paintFlat(btn, shadeColor(theme.hoverBg or theme.bg, 0.82), theme.hoverBorder or theme.border)
    setLabelColor(btn, theme.text)
    btn.label:SetShadowOffset(0, 0)
    if btn.icon then btn.icon:SetVertexColor(0.85, 0.85, 0.85) end
    return
  end
  if btn.icon then
    if btn.isEnabledState then btn.icon:SetVertexColor(1, 1, 1) else btn.icon:SetVertexColor(0.5, 0.5, 0.5) end
  end
  if not btn.isEnabledState then
    paintFlat(btn, theme.disabledBg, theme.disabledBorder)
    setLabelColor(btn, theme.disabledText)
    btn.label:SetShadowOffset(0, 0)
    return
  end
  if btn.isHovered then
    paintFlat(btn, theme.hoverBg, theme.hoverBorder)
  else
    paintFlat(btn, theme.bg, theme.border)
  end
  setLabelColor(btn, theme.text)
  if theme.noShadow then
    btn.label:SetShadowOffset(0, 0)
  else
    btn.label:SetShadowOffset(1, -1)
    btn.label:SetShadowColor(0, 0, 0, 0.65)
  end
end
Style.applyButtonVisuals = applyButtonVisuals

-- text is shown as given; use btn.dwdKey (see DWD_UI) for live-translated labels.
function Style.button(parent, width, height, text, variant)
  local btn = CreateFrame("Button", nil, parent)
  btn:SetSize(width, height)
  btn.isDwdButton = true
  btn.variant = variant or "slate"
  btn.isEnabledState = true
  btn.isHovered = false
  btn.isPressed = false
  btn.isSelected = false

  btn.bgTex = btn:CreateTexture(nil, "BACKGROUND")
  btn.bgTex:SetAllPoints()

  btn.cTex = btn:CreateTexture(nil, "BACKGROUND", nil, 1)     -- classic red button
  btn.cTex:SetPoint("TOPLEFT", btn, "TOPLEFT", 0, 0)
  btn.cTex:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", 0, 0)
  btn.cTex:Hide()
  btn.cHi = btn:CreateTexture(nil, "ARTWORK")
  btn.cHi:SetTexture(CLASSIC_BTN .. "Highlight")
  btn.cHi:SetTexCoord(0, 0.625, 0, 0.6875)
  btn.cHi:SetBlendMode("ADD")
  btn.cHi:SetAllPoints()
  btn.cHi:Hide()

  btn.insetTop = btn:CreateTexture(nil, "ARTWORK")
  btn.insetTop:SetColorTexture(0, 0, 0, 0.35)
  btn.insetTop:SetPoint("TOPLEFT", btn, "TOPLEFT", 1, -1)
  btn.insetTop:SetPoint("TOPRIGHT", btn, "TOPRIGHT", -1, -1)
  btn.insetTop:SetHeight(2)
  btn.insetTop:Hide()
  btn.insetLeft = btn:CreateTexture(nil, "ARTWORK")
  btn.insetLeft:SetColorTexture(0, 0, 0, 0.25)
  btn.insetLeft:SetPoint("TOPLEFT", btn, "TOPLEFT", 1, -1)
  btn.insetLeft:SetPoint("BOTTOMLEFT", btn, "BOTTOMLEFT", 1, 1)
  btn.insetLeft:SetWidth(1)
  btn.insetLeft:Hide()

  btn.label = btn:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  btn.label.dwdSize = 11.5
  btn.label.dwdColor = "textPri"
  btn.label:SetFont(fontPath(), 11.5 * (Style.fontScale or 1), "")
  btn.label:SetPoint("CENTER", 0, 0)
  btn.label:SetText(text or "")
  btn.label.isButtonLabel = true

  function btn:SetLabel(newText) self.label:SetText(newText or "") end
  function btn:SetVariant(v) self.variant = v applyButtonVisuals(self) end
  function btn:SetSelected(v) self.isSelected = v and true or false applyButtonVisuals(self) end
  function btn:SetActiveEnabled(enabled)
    enabled = not not enabled
    if enabled == self.isEnabledState and self.dwdPainted then return end
    self.dwdPainted = true
    self.isEnabledState = enabled
    if not enabled then self.isHovered = false self.isPressed = false end
    self:SetEnabled(enabled)
    applyButtonVisuals(self)
  end
  -- string (looked up in L when shown) or function returning the text
  function btn:SetTooltip(textOrFn) self.tooltipText = textOrFn end

  btn:SetScript("OnEnter", function(self)
    local tipSrc = self.tooltipText
    if tipSrc and GameTooltip then
      local tip = type(tipSrc) == "function" and tipSrc() or DWD.L[tipSrc]
      if tip and tip ~= "" then
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText(tip, 1, 1, 1, 1, true)
        GameTooltip:Show()
      end
    end
    if not self.isEnabledState then return end
    self.isHovered = true
    applyButtonVisuals(self)
  end)
  btn:SetScript("OnLeave", function(self)
    if GameTooltip and GameTooltip.IsOwned and GameTooltip:IsOwned(self) then GameTooltip:Hide() end
    self.isHovered = false
    self.isPressed = false
    applyButtonVisuals(self)
  end)
  btn:SetScript("OnMouseDown", function(self, mouseButton)
    if not self.isEnabledState or (mouseButton and mouseButton ~= "LeftButton") then return end
    self.isPressed = true
    applyButtonVisuals(self)
  end)
  btn:SetScript("OnMouseUp", function(self)
    if not self.isPressed then return end
    self.isPressed = false
    applyButtonVisuals(self)
  end)
  btn:SetScript("OnHide", function(self)
    self.isPressed = false
    self.isHovered = false
  end)

  buttons[btn] = true
  applyButtonVisuals(btn)
  return btn
end

----------------------------------------------------------------------------------------------------
-- Skin switching
----------------------------------------------------------------------------------------------------

-- fn(skin) is called after every skin change (layout offsets, slider thumbs, ...)
function Style.onSkinChanged(fn)
  skinHooks[#skinHooks + 1] = fn
end

function Style.setSkin(name)
  Style.skin = (name == "classic") and "classic" or "modern"
  for f in pairs(panels) do Style.applyPanel(f) end
  for fs in pairs(texts) do Style.applyText(fs) end
  for b in pairs(buttons) do applyButtonVisuals(b) end
  for _, fn in ipairs(skinHooks) do fn(Style.skin) end
end

-- font scale also reaches button labels
local baseSetFontScale = Style.setFontScale
function Style.setFontScale(scale)
  baseSetFontScale(scale)
  for b in pairs(buttons) do
    b.label:SetFont(fontPath(), (b.label.dwdSize or 11.5) * Style.fontScale, "")
  end
end
