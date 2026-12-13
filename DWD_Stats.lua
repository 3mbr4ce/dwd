-- DWD: Ding When Done - session math (pure functions, no UI, testable headless)
--
-- A "record" is a finished (or live) session: { duration = seconds, kills, xp, startNeeded, log = {...} }.
-- Everything here only reads records and returns plain tables / numbers.
local _, DWD = ...

local Stats = {}
DWD.Stats = Stats

local TIE_PERCENT = 0.5   -- XP/min closer than this (in percent) counts as a draw

function Stats.rates(r)
  local dur = math.max(r.duration or 0, 1)
  local mins = dur / 60
  local xp, kills = r.xp or 0, r.kills or 0
  local o = { duration = dur, xp = xp, kills = kills }
  o.xpPerMin = xp / mins
  o.xpPerHour = o.xpPerMin * 60
  o.killsPerMin = kills / mins
  if kills > 0 then
    o.xpPerKill = xp / kills
    o.secPerKill = dur / kills
  end
  if r.startNeeded and r.startNeeded > 0 and o.xpPerMin > 0 then
    o.levelTime = r.startNeeded / o.xpPerMin * 60    -- seconds a full "XP needed at START" takes
  end
  o.ignored = (r.excludedQuest or 0) + (r.excludedOther or 0)
  return o
end

-- XP a session makes in `seconds` at its own pace.
function Stats.xpAt(r, seconds)
  return Stats.rates(r).xpPerMin * (seconds / 60)
end

-- Compare two records. winner = "a" | "b" | "tie" (by XP per minute, the only fair measure for
-- sessions of different length). Projections scale each session to the other one's duration.
function Stats.compare(a, b)
  local ra, rb = Stats.rates(a), Stats.rates(b)
  local c = { a = ra, b = rb }
  local best = math.max(ra.xpPerMin, rb.xpPerMin)
  local worst = math.min(ra.xpPerMin, rb.xpPerMin)
  if best <= 0 then
    c.winner = "tie"
    c.percent = 0
  else
    c.percent = worst > 0 and (best - worst) / worst * 100 or 100
    if c.percent < TIE_PERCENT then
      c.winner = "tie"
    elseif ra.xpPerMin > rb.xpPerMin then
      c.winner = "a"
    else
      c.winner = "b"
    end
  end
  c.diffPerMin = rb.xpPerMin - ra.xpPerMin           -- B minus A
  c.diffPerHour = c.diffPerMin * 60
  c.aAtB = ra.xpPerMin * (rb.duration / 60)           -- A played as long as B
  c.bAtA = rb.xpPerMin * (ra.duration / 60)           -- B played as long as A
  if ra.xpPerMin > 0 then c.aTimeForB = rb.xp / ra.xpPerMin * 60 end  -- seconds A needs for B's XP
  if rb.xpPerMin > 0 then c.bTimeForA = ra.xp / rb.xpPerMin * 60 end
  return c
end

-- Kill log details: spread of XP per kill, gaps between kills, pace in the first vs second half.
function Stats.deep(r)
  local log = r.log or {}
  local d = { n = #log }
  if #log == 0 then return d end
  local xs = {}
  local minX, maxX, sum = math.huge, 0, 0
  for i, e in ipairs(log) do
    xs[i] = e.xp
    sum = sum + e.xp
    if e.xp < minX then minX = e.xp end
    if e.xp > maxX then maxX = e.xp end
  end
  table.sort(xs)
  local m = #xs
  d.minXP, d.maxXP, d.avgXP = minX, maxX, sum / m
  d.medianXP = (m % 2 == 1) and xs[(m + 1) / 2] or (xs[m / 2] + xs[m / 2 + 1]) / 2
  -- gaps (time without a kill), including START -> first kill and last kill -> STOP
  local dur = math.max(r.duration or 0, log[#log].t or 0)
  local prev, longest, gapSum = 0, 0, 0
  for _, e in ipairs(log) do
    local g = (e.t or 0) - prev
    if g > longest then longest = g end
    gapSum = gapSum + g
    prev = e.t or prev
  end
  local tail = dur - prev
  if tail > longest then longest = tail end
  d.firstKill = log[1].t or 0
  d.longestGap = longest
  d.avgGap = gapSum / m
  -- pace: first half of the session time vs. second half
  local half = dur / 2
  local x1, x2 = 0, 0
  for _, e in ipairs(log) do
    if (e.t or 0) <= half then x1 = x1 + e.xp else x2 = x2 + e.xp end
  end
  if half > 0 then
    d.firstHalfPerMin = x1 / (half / 60)
    d.secondHalfPerMin = x2 / (half / 60)
  end
  return d
end

-- Kills grouped by mob: sorted by total XP. Unknown names are grouped under unknownLabel.
function Stats.mobs(r, unknownLabel)
  local by, order = {}, {}
  local total = 0
  for _, e in ipairs(r.log or {}) do
    local name = e.n or unknownLabel or "?"
    local m = by[name]
    if not m then
      m = { name = name, kills = 0, xp = 0, lvl = e.l }
      by[name] = m
      order[#order + 1] = m
    end
    m.kills = m.kills + 1
    m.xp = m.xp + e.xp
    if e.l then m.lvl = e.l end
    total = total + e.xp
  end
  for _, m in ipairs(order) do
    m.avg = m.xp / m.kills
    m.share = total > 0 and m.xp / total * 100 or 0
  end
  table.sort(order, function(x, y)
    if x.xp ~= y.xp then return x.xp > y.xp end
    return x.name < y.name
  end)
  return order
end

-- Active play time inside `total` seconds when you play `every` seconds, then rest `pause` seconds.
local function activeWithin(total, every, pause)
  if every <= 0 or pause <= 0 then return total end
  local cycle = every + pause
  local full = math.floor(total / cycle)
  local rest = total - full * cycle
  return full * every + math.min(rest, every)
end
Stats.activeWithin = activeWithin

-- Wall-clock seconds to collect `active` seconds of play with that break rhythm.
local function wallFor(active, every, pause)
  if every <= 0 or pause <= 0 then return active end
  local breaks = math.max(0, math.ceil(active / every) - 1)
  return active + breaks * pause
end
Stats.wallFor = wallFor

-- Simulate a session of `total` seconds at the pace of record r, with a break of `pause` seconds
-- after every `every` seconds of play (every = 0 or pause = 0: no breaks).
function Stats.simulate(r, total, every, pause)
  local rt = Stats.rates(r)
  local s = { total = total, every = every or 0, pause = pause or 0 }
  s.active = activeWithin(total, s.every, s.pause)
  s.breakTime = total - s.active
  s.xp = rt.xpPerMin * s.active / 60
  s.kills = rt.killsPerMin * s.active / 60
  s.noBreakXP = rt.xpPerMin * total / 60
  s.lostXP = s.noBreakXP - s.xp
  s.xpPerHour = total > 0 and s.xp / total * 3600 or 0
  if r.startNeeded and r.startNeeded > 0 and rt.xpPerMin > 0 then
    local activeNeeded = r.startNeeded / rt.xpPerMin * 60
    s.dingAt = wallFor(activeNeeded, s.every, s.pause)
    s.dingKills = rt.xpPerKill and math.ceil(r.startNeeded / rt.xpPerKill) or nil
  end
  return s
end
