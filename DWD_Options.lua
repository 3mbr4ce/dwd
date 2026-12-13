-- DWD: Ding When Done - page in the game's Options > AddOns list (logo, buttons, About, links)
-- /dwd about opens it.
local _, DWD = ...

local L = DWD.L
local UI = DWD.UI

local Options = {}
DWD.Options = Options

local function closeGameOptions()
  if SettingsPanel and SettingsPanel.IsShown and SettingsPanel:IsShown() then
    if HideUIPanel then pcall(HideUIPanel, SettingsPanel) else SettingsPanel:Hide() end
  end
  if InterfaceOptionsFrame and InterfaceOptionsFrame.IsShown and InterfaceOptionsFrame:IsShown() then
    InterfaceOptionsFrame:Hide()
  end
end

-- read-only text field: the link can be selected and copied with Ctrl+C
local function linkBox(parent, url)
  local eb = CreateFrame("EditBox", nil, parent, "InputBoxTemplate")
  eb:SetSize(360, 20)
  eb:SetAutoFocus(false)
  eb:SetText(url)
  if eb.SetCursorPosition then eb:SetCursorPosition(0) end
  eb:SetScript("OnTextChanged", function(self, user) if user then self:SetText(url) self:HighlightText() end end)
  eb:SetScript("OnEditFocusGained", function(self) self:HighlightText() end)
  eb:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
  eb:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
  return eb
end

local function openDWD(tab)
  closeGameOptions()
  UI.show(true)
  UI.setExpanded(true)
  UI.selectTab(tab)
end

local function build(panel)
  local icon = panel:CreateTexture(nil, "ARTWORK")
  icon:SetSize(64, 64)
  icon:SetPoint("TOPLEFT", panel, "TOPLEFT", 16, -16)
  icon:SetTexture(UI.MEDIA .. "Logo")
  local title = panel:CreateFontString(nil, "ARTWORK", "GameFontNormalHuge")
  title:SetPoint("TOPLEFT", icon, "TOPRIGHT", 12, -6)
  title:SetText("DWD — Ding When Done")
  local version = panel:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
  version:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -6)
  version:SetText(string.format("%s %s  ·  %s 3mbr4ce  ·  /dwd", L["Version"], UI.VERSION, L["by"]))
  local note = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
  note:SetPoint("TOPLEFT", icon, "BOTTOMLEFT", 0, -14)
  note:SetWidth(580)
  note:SetJustifyH("LEFT")
  UI.lt(note, "DWD shows the time and kills left to your next level and keeps, names and compares your grind sessions. All settings are in DWD's own window.")

  local open = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
  open:SetSize(200, 26)
  open:SetPoint("TOPLEFT", note, "BOTTOMLEFT", 0, -14)
  UI.lt(open, "Open DWD settings")
  open:SetScript("OnClick", function() openDWD("settings") end)
  local main = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
  main:SetSize(170, 26)
  main:SetPoint("LEFT", open, "RIGHT", 8, 0)
  UI.lt(main, "Open history")
  main:SetScript("OnClick", function() openDWD("history") end)

  local aboutHead = panel:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
  aboutHead:SetPoint("TOPLEFT", open, "BOTTOMLEFT", 0, -24)
  UI.lt(aboutHead, "About")
  local about = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
  about:SetPoint("TOPLEFT", aboutHead, "BOTTOMLEFT", 0, -8)
  about:SetWidth(580)
  about:SetJustifyH("LEFT")
  UI.lt(about, UI.ABOUT_TEXT)

  local prev = about
  for i, link in ipairs(UI.LINKS) do
    local lab = panel:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    lab:SetPoint("TOPLEFT", prev, "BOTTOMLEFT", 0, i == 1 and -16 or -8)
    lab:SetWidth(140)
    lab:SetJustifyH("LEFT")
    lab:SetText(link[1])
    linkBox(panel, link[2]):SetPoint("LEFT", lab, "RIGHT", 10, 0)
    prev = lab
  end
  local hint = panel:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
  hint:SetPoint("TOPLEFT", prev, "BOTTOMLEFT", 0, -10)
  UI.lt(hint, "Click a link and press Ctrl+C to copy it.")
end

function Options.register()
  if Options.category or not (Settings and Settings.RegisterCanvasLayoutCategory) then return end
  local panel = CreateFrame("Frame")
  panel.name = "DWD"
  panel:Hide()
  panel:SetScript("OnShow", function(self) if not self.built then self.built = true build(self) end end)
  local category = Settings.RegisterCanvasLayoutCategory(panel, "DWD - Ding When Done")
  Settings.RegisterAddOnCategory(category)
  Options.category = category
  Options.panel = panel
end

function Options.open()
  if Options.category and Settings and Settings.OpenToCategory then
    local id = Options.category.GetID and Options.category:GetID() or Options.category.ID
    pcall(Settings.OpenToCategory, id)
  else
    -- no game options page on this client: show DWD's own About instead
    UI.show(true)
    UI.setExpanded(true)
    UI.selectTab("settings")
    local P = UI.pages.settings
    if P then P.sub = "about" P.refresh() end
  end
end
