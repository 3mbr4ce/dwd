-- Minimal WoW API mock used by tests/run_tests_dwd.lua (not loaded by the game).
-- minimal WoW API mock for DWD headless tests
unknownMethods = {}
local now = 1000
function GetTime() return now end
function advance(s) now = now + s end
local clock = 1765590000
function time() return clock end
date = os.date
local xp, xpMax, level = 600, 1000, 20
function setXP(a, m) xp = a xpMax = m or xpMax end
function setLevel(l) level = l end
function UnitXP() return xp end
function UnitXPMax() return xpMax end
function UnitLevel(u) if u == "target" then return targetLevel end return level end
function UnitName(u) if u == "target" then return targetName end return "Tester" end
function UnitIsDead(u) return targetDead end
function GetRealZoneText() return "Westfall" end
function GetLocale() return clientLocale or "enUS" end
function GetMaxPlayerLevel() return 60 end
function IsXPUserDisabled() return false end
function GetXPExhaustion() return nil end
function GetBuildInfo() return "1.0", "1", "x", 16001 end
COMBATLOG_XPGAIN_FIRSTPERSON = "%s dies, you gain %d experience."
COMBATLOG_XPGAIN_EXHAUSTION1 = "%s dies, you gain %d experience. (%s exp %s bonus)"
STANDARD_TEXT_FONT = "Fonts\\FRIZQT__.TTF"
SlashCmdList = {}
chat = {}
DEFAULT_CHAT_FRAME = { AddMessage = function(_, m) chat[#chat + 1] = m end }
BackdropTemplateMixin = {}
_G = _G

local KNOWN = {}
for _, n in ipairs({"SetSize","SetPoint","ClearAllPoints","SetHeight","SetWidth","SetAllPoints","SetFrameStrata",
  "SetMovable","EnableMouse","RegisterForDrag","SetClampedToScreen","SetScale","SetEnabled","EnableMouseWheel",
  "SetOrientation","SetMinMaxValues","SetValueStep","SetObeyStepOnDrag","SetThumbTexture","SetBackdrop",
  "SetBackdropColor","SetBackdropBorderColor","RegisterEvent","StartMoving","StopMovingOrSizing","SetFrameLevel",
  "SetColorTexture","SetTexture","SetTexCoord","SetBlendMode","SetVertexColor","SetDrawLayer","SetFont",
  "SetTextColor","SetJustifyH","SetAutoFocus","SetMaxLetters","SetTextInsets","HighlightText","SetFrameStrata","RegisterForClicks","SetHighlightTexture","SetAlpha","SetSelected","SetJustifyV","SetWordWrap","SetShadowOffset","SetShadowColor","SetOwner","SetAlpha","SetNormalTexture","SetPushedTexture"}) do KNOWN[n] = true end

local Obj = {}
Obj.__index = function(t, k)
  local v = rawget(Obj, k)
  if v then return v end
  if type(k) ~= "string" or not k:match("^[A-Z]") then return nil end
  if not KNOWN[k] then unknownMethods[k] = true end
  return function() end
end
function Obj:Show() self.shown = true end
function Obj:Hide() if self.shown ~= false then self.shown = false if rawget(self, "scripts") and rawget(self, "scripts").OnHide then rawget(self, "scripts").OnHide(self) end end end
function Obj:IsShown() return self.shown ~= false end
function Obj:SetShown(v) if v then self:Show() else self:Hide() end end
function Obj:SetScript(n, f) rawset(self, "scripts", rawget(self, "scripts") or {}) rawget(self, "scripts")[n] = f end
function Obj:GetScript(n) return rawget(self, "scripts") and rawget(self, "scripts")[n] end
function Obj:HookScript(n, f) local old = self:GetScript(n) self:SetScript(n, function(...) if old then old(...) end f(...) end) end
function Obj:CreateTexture() return setmetatable({ kind = "Texture", parent = self }, Obj) end
function Obj:CreateFontString() return setmetatable({ kind = "FontString", text = "", parent = self }, Obj) end
function Obj:GetParent() return rawget(self, "parent") end
function Obj:GetObjectType() return rawget(self, "kind") end
function Obj:SetSize(w, h) self.w, self.h = w, h end
function Obj:SetWidth(w) self.w = w end
function Obj:SetHeight(h) self.h = h end
function Obj:GetWidth() return self.w or 100 end
function Obj:GetHeight() return self.h or 100 end
function Obj:GetLeft() return 100 end
function Obj:GetRight() return 300 end
function Obj:GetTop() return 700 end
function Obj:GetBottom() return 500 end
function Obj:GetCenter() return 200, 600 end
function Obj:GetScale() return self.scale or 1 end
function Obj:SetScale(s) self.scale = s end
function Obj:GetEffectiveScale() return 1 end
function Obj:IsVisible() return self:IsShown() end
function Obj:GetStringHeight() return 40 end
function Obj:SetFocus() self.focus = true end
function Obj:ClearFocus() self.focus = false end
function Obj:IsMouseOver() return false end
function Obj:SetText(t) assert(t == nil or type(t) == "string" or type(t) == "number", "SetText non-string") self.text = t end
function Obj:GetText() return self.text end
function Obj:GetFrameLevel() return 1 end
function Obj:GetPoint() return "CENTER", nil, "CENTER", 0, 0 end
function Obj:SetValue(v) self.value = v if rawget(self, "scripts") and rawget(self, "scripts").OnValueChanged then rawget(self, "scripts").OnValueChanged(self, v) end end
function Obj:GetValue() return self.value or 0 end
function Obj:Click() if rawget(self, "scripts") and rawget(self, "scripts").OnClick then rawget(self, "scripts").OnClick(self, "LeftButton") end end
function Obj:IsOwned() return false end
function CreateFrame(kind, name, parent, template)
  local f = setmetatable({ kind = kind, parent = parent }, Obj)
  if name then _G[name] = f end
  return f
end
UIParent = CreateFrame("Frame")
GameTooltip = CreateFrame("Frame")
function issecretvalue() return false end

Minimap = CreateFrame("Frame")
function GetCursorPosition() return 200, 600 end
function UnitClass() return "Rogue", "ROGUE" end
RAID_CLASS_COLORS = { ROGUE = { r = 1, g = 0.96, b = 0.41 } }
said = {}
function SendChatMessage(m, ch) said[#said + 1] = ch .. ":" .. m end
function IsResting() return false end
function InCombatLockdown() return false end
function IsShiftKeyDown() return false end

-- v0.4: game Options (Settings) API, ESC list
UISpecialFrames = {}
Settings = { cats = {} }
function Settings.RegisterCanvasLayoutCategory(panel, name)
  local c = { panel = panel, name = name, ID = name }
  function c:GetID() return self.ID end
  return c
end
function Settings.RegisterAddOnCategory(c) Settings.cats[#Settings.cats + 1] = c end
function Settings.OpenToCategory(id) Settings.opened = id end
