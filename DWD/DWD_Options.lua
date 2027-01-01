-- DWD: Ding When Done - a short page in the game's Options > AddOns list. The full About page and all settings are
-- in DWD's own window; the button here opens it.
local _, DWD = ...

local L = DWD.L
local T, UI = DWD.Theme, DWD.UI

local Options = {}
DWD.Options = Options

local function closeGameOptions()
  if SettingsPanel and SettingsPanel.IsShown and SettingsPanel:IsShown() then
    if HideUIPanel then pcall(HideUIPanel, SettingsPanel) else SettingsPanel:Hide() end
  end
end

local function build(panel)
  local icon = panel:CreateTexture(nil, "ARTWORK")
  icon:SetSize(64, 64)
  icon:SetPoint("TOPLEFT", panel, "TOPLEFT", 16, -16)
  icon:SetTexture(T.MEDIA .. "Logo")
  local title = panel:CreateFontString(nil, "ARTWORK", "GameFontNormalHuge")
  title:SetPoint("TOPLEFT", icon, "TOPRIGHT", 12, -6)
  title:SetText("DWD - " .. DWD.TAGLINE)
  local version = panel:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
  version:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -6)
  local line = DWD.Settings.suiteLine(panel, 13.5, "gold")
  line:SetPoint("TOPLEFT", icon, "BOTTOMLEFT", 0, -14)
  local open = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
  open:SetSize(220, 26)
  open:SetPoint("TOPLEFT", line, "BOTTOMLEFT", 0, -16)
  open:SetScript("OnClick", function() closeGameOptions() DWD.Settings.open("about") end)
  panel.open = open
  function panel:Texts()
    version:SetText(string.format(L["Version %s"], DWD.VERSION) .. " · /dwd")
    line:Refresh()
    open:SetText(L["Open the About page"])
  end
end

function Options.register()
  if Options.category or not (Settings and Settings.RegisterCanvasLayoutCategory) then return end
  local panel = CreateFrame("Frame")
  panel.name = "DWD"
  panel:Hide()
  panel:SetScript("OnShow", function(self)
    if not self.built then self.built = true build(self) end
    self:Texts()
  end)
  local category = Settings.RegisterCanvasLayoutCategory(panel, "DWD - Ding When Done")
  Settings.RegisterAddOnCategory(category)
  Options.category, Options.panel = category, panel
end
