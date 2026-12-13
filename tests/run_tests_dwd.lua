-- Headless smoke test for DWD (not loaded by the game). Run from the DWD folder: lua5.1 tests/run_tests_dwd.lua
local here = (arg[0]:match("^(.*)/[^/]*$") or ".")
dofile(here .. "/wow_mock.lua")
local dir = arg[1] or (here .. "/..")
local DWD = {}
for line in io.lines(dir .. "/DWD.toc") do
  if not line:match("^##") and line:match("%S") then
    assert(loadfile(dir .. "/" .. line:gsub("\\", "/")))("DWD", DWD)
  end
end
local ev = rawget(DWD.eventFrame, "scripts").OnEvent
local tick = rawget(DWD.eventFrame, "scripts").OnUpdate
local function step(s) for _ = 1, math.floor(s / 0.25) do advance(0.25) tick(nil, 0.25) end end
setXP(100, 5000)
ev(nil, "ADDON_LOADED", "DWD")
ev(nil, "PLAYER_ENTERING_WORLD")
local ui, UI = DWD.ui, DWD.UI
assert(ui.frame:IsShown() and not ui.expanded)
assert(DWD.Tour and DWDDB.settings.tourSeen == false)
print("tour offered:", rawget(_G, "DWDTourBubble"):IsShown())
rawget(_G, "DWDTourBubble"):Hide()

local function kill(name, amt, lvl)
  targetName, targetDead, targetLevel = name, true, lvl
  ev(nil, "CHAT_MSG_COMBAT_XP_GAIN", string.format("%s dies, you gain %d experience.", name, amt))
  setXP(UnitXP() + amt)
  ev(nil, "PLAYER_XP_UPDATE", "player")
  step(1)
end

