-- DWD: Ding When Done - English (base language) and the live language switch
--
-- English is the base language: every text in DWD is looked up as L["English text"], and the English
-- text itself is the fallback. A missing translation therefore always shows English, never an error.
-- Other languages (see deDE.lua) register a table in DWD.Locales[code].
--
-- The language does NOT depend on the game client: DWD.SetLanguage("deDE" | "enUS" | "auto") switches
-- the table L reads from at any time, and the UI re-applies its texts right away (no /reload).
local _, DWD = ...

DWD.Locales = DWD.Locales or {}

local active = nil   -- translation table in use (nil = English)

local L = setmetatable({}, {
  __index = function(_, key)
    local t = active
    local v = t and t[key]
    if v ~= nil then return v end
    return key
  end,
  __newindex = function() end,   -- L is read-only; languages fill DWD.Locales[code]
})
DWD.L = L
DWD.LOCALE = "enUS"
DWD.LANGUAGES = { "enUS", "deDE" }
DWD.LANGUAGE_NAMES = { enUS = "English", deDE = "Deutsch" }

-- code: "enUS", "deDE" or "auto" (follow the game client). Returns the code actually used.
function DWD.SetLanguage(code)
  if code == nil or code == "auto" then
    code = (GetLocale and GetLocale()) or "enUS"
  end
  if code ~= "enUS" and DWD.Locales[code] then
    active = DWD.Locales[code]
  else
    active = nil
    code = "enUS"
  end
  DWD.LOCALE = code
  return code
end
