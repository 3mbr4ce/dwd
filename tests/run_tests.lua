-- Headless tests for DWD (not loaded by the game). Run in the main folder: lua5.1 tests/run_tests.lua
local M = dofile("tests/wow_mock.lua")
local passed, failed = 0, 0
local function ok(v, name) if v then passed = passed + 1 else failed = failed + 1 print("FAILED: " .. name) end end
local function eq(a, b, name) ok(a == b, name .. " (got " .. tostring(a) .. ", want " .. tostring(b) .. ")") end

local E, D, UI, ui, Mini, Core, DB
local function login(opt)
  opt = opt or {}
  M.reset()
  E = M.newClient({ first = "Aric", locale = opt.locale })
  E.units.player.level = 20
  E.xp, E.xpMax = opt.xp or 100, 5000
  E.DWDDB = opt.db
  D = M.load(E, "DWD") D.testing = true
  UI, ui, Mini, Core, DB = D.UI, D.ui, D.Mini, D.Core, D.DB
  E.fire("ADDON_LOADED", "DWD") E.fire("PLAYER_LOGIN") E.fire("PLAYER_ENTERING_WORLD", true, false)
  M.advance(0.5)
end
local function seen() return { settings = { tourSeen = true } } end
local function S() return E.DWDDB.settings end
local function slash(t) E.SlashCmdList.DWD(t) end
local function said(text) for _, l in ipairs(E.chat) do if l:find(text, 1, true) then return true end end return false end
local function label(b) return b.label:GetText() end
local function kill(name, xp, lvl)
  E.units.target = { name = name, level = lvl, dead = true }
  E.fire("CHAT_MSG_COMBAT_XP_GAIN", string.format("%s dies, you gain %d experience.", name, xp))
  E.xp = E.xp + xp
  E.fire("PLAYER_XP_UPDATE", "player")
  M.advance(1)
end
local function button() return ui.mini.el.button end

---------------------------------------------------------------- first start
login()
ok(ui.frame:IsShown(), "small window on first start")
ok(not ui.big:IsShown(), "big window stays closed")
ok(ui.bubble and ui.bubble:IsShown(), "new players are asked about the tour")
eq(D.LOCALE, "enUS", "English client, English DWD")
ui.bubble.back:Click()
ok(not ui.bubble:IsShown() and S().tourSeen, "No thanks is remembered")
UI.showBig(true, "home")
ok(UI.pages.home.main.first:IsShown(), "first day page")
eq(UI.pages.home.main.suite:GetText(), "Part of WASD AddOn Suite by 3mbr4ce", "suite line on the first page")
login({ locale = "deDE" })
eq(D.LOCALE, "deDE", "German client, German DWD")

