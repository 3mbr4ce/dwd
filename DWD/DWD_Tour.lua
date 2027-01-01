-- DWD: Ding When Done - the guided tour: a short walk through the small window and every page, with sample data.
-- New players are asked once whether they want it. Nothing in the tour is saved.
local _, DWD = ...

local L = DWD.L
local T, DB, UI = DWD.Theme, DWD.DB, DWD.UI
local ui = UI.ui

local Tour = { active = false, step = 0 }
DWD.Tour = Tour
local W = 340

-- open = the page the step shows (none: only the small window), at = what the gold frame marks
local function mini(name) return function() return ui.mini.el[name] end end
local function small() return ui.frame end
local function tab(key) return function() return ui.tabs[key] end end
local function setting(page) return function() return DWD.Settings.open(page) end end

Tour.STEPS = {
  { at = small, title = "Welcome to DWD", text = "DWD shows how long you still need to your next level. This tour uses sample data, and nothing is saved." },
  { at = function() return ui.mini.el.time, ui.mini.el.kills end, title = "Time and kills left", text = "How long you still need, and how many kills, if you keep this pace." },
  { at = mini("button"), title = "One button", text = "Start begins a session. Stop and save ends it and asks for a name. At a level up DWD stops by itself." },
  { at = mini("detail"), title = "Your pace", text = "XP per minute, XP per kill and your kills. Only mob kills count. Quest XP is left out." },
  { at = function() return ui.mini.expand end, title = "The big window", text = "The + opens it. The X hides DWD, and /dwd brings it back." },
  { open = "home", at = function() return ui.big end, title = "Home", text = "Everything about this session, your last sessions and your best spot." },
  { open = "history", at = function() return UI.pages.history.detail end, title = "History", text = "Your last 50 sessions. Click one to see all its numbers, rename it, delete it or compare it." },
  { open = "compare", at = function() return UI.pages.compare.verdictCard end, title = "Compare", text = "Pick two sessions as A and B. DWD tells you which spot gives more XP per minute." },
  { open = "compare", at = function() return UI.pages.compare.seg end, title = "Look deeper", text = "In depth lists every kill and every mob. Plan a session shows what both spots give you with breaks." },
  { open = setting("small"), at = function() return DWD.Settings.w.contents.small.preview.root end, title = "Make it yours", text = "In Settings you choose the language, the look and what the small window shows. Click a part to hide it." },
  { at = small, title = "That's it", text = "Press Start and go farm. Good luck with your next ding!" },
}

local function build()
  local b = UI.window("DWDTourBubble", "FULLSCREEN_DIALOG")
  ui.bubble = b
  b.bg.see, b.shadow.see = nil, nil
  T.setBorder(b, "gold")
  b:SetSize(W, 170)
  b.count = T.text(b, 11.5, "dim") b.count:SetPoint("TOPLEFT", 16, -13)
  b.title = T.text(b, 16, "gold") b.title:SetPoint("TOPLEFT", 16, -30)
  b.text = T.wrap(T.text(b, 12.5, "ink"), W - 32)
  b.text:SetPoint("TOPLEFT", 16, -54)
  b.text:SetJustifyV("TOP")
  b.close = T.closeButton(b, 20)
  b.close:SetPoint("TOPRIGHT", -10, -10)
  b.close.onClick = function() Tour.stop() end
  b.next = T.button(b, "", nil, 26, "go") b.next:SetPoint("BOTTOMRIGHT", -14, 14)
  b.back = T.button(b, "", nil, 26, "btn") b.back:SetPoint("BOTTOMLEFT", 14, 14)
  b.next.onClick = function() Tour.next() end
  b.back.onClick = function() Tour.prev() end
  T.onEscape(b, 1, function() Tour.stop() end)
  -- the pulsing gold frame; clicks go through it
  local g = CreateFrame("Frame", nil, UIParent)
  ui.glow = g
  g:SetFrameStrata("FULLSCREEN")
  g:Hide()
  local e = {}
  for i = 1, 4 do e[i] = g:CreateTexture(nil, "OVERLAY") e[i]:SetColorTexture(1, 0.82, 0, 1) end
  e[1]:SetPoint("TOPLEFT") e[1]:SetPoint("TOPRIGHT") e[1]:SetHeight(2)
  e[2]:SetPoint("BOTTOMLEFT") e[2]:SetPoint("BOTTOMRIGHT") e[2]:SetHeight(2)
  e[3]:SetPoint("TOPLEFT") e[3]:SetPoint("BOTTOMLEFT") e[3]:SetWidth(2)
  e[4]:SetPoint("TOPRIGHT") e[4]:SetPoint("BOTTOMRIGHT") e[4]:SetWidth(2)
  g:SetScript("OnUpdate", function(self) self:SetAlpha(0.65 + 0.35 * math.sin(GetTime() * 5)) end)