-- session 1 via STOP -> popup -> SAVE
ui.startBtn:Click()
for i = 1, 4 do step(149) kill("Defias Thug", 50, 18) end
print("detail:", ui.detailText.text, "|", ui.totalText.text, "| stop label:", ui.stopBtn.label.text)
ui.stopBtn:Click()
assert(ui.popup:IsShown(), "popup")
print("popup default:", ui.popup.edit:GetText(), "| status:", ui.statusText.text, "| stop label:", ui.stopBtn.label.text)
ui.popup.edit:SetText("Westfall Thugs")
ui.popup.save:Click()
assert(#DWDDB.history == 1 and DWDDB.history[1].name == "Westfall Thugs")
assert(DWD.Core.S.state == "ready", "reset after save")

-- session 2: enter in edit box
ui.startBtn:Click()
for i = 1, 9 do step(130) kill(i % 2 == 0 and "Riverpaw Gnoll" or "Harvest Golem", 45, 19) end
step(30)
ui.stopBtn:Click()
rawget(ui.popup.edit, "scripts").OnEnterPressed(ui.popup.edit)
print("rec2", DWDDB.history[1].id, DWDDB.history[1].name, DWDDB.history[1].kills, DWDDB.history[1].xp)

-- discard
ui.startBtn:Click() kill("Murloc", 10, 12) ui.stopBtn:Click()
ui.popup.discard:Click() ui.popup.discard:Click()
assert(#DWDDB.history == 2 and DWD.Core.S.state == "ready")

-- easter egg
rawget(ui.slashTag, "scripts").OnClick(ui.slashTag)
print("said:", said[1])

-- expand downwards / tabs
ui.expandBtn:Click()
local H = UI.pages.history
H.refresh()
print("hist row:", H.list.rows[1].cells[2].text, H.list.rows[2].cells[2].text, "| best:", H.best.text)
H.list.rows[1].edit:Click()
assert(ui.popup.mode == "rename")
ui.popup.edit:SetText("Gnolls & Golems") ui.popup.save:Click()
print("renamed:", DWDDB.history[1].name)
H.list.rows[2].aBtn:Click() H.list.rows[1].bBtn:Click()
UI.selectTab("compare")
local C = UI.pages.compare
for _, r in ipairs(C.rows) do print(string.format("  %-28s | %22s | %22s | %s", r.label.text, r.a.text, r.b.text, r.d.text)) end
print("verdict:", C.verdict.text, "| hl A", C.cardA.dwdHighlight, "B", C.cardB.dwdHighlight)
-- advanced side window
DWDDB.settings.advancedCompare = true
UI.selectTab("compare")
print("side shown:", ui.side:IsShown(), "rows visible:", C.advList.rowsN, "page h", C.height())
C.advSide = "b" C.refreshSide()
print("side:", C.sideNote.text, #C.advList.data)
print("sim:", C.simVerdict.text)
-- settings
UI.selectTab("settings")
local S = UI.pages.settings
for _, sub in ipairs({ "appearance", "layout", "xpbar", "visibility", "language", "comparison", "general", "about" }) do
  S.sub = sub S.refresh()
end
-- layout editor: hide title elements -> header gone
local pv = S.preview
for _, n in ipairs({ "icon", "title", "slash", "lock" }) do rawget(pv.hot[n], "scripts").OnClick(pv.hot[n]) end
print("header visible real:", ui.mini.header:IsShown(), "mini height:", ui.mini.height)
rawget(pv.hot.hint, "scripts").OnClick(pv.hot.hint)
print("hint shown real:", ui.hintText:IsShown(), "preview hint alpha shown:", pv.el.hint:IsShown())
DWD.Mini.moveRow("detail", -1)
print("order:", table.concat(DWDDB.settings.miniOrder, ","))
S.resetLayout:Click()
print("after reset layout header:", ui.mini.header:IsShown(), table.concat(DWDDB.settings.miniOrder, ","))
-- xp bar
S.cbXP:Click()
print("xpbar shown:", ui.xpbar:IsShown(), ui.xpbar.n)
-- visibility
S.visBar.buttons[2]:Click()
ev(nil, "PLAYER_REGEN_DISABLED")
print("in combat hidden:", not ui.frame:IsShown())
ev(nil, "PLAYER_REGEN_ENABLED")
print("after combat shown:", ui.frame:IsShown())
S.visBar.buttons[1]:Click()
-- v0.4: game Options page, ESC, demo mode, resize grip
print("options registered:", #Settings.cats, Settings.cats[1] and Settings.cats[1].name, "esc:", UISpecialFrames[1])
SlashCmdList.DWD("about")
print("about opens:", Settings.opened)
local histBefore = #DWDDB.history
S.cbDemo:Click()
print("demo on:", DWD.Demo.on, "history:", #DWD.DB.history(), "sel:", UI.sel.a, UI.sel.b)
ui.startBtn:Click()
print("demo start blocked:", DWD.Core.S.state)
UI.refreshAll()
print("demo readout:", ui.mini.el.time.value and ui.mini.el.time.value.text or "?")
S.cbDemo:Click()
print("demo off:", DWD.Demo.on, "history back:", #DWD.DB.history() == histBefore)
print("grip shown:", ui.grip:IsShown())
-- language & skin
S.langBar.buttons[3]:Click()
print("DE:", ui.stopBtn.label.text, ui.tabs.buttons[1].label.text, S.subBar1.buttons[2].label.text, "|", ui.statusText.text)
S.skinBar.buttons[2]:Click()
S.langBar.buttons[2]:Click()
-- tour
DWD.Tour.start()
local n = 0
local bubble = rawget(_G, "DWDTourBubble")
while DWD.Tour.active and n < 60 do n = n + 1 bubble.next:Click() end
print("tour steps clicked:", n, "steps:", #DWD.Tour.STEPS, "active:", DWD.Tour.active, "advanced restored:", DWDDB.settings.advancedCompare)
-- level up -> popup without focus
ui.startBtn:Click()
kill("Kobold", 30, 5)
ev(nil, "CHAT_MSG_COMBAT_XP_GAIN", "Kobold dies, you gain 999 experience.")
setXP(UnitXP() + 999 - 5000, 6000) ev(nil, "PLAYER_XP_UPDATE", "player")
ev(nil, "PLAYER_LEVEL_UP", 21)
step(2)
print("levelup popup:", ui.popup:IsShown(), "focus:", ui.popup.edit.focus, DWD.Core.S.state, DWD.Core.S.kills)
-- logout keeps unsaved
ev(nil, "PLAYER_LOGOUT")
print("export:", DWDDB.session.state, DWDDB.session.archived)
-- minimap
rawget(ui.minimapButton, "scripts").OnClick(ui.minimapButton, "LeftButton")
print("after minimap click shown:", DWDDB.settings.shown)
for _, c in ipairs({ "help", "status", "check", "save", "discard", "tour" }) do SlashCmdList.DWD(c) end
DWD.Tour.stop()
local u = {} for k in pairs(unknownMethods) do u[#u + 1] = k end table.sort(u)
print("unknown methods:", table.concat(u, ", "))
print("ALL OK")