---------------------------------------------------------------- a session: start, kills, stop, save
login({ db = seen() })
ok(not (ui.bubble and ui.bubble:IsShown()), "no tour question for known players")
eq(label(button()), "Start", "button starts")
button():Click()
eq(Core.S.state, "running", "session runs")
eq(label(button()), "Stop and save", "button stops")
for _ = 1, 4 do M.advance(149) kill("Defias Thug", 50, 18) end
eq(Core.S.kills, 4, "four kills") eq(Core.S.xpGained, 200, "200 XP")
E.fire("QUEST_TURNED_IN", 1, 300, 0) E.xp = E.xp + 300 E.fire("PLAYER_XP_UPDATE", "player") M.advance(3)
eq(Core.S.kills, 4, "a quest is not a kill") eq(Core.S.excludedQuest, 300, "quest XP is left out")
ok(ui.mini.el.hint:GetText():find("300"), "hint shows the quest XP")
ok(ui.mini.el.detail:GetText():find("4 kills"), "detail line")
UI.showBig(true, "home")
local home = UI.pages.home
eq(home.main.tiles[4].b:GetText(), "50", "XP per kill on Home")
eq(home.main.kills[1].a:GetText(), "Defias Thug", "latest kill on Home")
ok(home.main.table.rows[1].cells[1]:GetText() == "This session", "running session in the list")
button():Click()
ok(ui.popup:IsShown() and Core.S.state == "stopped", "Stop opens the name window")
eq(label(button()), "Save session", "button saves")
ok(ui.popup.edit:GetText():find("Hillsbrad"), "suggested name is the zone")
ui.popup.edit:SetText("  Westfall Thugs ") ui.popup.save:Click()
eq(#E.DWDDB.history, 1, "one session saved") eq(E.DWDDB.history[1].name, "Westfall Thugs", "with its name")
eq(Core.S.state, "ready", "ready for the next one") ok(said("Session saved: Westfall Thugs"), "chat says so")

-- later, then discard with two clicks
button():Click() kill("Murloc", 10, 12) button():Click()
ui.popup.close:Click()
eq(Core.S.state, "stopped", "Later keeps the session") ok(not ui.popup:IsShown(), "window closed")
button():Click() ok(ui.popup:IsShown(), "button opens it again")
ui.popup.discard:Click() eq(Core.S.state, "stopped", "first click only asks")
ui.popup.discard:Click() eq(Core.S.state, "ready", "second click throws away") eq(#E.DWDDB.history, 1, "nothing saved")
button():Click() kill("Murloc", 10, 12) button():Click()
ui.popup.discard:Click() M.advance(5) ui.popup.discard:Click()
eq(Core.S.state, "stopped", "the question times out") slash("discard")

-- a second session, saved with Enter
button():Click()
for i = 1, 9 do M.advance(130) kill(i % 2 == 0 and "Riverpaw Gnoll" or "Harvest Golem", 45, 19) end
button():Click() ui.popup.edit:GetScript("OnEnterPressed")(ui.popup.edit)
eq(#E.DWDDB.history, 2, "Enter saves")

---------------------------------------------------------------- history
UI.showBig(true, "history")
local H = UI.pages.history
eq(#H.list.data, 2, "two rows")
H.list.rows[2]:Click()
eq(H.detail.name:GetText(), "Westfall Thugs", "a click shows the session")
H.detail.rename:Click() eq(ui.popup.mode, "rename", "rename opens the name window") ok(not ui.popup.discard:IsShown(), "without Throw away")
ui.popup.edit:SetText("Thugs") ui.popup.save:Click()
eq(E.DWDDB.history[2].name, "Thugs", "renamed") eq(#E.DWDDB.history, 2, "nothing else changed")
H.detail.a:Click() eq(UI.sel.a, 1, "used as A")
H.list.rows[1]:Click() H.detail.b:Click() eq(UI.sel.b, 2, "used as B")
ok(H.detail.cmp:IsShown(), "Compare button appears") H.detail.cmp:Click()
eq(UI.activeTab, "compare", "opens Compare")

---------------------------------------------------------------- compare
local C = UI.pages.compare
eq(#C.table.data, 14, "14 rows side by side")
local rates = D.Stats.compare(UI.getRecord(1), UI.getRecord(2))
eq(C.verdict:GetText(), rates.winner:upper() .. " is the better spot", "verdict")
for v = 2, 3 do C.seg.buttons[v]:Click() eq(C.view, v, "view " .. v) end
for v = 1, 3 do C.view = 2 C.depthView = v C:Refresh() ok(#C.depth[v][1].list.data > 0, "in depth " .. v) end
eq(#C.depth[1][2].list.data, 9, "every kill is listed")
C.view = 3 C:Refresh() eq(#C.planTable.data, 7, "plan rows")
C.clear:Click() ok(UI.sel.a == nil and UI.sel.b == nil, "cleared")
ok(C.planVerdict:GetText():find("Pick"), "plan without sessions") C.view = 1 C:Refresh() ok(C.pick:IsShown(), "asks for two sessions")
C.slots.a:Click() ok(D.Theme.menuOpen(), "drop-down opens") C.slots.a.menu.items[2]:Click() eq(UI.sel.a, 2, "picked from the list")
UI.setSlot("b", 2) eq(UI.sel.b, 2, "same session moves over") eq(UI.sel.a, nil, "never on both sides")
-- delete
UI.selectTab("history") H.list.rows[1]:Click() H.detail.delete:Click() eq(#E.DWDDB.history, 2, "delete asks first")
H.detail.delete:Click() eq(#E.DWDDB.history, 1, "deleted")

---------------------------------------------------------------- settings
local Set = D.Settings
for _, lang in ipairs({ "deDE", "enUS" }) do
  for _, look in ipairs({ "classic", "modern" }) do
    S().skin = look UI.setLanguage(lang) Set.changed()
    for _, k in ipairs({ "general", "small", "when", "xpbar", "data", "fine", "about" }) do Set.open(k) end
    for _, t in ipairs({ "home", "history", "compare" }) do UI.selectTab(t) end
  end
end
Set.open("general")
local G = Set.w.contents.general
G.language.buttons[2]:Click() eq(D.LOCALE, "deDE", "Deutsch at once") eq(label(button()), "Start", "German button") eq(ui.tabs.history.label:GetText(), "Verlauf", "German tab")
eq(Set.w.suite.text:GetText(), "Teil der WASD AddOn Suite von 3mbr4ce", "German suite line")
G.language.buttons[1]:Click() eq(ui.tabs.history.label:GetText(), "History", "English again")
G.skin.buttons[2]:Click() eq(D.Theme.look, "blizzard", "Blizzard look") G.skin.buttons[1]:Click() eq(D.Theme.look, "modern", "Modern look")
G.scale:GetScript("OnMouseWheel")(G.scale, 1) eq(ui.big:GetScale(), 1.05, "window size") eq(ui.frame:GetScale(), 1.05, "both windows")
Set.w.reset:Click() eq(S().scale, 100, "page reset")
Set.w.search:SetText("rested") ok(Set.w.hits[1]:IsShown(), "search finds something") Set.w.hits[1]:Click() eq(Set.w.page.current, "xpbar", "and opens its page")
-- small window editor
Set.open("small")
local P = Set.w.contents.small
for _, n in ipairs({ "icon", "title", "slash", "lock" }) do P.preview.hot[n]:Click() end
ok(not ui.mini.header:IsShown(), "title bar goes away") ok(P.preview.header:IsShown(), "but not in the preview")
ok(ui.mini.close:IsShown() and ui.mini.expand:IsShown(), "X and + stay")
P.preview.hot.hint:Click() ok(not ui.mini.rows.hint:IsShown(), "row without parts is gone")
P.showAll:Click() ok(ui.mini.header:IsShown() and ui.mini.rows.hint:IsShown(), "Show everything")
S().numberSize, S().miniWidth = 48, 300 Set.changed() ok(ui.frame:GetWidth() > 330, "big numbers make the small window wider") Set.w.reset:Click() eq(ui.frame:GetWidth(), 402, "normal width")
S().miniOrder = { "hint", "detail", "controls", "readout" } Set.changed() Set.w.reset:Click() eq(table.concat(S().miniOrder, " "), "readout controls detail hint", "reset brings the order back")
ok(DB.DEFAULTS.miniOrder ~= S().miniOrder and DB.DEFAULTS.miniHidden ~= S().miniHidden, "defaults are copied")
-- XP bar
Set.open("xpbar") local X = Set.w.contents.xpbar
X.xpBar:Click() ok(ui.xpbar:IsShown(), "XP bar on") eq(ui.xpbar.n, 10, "ten parts") E.rested = 500 UI.refreshAll() X.xpBar:Click() ok(not ui.xpbar:IsShown(), "XP bar off")
-- when to show
Set.open("when") local V = Set.w.contents.when UI.showBig(false)
V.visibility.buttons[2]:Click() E.fire("PLAYER_REGEN_DISABLED") ok(not ui.frame:IsShown(), "hidden in combat")
E.fire("PLAYER_REGEN_ENABLED") ok(ui.frame:IsShown() and S().shown, "back after combat")
V.visibility.buttons[3]:Click() ok(not ui.frame:IsShown(), "only in combat") V.visibility.buttons[1]:Click()
V.hideResting:Click() E.resting = true E.fire("PLAYER_UPDATE_RESTING") ok(not ui.frame:IsShown(), "hidden in inns") E.resting = false E.fire("PLAYER_UPDATE_RESTING") V.hideResting:Click()
V.fadeIdle:Click() M.advance(0.5) eq(ui.frame.alpha, 0.4, "faded") ui.frame.over = true M.advance(0.5) eq(ui.frame.alpha, 1, "mouse brings it back") ui.frame.over = nil V.fadeIdle:Click()
-- data
Set.open("data") local Da = Set.w.contents.data local before = #E.DWDDB.history
Da.demo:Click() eq(#DB.history(), 10, "sample data") button():Click() eq(Core.S.state, "ready", "no session during sample data")
Da.delete:Click() Da.delete:Click() eq(#E.DWDDB.history, before, "sample data protects your sessions")
Da.demo:Click() eq(#DB.history(), before, "your data is back")
Da.delete:Click() eq(#E.DWDDB.history, before, "delete all asks") Da.delete:Click() eq(#E.DWDDB.history, 0, "all deleted")
-- about
slash("about") local A = Set.w.contents.about eq(#A.list, 4, "four addons") eq(Set.w.page.current, "about", "/dwd about opens the page")
eq(table.concat({ A.list[1].cmd:GetText(), A.list[2].cmd:GetText(), A.list[3].cmd:GetText(), A.list[4].cmd:GetText() }, " "), "/awa /dsd /dwd /wsw", "in the suite's order")
Set.open("general") Set.w.suite:Click() eq(Set.w.page.current, "about", "the suite line opens it too")
local opt = D.Options.panel opt:GetScript("OnShow")(opt) UI.showBig(false) opt.open:Click() ok(ui.big:IsShown() and Set.w.page.current == "about", "so does the game's Options page")

---------------------------------------------------------------- Escape, minimap, tour
eq(E.key("ESCAPE"), "window", "Escape is used") ok(not ui.big:IsShown() and ui.frame:IsShown(), "first the big window")
E.key("ESCAPE") ok(not ui.frame:IsShown() and not S().shown, "then the small one") eq(E.key("ESCAPE"), "game", "then the game menu")
ui.minimapButton:Click("LeftButton") ok(ui.frame:IsShown(), "minimap opens the small window")
ui.minimapButton:Click("RightButton") eq(UI.activeTab, "settings", "right-click opens the settings") UI.showBig(false)
S().miniHidden = { hint = true }
slash("tour") ok(D.Tour.active and D.Demo.on, "tour runs with sample data")
local n = 0 while D.Tour.active and n < 40 do n = n + 1 ui.bubble.next:Click() end
eq(n, #D.Tour.STEPS, "every step once") ok(not D.Demo.on and S().miniHidden.hint, "everything is back") S().miniHidden = {}
slash("tour") E.fire("PLAYER_LOGOUT") ok(not D.Tour.active, "a logout ends the tour")

---------------------------------------------------------------- commands
for _, c in ipairs({ "help", "status", "check", "start", "stop", "save", "discard", "expand", "collapse", "mini", "home", "history", "compare",
  "settings", "about", "demo", "demo", "lang de", "lang en", "lang auto", "skin blizzard", "skin modern", "opacity 50", "opacity 100", "strict off",
  "strict on", "debug on", "debug off", "hide", "show", "toggle", "toggle", "reset-window", "nonsense" }) do slash(c) end
ok(said("Unknown command"), "unknown command")
slash("lock") ok(S().locked and ui.mini.el.lock.locked, "lock") slash("unlock") ok(not S().locked, "unlock")

---------------------------------------------------------------- level up, logout
slash("discard") UI.showBig(false)
button():Click() kill("Kobold", 30, 5)
E.fire("CHAT_MSG_COMBAT_XP_GAIN", "Kobold dies, you gain 999 experience.")
E.xp, E.xpMax = 20, 6000 E.units.player.level = 21 E.fire("PLAYER_XP_UPDATE", "player") E.fire("PLAYER_LEVEL_UP", 21) M.advance(2)
eq(Core.S.state, "levelup", "level up stops the session") ok(ui.popup:IsShown(), "and asks for a name") ok(not ui.popup.edit.focus, "without taking the keyboard")
E.fire("PLAYER_LOGOUT")
local db = E.DWDDB
login({ db = db }) ok(ui.popup:IsShown() and Core.S.kills >= 1, "the unsaved session comes back") ui.popup.save:Click() eq(#E.DWDDB.history, 1, "and can be saved")
E.xpOff = true M.advance(1) UI.refreshAll() eq(ui.mini.el.status:GetText(), "XP is off", "XP off") ok(button().disabled, "Start is greyed out")

---------------------------------------------------------------- saved data of 3.0.0
login({ db = { dbVersion = 3, nextId = 8, position = { left = 300, top = 500 },
  settings = { language = "deDE", skin = "classic", scale = 110, numberSize = 17, miniWidth = 360, miniHidden = { start = true, stop = true, hint = true },
    miniOrder = { "controls", "readout", "detail", "hint" }, advancedCompare = true, expWidth = 900, expExtraH = 200, tourSeen = true, xpBar = true, strictKills = false, locked = true },
  history = { { id = 7, name = "Alt", date = 1765500000, char = "Aric", level = 12, zone = "Westfall", duration = 600, kills = 10, xp = 900, log = {} },
    { id = 3, duration = 60, kills = 1, xp = 20 } } } })
eq(D.LOCALE, "deDE", "3.0.0: language") eq(D.Theme.look, "blizzard", "3.0.0: look") eq(ui.frame:GetScale(), 1.1, "3.0.0: size")
eq(E.DWDDB.position.left, 300, "3.0.0: place") eq(#DB.history(), 2, "3.0.0: history") eq(Core.strict, false, "3.0.0: counting")
eq(S().miniOrder[1], "controls", "3.0.0: row order") ok(not ui.mini.rows.controls:IsShown() or not ui.mini.el.button:IsShown(), "3.0.0: hidden buttons stay hidden")
eq(S().numberSize, 26, "3.0.0: untouched number size follows the new look") eq(S().miniWidth, 360, "3.0.0: width") ok(S().locked, "3.0.0: lock")
for _, t in ipairs({ "home", "history", "compare" }) do UI.showBig(true, t) end
H = UI.pages.history UI.selectTab("history") H.list.rows[2]:Click() ok(H.detail:IsShown(), "3.0.0: a record with little in it opens")
UI.sel.a, UI.sel.b = 7, 3 UI.selectTab("compare") for v = 1, 3 do UI.pages.compare.view = v UI.refresh() end
login({ db = { position = { point = "CENTER", relPoint = "CENTER", x = 5, y = 6 }, history = "broken", settings = 5 } }) ok(ui.frame:IsShown(), "broken data does not stop DWD")

---------------------------------------------------------------- suite rules, translations
local function read(p) local f = assert(io.open(p)) local t = f:read("*a") f:close() return t end
local toc = read("DWD/DWD.toc") eq(toc:match("## Version: (%S+)"), UI.VERSION, "same version in toc and Lua")
local L, de, missing = D.L, D.Locales.deDE, {}
for line in toc:gmatch("[^\r\n]+") do
  if line:match("%.lua$") then
    local text = read("DWD/" .. line:gsub("\\", "/")):gsub("%-%-[^\n]*", "")
    for _, w in ipairs({ "ko%-?fi", "coffee", "kaffee", "donat", "spende" }) do ok(not text:lower():find(w), "no donation in " .. line) end
    if not line:find("Locales") then for k in text:gmatch('L%["(.-[^\\])"%]') do k = k:gsub('\\"', '"') if not de[k] then missing[#missing + 1] = k end end end
  end
end
eq(table.concat(missing, " | "), "", "every text has a German version")
local unknown = {} for k in pairs(M.unknown) do unknown[#unknown + 1] = k end
table.sort(unknown) if arg[1] == "-v" then print(table.concat(unknown, " ")) end
print(string.format("%d passed, %d failed", passed, failed))
os.exit(failed == 0 and 0 or 1)