end

local function place(frame)
  local b = ui.bubble
  b:SetScale(frame:GetScale() or 1)
  b:ClearAllPoints()
  if frame == ui.big then b:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 20, 20) return end
  if (frame:GetLeft() or 0) > W + 24 then b:SetPoint("TOPRIGHT", frame, "TOPLEFT", -14, 0)
  else b:SetPoint("TOPLEFT", frame, "TOPRIGHT", 14, 0) end
end

function Tour.refresh()
  local b = ui.bubble
  if not b or not b:IsShown() and not Tour.active then return end
  if Tour.active then
    local st = Tour.STEPS[Tour.step]
    b.count:SetText(string.format(L["Step %d of %d"], Tour.step, #Tour.STEPS))
    b.title:SetText(L[st.title]) b.text:SetText(L[st.text])
    b.back:SetLabel(L["Back"], true) b.back:SetShown(Tour.step > 1)
    b.next:SetLabel(L[Tour.step == #Tour.STEPS and "Done" or "Next"], true)
  else
    b.count:SetText("DWD " .. DWD.VERSION)
    b.title:SetText(L["New here?"]) b.text:SetText(L["The tour shows you every part of DWD in a minute."])
    b.back:SetLabel(L["No thanks"], true) b.back:Show()
    b.next:SetLabel(L["Start tour"], true)
  end
  b:SetHeight(54 + math.ceil(b.text:GetStringHeight() or 30) + 16 + 26 + 14)
end

local function go(i)
  local st = Tour.STEPS[i]
  Tour.step = i
  if type(st.open) == "function" then st.open() elseif st.open then UI.showBig(true, st.open) else UI.showBig(false) end
  Tour.refresh()
  place(st.open and ui.big or ui.frame)
  ui.bubble:Show()
  local a, z = st.at()
  ui.glow:ClearAllPoints()
  ui.glow:SetPoint("TOPLEFT", a, "TOPLEFT", -4, 4)
  ui.glow:SetPoint("BOTTOMRIGHT", z or a, "BOTTOMRIGHT", 4, -4)
  ui.glow:Show()
end

function Tour.start()
  if not ui.frame then return end
  if not ui.bubble then build() end
  if Tour.active then return go(1) end
  DB.settings().tourSeen = true
  Tour.hadDemo = DWD.Demo.on
  Tour.active = true
  -- the tour shows all parts of the small window, whatever is hidden
  Tour.hidden, DB.settings().miniHidden = DB.settings().miniHidden, {}
  Tour.shown = DB.settings().shown
  DWD.Demo.set(true)
  UI.pages.compare.view = 1
  DWD.Mini.show(true)
  go(1)
end

function Tour.next()
  if not Tour.active then return Tour.start() end
  if Tour.step == #Tour.STEPS then Tour.stop() else go(Tour.step + 1) end
end

function Tour.prev()
  if not Tour.active then return Tour.stop() end
  if Tour.step > 1 then go(Tour.step - 1) end
end

-- puts everything back; also answers "No thanks" (not when you only log out before answering)
function Tour.stop(logout)
  if ui.bubble then ui.bubble:Hide() ui.glow:Hide() end
  if not logout then DB.settings().tourSeen = true end
  if not Tour.active then return end
  Tour.active, Tour.step = false, 0
  if Tour.hidden then DB.settings().miniHidden, Tour.hidden = Tour.hidden, nil end
  if not Tour.hadDemo then DWD.Demo.set(false) end
  UI.showBig(false)
  DWD.Mini.applyAll()
  DWD.Mini.show(Tour.shown)
end

-- first login: a small question beside the small window
function Tour.offer()
  if Tour.active or not ui.frame or not ui.frame:IsShown() then return end
  if not ui.bubble then build() end
  Tour.refresh()
  place(ui.frame)
  ui.bubble:Show()
  Tour.refresh()
end
