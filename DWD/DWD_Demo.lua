-- DWD: Ding When Done - demo mode: made-up sessions and a made-up running session, for screenshots
-- and for trying DWD out. Nothing here is ever saved to DWDDB; turning demo mode off brings your
-- real data back unchanged.
local _, DWD = ...

local Demo = { on = false }
DWD.Demo = Demo

-- small deterministic random generator, so the demo looks the same every time
local seed = 7
local function rnd()
  seed = (seed * 1103515245 + 12345) % 2147483648
  return seed / 2147483648
end
local function rint(a, b) return a + math.floor(rnd() * (b - a + 1)) end

local SPOTS = {
  { zone = "Westfall", name = "Westfall Harvest Golems", lvl = 15, mobs = { "Harvest Golem", "Harvest Watcher" } },
  { zone = "Westfall", name = "Defias camp", lvl = 17, mobs = { "Defias Highwayman", "Defias Pathstalker", "Defias Knuckleduster" } },
  { zone = "Redridge Mountains", name = "Redridge gnolls", lvl = 19, mobs = { "Redridge Mystic", "Redridge Brute" } },
  { zone = "Duskwood", name = "Duskwood spiders", lvl = 22, mobs = { "Pygmy Venom Web Spider", "Green Recluse" } },
  { zone = "Duskwood", name = "Raven Hill ghouls", lvl = 25, mobs = { "Rotted One", "Skeletal Warrior" } },
  { zone = "Stranglethorn Vale", name = "STV raptors", lvl = 32, mobs = { "Lashtail Raptor", "Jungle Stalker" } },
  { zone = "Arathi Highlands", name = "Arathi ogres", lvl = 35, mobs = { "Boulderfist Ogre", "Boulderfist Enforcer" } },
  { zone = "Desolace", name = "Desolace centaurs", lvl = 37, mobs = { "Gelkis Outrunner", "Magram Wrangler", "Gelkis Earthcaller" } },
}

local function makeRecord(id, spot, daysAgo, minutes, pace)
  local duration = minutes * 60
  local log, sum, t = {}, 0, rint(10, 40)
  local base = spot.lvl * 5 + 45
  while t < duration - 20 do
    local mob = spot.mobs[rint(1, #spot.mobs)]
    local xp = math.floor(base * (0.85 + rnd() * 0.3) * pace + 0.5)
    log[#log + 1] = { t = t, xp = xp, n = mob, l = spot.lvl + rint(-1, 1) }
    sum = sum + xp
    t = t + math.floor((35 + rnd() * 30) / pace)
  end
  local now = (time and time()) or 0
  return {
    id = id, name = spot.name, date = now - math.floor(daysAgo * 86400), char = "Grindwell",
    level = spot.lvl, zone = spot.zone, duration = duration, kills = #log, xp = sum,
    startNeeded = math.floor(spot.lvl ^ 2 * 9 + 400), excludedQuest = rint(0, 1) * rint(200, 900),
    excludedOther = rint(0, 1) * rint(40, 120), endState = "stopped", log = log,
  }
end

function Demo.build()
  seed = 7
  local list = {}
  local plan = {
    { 8, 4.0, 62, 1.05 }, { 7, 3.6, 38, 0.92 }, { 6, 3.0, 55, 1.10 }, { 5, 2.4, 25, 0.88 },
    { 4, 1.9, 70, 1.15 }, { 4, 1.5, 44, 1.00 }, { 3, 1.1, 30, 0.95 }, { 2, 0.8, 48, 1.12 },
    { 6, 0.5, 20, 1.02 }, { 1, 0.2, 52, 0.97 },
  }
  for i, p in ipairs(plan) do
    list[#list + 1] = makeRecord(i, SPOTS[p[1]], p[2], p[3], p[4])
  end
  -- newest first, like the real history
  local out = {}
  for i = #list, 1, -1 do out[#out + 1] = list[i] end
  Demo.history = out
  -- the "running" demo session
  local live = makeRecord(0, SPOTS[8], 0, 22, 1.08)
  live.id, live.live, live.name, live.endState = "live", true, nil, "running"
  live.excludedQuest, live.excludedOther = 420, 0
  Demo.live = live
end

-- what the timer shows in demo mode (same fields as Core.compute)
function Demo.compute()
  local r = Demo.live
  local xpLeft = 4210
  local perMin = r.xp / (r.duration / 60)
  return {
    state = "running", kills = r.kills, xpGained = r.xp, elapsed = r.duration,
    excludedQuest = r.excludedQuest, excludedOther = r.excludedOther, startNeeded = r.xp + xpLeft, pending = 0, archived = false,
    xpLeft = xpLeft, xpPerMin = perMin, xpPerKill = r.xp / r.kills,
    timeLeft = xpLeft / perMin * 60, killsLeft = math.ceil(xpLeft / (r.xp / r.kills)),
  }
end

-- XP bar in demo mode: fraction of the level, rested end, session start
function Demo.xpBar()
  return 0.62, 0.78, 0.31
end

function Demo.set(on)
  local UI = DWD.UI
  on = on and true or false
  if on == Demo.on then return end
  Demo.on = on
  if Demo.on then
    Demo.build()
    UI.sel.a, UI.sel.b = Demo.history[3].id, Demo.history[1].id
    UI.say(DWD.L["Sample data is on. Nothing is saved."])
  else
    UI.sel.a, UI.sel.b = nil, nil
    UI.say(DWD.L["Sample data is off. Your own data is back."])
  end
  UI.ui.picked = nil
  DWD.Mini.applyAll()
  UI.refreshAll()
end
