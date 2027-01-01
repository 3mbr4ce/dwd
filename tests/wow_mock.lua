-- Minimal WoW API mock for the headless tests and the pictures (not loaded by the game). The same mock as in DSD and WSW.
local M = {}
local now, clock = 1000, 1765590000
local timers = {}
M.unknown = {}

M.clients = {}
function M.reset() timers = {} M.clients = {} M.combat = false end
-- the wall clock jumps (a new day) without running frames
function M.jump(s) clock = clock + s end
local function step(target)
  while true do
    table.sort(timers, function(a, b) return a.at < b.at end)
    local t = timers[1]
    if not t or t.at > target then break end
    table.remove(timers, 1)
    now = t.at
    if not t.cancelled then
      t.fn()
      if t.every then t.at = now + t.every timers[#timers + 1] = t end
    end
  end
  now = target
end

-- time passes in frames of 0.1 s: timers fire, shown frames get OnUpdate
function M.advance(s)
  local start, steps = now, math.max(1, math.floor(s / 0.1 + 0.5))
  for i = 1, steps do
    step(start + s * i / steps)
    for _, env in ipairs(M.clients) do
      for _, f in ipairs(env.frames()) do
        local sc = rawget(f, "scripts")
        if f.shown == true and sc and sc.OnUpdate then sc.OnUpdate(f, s / steps) end
      end
    end
  end
end

local Obj = {}
Obj.__index = function(t, k)
  local v = rawget(Obj, k)
  if v then return v end
  if type(k) ~= "string" or not k:match("^[A-Z]") then return nil end
  M.unknown[k] = true
  return function() end
end
function Obj:Show()
  if self.protected then assert(not M.combat, "protected window changed in combat") end
  local was = self.shown
  self.shown = true
  local s = rawget(self, "scripts")
  if was ~= true and s and s.OnShow then s.OnShow(self) end
end
function Obj:Hide()
  if self.protected then assert(not M.combat, "protected window changed in combat") end
  if self.shown ~= false then self.shown = false local s = rawget(self, "scripts") if s and s.OnHide then s.OnHide(self) end end end
function Obj:IsShown() return self.shown == true end
function Obj:SetScript(n, f) rawset(self, "scripts", rawget(self, "scripts") or {}) rawget(self, "scripts")[n] = f end
function Obj:GetScript(n) return rawget(self, "scripts") and rawget(self, "scripts")[n] end
function Obj:CreateTexture() return setmetatable({ kind = "Texture", parent = self, shown = true }, Obj) end
function Obj:CreateMaskTexture() return setmetatable({ kind = "MaskTexture", parent = self }, Obj) end
function Obj:SetWidth(w) rawset(self, "_w", w) end
function Obj:SetHeight(h) rawset(self, "_h", h) end
function Obj:GetHeight() return rawget(self, "_h") or 20 end
function Obj:GetStringHeight() return 14 end
function Obj:IsVisible() return self:IsShown() end
function Obj:SetFocus() self.focus = true end
function Obj:ClearFocus() self.focus = false end
function Obj:GetStringWidth() return #(tostring(self.text or "")) * 6 end
function Obj:GetVerticalScroll() return self.vscroll or 0 end
function Obj:SetVerticalScroll(v) self.vscroll = v end
function Obj:SetShown(v) if v then self:Show() else self:Hide() end end
function Obj:GetParent() return self.parent end
function Obj:SetParent(p) self.parent = p end
function Obj:IsMouseOver() return self.over or false end
function Obj:EnableKeyboard(v) assert(not v, "a frame that listens to the keyboard can swallow the key bindings") end
function Obj:SetPropagateKeyboardInput() error("blocked by the game") end
function Obj:CreateFontString() return setmetatable({ kind = "FontString", text = "", parent = self, shown = true }, Obj) end
function Obj:SetFont() return true end
function Obj:SetSize(w, h) rawset(self, "_w", w) rawset(self, "_h", h) end
function Obj:GetWidth() return rawget(self, "_w") or 100 end
function Obj:GetCenter() return 200, 600 end
function Obj:GetScale() return self.scale or 1 end
function Obj:SetScale(s) assert(type(s) == "number" and s > 0, "bad scale") self.scale = s end
function Obj:GetEffectiveScale() return 1 end
function Obj:SetText(t)
  assert(t == nil or type(t) == "string" or type(t) == "number", "SetText non-string: " .. type(t))
  local was = self.text
  self.text = t
  local s = rawget(self, "scripts")
  if self.kind == "EditBox" and was ~= t and s and s.OnTextChanged then s.OnTextChanged(self, false) end
end
function Obj:HasFocus() return false end
function Obj:GetText() return self.text end
function Obj:GetFrameLevel() return 1 end
function Obj:GetPoint() return "CENTER", nil, "CENTER", 0, 0 end
function Obj:SetValue(v) self.value = v local s = rawget(self, "scripts") if s and s.OnValueChanged then s.OnValueChanged(self, v) end end
function Obj:GetValue() return self.value or 0 end
function Obj:HookScript(n, f) local old = self:GetScript(n) self:SetScript(n, old and function(...) old(...) f(...) end or f) end
function Obj:Enable() self.disabled = nil end
function Obj:Disable() self.disabled = true end
function Obj:SetAttribute(k, v)
  assert(not M.combat, "attribute changed in combat")
  rawset(self, "attr", rawget(self, "attr") or {}) self.attr[k] = v
end
function Obj:GetAttribute(k) local a = rawget(self, "attr") return a and a[k] end
function Obj:GetLeft() return 100 end
function Obj:GetTop() return 500 end
-- a click: a secure button runs its macro first, then the scripts around it
function Obj:Click(b)
  if self.disabled then return false end
  b = b or "LeftButton"
  if self.secure and self:GetAttribute("type1") == "macro" and b == "LeftButton" and M.onMacro then M.onMacro(self:GetAttribute("macrotext1")) end
  local s = rawget(self, "scripts")
  if s and s.OnClick then s.OnClick(self, b) end
  if s and s.PostClick then s.PostClick(self, b) end
  return true
end
function Obj:IsOwned() return false end
function Obj:RegisterEvent(e) rawset(self, "events", rawget(self, "events") or {}) rawget(self, "events")[e] = true end
function Obj:UnregisterEvent(e) local v = rawget(self, "events") if v then v[e] = nil end end
function Obj:SetAlpha(a) assert(type(a) == "number", "alpha") self.alpha = a end
function Obj:SetRotation(r) assert(type(r) == "number", "rotation") end

M.Obj = Obj

-- a client: its own globals, its identity, its event frames
function M.newClient(identity)
  identity = identity or { first = "Tester" }
  local env = setmetatable({}, { __index = _G })
  env._G = env
  local frames = {}
  env.chat = {}
  env.sent = {}
  env.played = {}
  function env.GetTime() return now end
  function env.time(t) if t then return os.time(t) end return clock + math.floor(now - 1000) end
  env.date = os.date
  function env.CreateFrame(kind, name, parent, template)
    local f = setmetatable({ kind = kind, parent = parent, shown = true }, Obj)
    if name then env[name] = f end
    if template == "SecureActionButtonTemplate" then
      f.secure = true
      local p = f while p and p ~= env.UIParent do p.protected = true p = p.parent end
    end
    frames[#frames + 1] = f
    return f
  end
  env.UIParent = env.CreateFrame("Frame")
  env.Minimap = env.CreateFrame("Frame")
  env.GameTooltip = env.CreateFrame("Frame")
  env.UISpecialFrames = {}
  env.SlashCmdList = {}
  env.STANDARD_TEXT_FONT = "Fonts\\FRIZQT__.TTF"
  env.BackdropTemplateMixin = {}
  env.DEFAULT_CHAT_FRAME = { AddMessage = function(_, m) env.chat[#env.chat + 1] = m end }
  env.RAID_CLASS_COLORS = { ROGUE = { colorStr = "fffff569" }, WARRIOR = { colorStr = "ffc79c6e" }, MAGE = { colorStr = "ff3fc7eb" } }
  env.LOCALIZED_CLASS_NAMES_MALE = { ROGUE = "Rogue", WARRIOR = "Warrior", MAGE = "Mage" }
  env.ERR_CHAT_PLAYER_NOT_FOUND_S = "No player named '%s' is currently playing."
  env.C_Timer = {
    After = function(d, fn) timers[#timers + 1] = { at = now + d, fn = fn } end,
    NewTicker = function(d, fn) local t = { at = now + d, fn = fn, every = d } timers[#timers + 1] = t
      return { Cancel = function() t.cancelled = true end } end,
  }
  function env.issecretvalue() return false end
  function env.tinsert(t, v) table.insert(t, v) end
  function env.wipe(t) for k in pairs(t) do t[k] = nil end return t end
  env.unpack = unpack
  -- the world, as tests set it
  env.units = { player = { name = identity.first, surname = identity.surname, level = 30, class = "ROGUE", race = "Human",
    guid = "Player-1-" .. identity.first } }
  env.xp, env.xpMax = 4000, 9000
  local function u(unit) return env.units[unit] end
  function env.UnitExists(unit) return u(unit) ~= nil end
  function env.UnitIsPlayer(unit) return u(unit) ~= nil and u(unit).npc ~= true end
  function env.UnitIsUnit(a, b) return u(a) ~= nil and u(a) == u(b) end
  function env.UnitName(unit) local x = u(unit) if x then return x.name, x.surname end end
  function env.UnitGUID(unit) local x = u(unit) return x and x.guid end
  function env.UnitLevel(unit) local x = u(unit) return x and x.level end
  function env.UnitClass(unit) local x = u(unit) if x then return x.class, x.class end end
  function env.UnitRace(unit) local x = u(unit) if x then return x.race, x.race end end
  function env.UnitIsEnemy(_, unit) local x = u(unit) return x and x.enemy or false end
  function env.UnitAffectingCombat(unit) local x = u(unit) return x and x.combat or false end
  function env.UnitFactionGroup() return "Alliance" end
  function env.UnitIsFeignDeath() return false end
  function env.UnitXP() return env.xp end
  function env.UnitXPMax() return env.xpMax end
  function env.GetGuildInfo() return nil end
  function env.GetAverageItemLevel() return 41.6 end
  function env.GetPVPLifetimeStats() return 12 end
  function env.IsInInstance() return false, "none" end
  function env.IsInRaid() return false end
  function env.GetNumSubgroupMembers() return env.groupN or 0 end
  function env.GetNumGroupMembers() return env.groupN or 0 end
  function env.GetRealZoneText() return "Hillsbrad Foothills" end
  function env.GetSubZoneText() return "Tarren Mill" end
  function env.GetPlayerInfoByGUID(guid)
    for _, x in pairs(env.units) do
      if x.guid == guid then return x.class, x.class, x.race, x.race, 2, x.name, "" end
    end
  end
  env.Settings = {
    RegisterCanvasLayoutCategory = function(panel, name) env.optionsPanel = panel
      return { GetID = function() return 42 end, name = name } end,
    RegisterAddOnCategory = function(cat) env.optionsCategory = cat end,
    OpenToCategory = function(id) env.openedCategory = id end,
  }
  function env.PlaySound(id, ch) env.played[#env.played + 1] = "soundkit:" .. tostring(id) return true end
  function env.PlaySoundFile(file, ch) env.played[#env.played + 1] = file return true, 1 end
  env.C_DeathRecap = { GetRecapEvents = function() return env.recap end }
  env.C_ChatInfo = {
    RegisterAddonMessagePrefix = function() return true end,
    SendAddonMessage = function(prefix, msg, ch, to)
      assert(#msg <= 255, "addon message too long: " .. #msg)
      env.sent[#env.sent + 1] = { prefix = prefix, msg = msg, to = to }
      if M.route then M.route(env, prefix, msg, ch, to) end
      return true
    end,
  }
  function env.GetCursorPosition() return 200, 600 end
  function env.fire(event, ...)
    for _, f in ipairs(frames) do
      local ev = rawget(f, "events")
      local s = rawget(f, "scripts")
      if ev and ev[event] and s and s.OnEvent then s.OnEvent(f, event, ...) end
    end
  end
  -- a key press: Escape hides all shown special frames, like the game's CloseSpecialWindows; other keys go to the bindings
  function env.debugstack() return M.stack or "" end
  function env.closeSpecial()
    local found
    for _, n in ipairs(env.UISpecialFrames) do if env[n]:IsShown() then env[n]:Hide() found = true end end
    M.advance(0.05)
    return found
  end
  function env.key(k)
    for _, f in ipairs(frames) do local s = rawget(f, "scripts") assert(not (s and (s.OnKeyDown or s.OnKeyUp)), "keyboard script") end
    return k == "ESCAPE" and env.closeSpecial() and "window" or "game"
  end
  function env.frames() return frames end
  env.filters = {}
  function env.ChatFrame_AddMessageEventFilter(event, fn) env.filters[#env.filters + 1] = { event = event, fn = fn } end
  -- a system line as the chat frame would show it: nil when a filter hid it
  function env.systemLine(text)
    for _, f in ipairs(env.filters) do
      if f.event == "CHAT_MSG_SYSTEM" and f.fn(nil, "CHAT_MSG_SYSTEM", text) then return nil end
    end
    env.chat[#env.chat + 1] = text
    return text
  end
  -- for DWD
  env.resting = false
  env.COMBATLOG_XPGAIN_FIRSTPERSON = "%s dies, you gain %d experience."
  env.COMBATLOG_XPGAIN_EXHAUSTION1 = "%s dies, you gain %d experience. (%s exp %s bonus)"
  function env.GetMaxPlayerLevel() return 60 end
  function env.IsXPUserDisabled() return env.xpOff or false end
  function env.GetXPExhaustion() return env.rested end
  function env.GetBuildInfo() return "1.0", "1", "x", 16001 end
  function env.UnitIsDead(unit) local x = u(unit) return x and x.dead or false end
  env.InCombatLockdown = function() return M.combat or false end
  env.IsResting = function() return env.resting end
  env.GetLocale = function() return identity.locale or "enUS" end
  M.clients[#M.clients + 1] = env
  return env
end

-- load the addon's .toc file list into a client
function M.load(env, dir)
  local ns = {}
  for line in io.lines(dir .. "/DWD.toc") do
    if line:match("^[^#].*%.lua$") then
      local chunk = assert(loadfile(dir .. "/" .. line:gsub("\\", "/")))
      setfenv(chunk, env)
      chunk("DWD", ns)
    end
  end
  env.DWD = ns
  return ns
end

return M
