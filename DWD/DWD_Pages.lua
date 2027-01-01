-- DWD: Ding When Done - the pages Home (with the session column), History and Compare
local _, DWD = ...

local L = DWD.L
local T, Core, Stats, DB, UI = DWD.Theme, DWD.Core, DWD.Stats, DWD.DB, DWD.UI
local ui = UI.ui

local Pages = {}
DWD.Pages = Pages

-- rows of "name ... value" under each other
local function pairsList(parent, w, n, step)
  local list = { rows = {} }
  for i = 1, n do
    local a, b = T.text(parent, 12.5, "dim"), T.text(parent, 12.5, "ink", "RIGHT")
    a.y = (i - 1) * step
    list.rows[i] = { a = a, b = b }
  end
  function list:Place(x, y)
    for i, r in ipairs(self.rows) do
      r.a:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y - (i - 1) * step)
      r.b:SetPoint("TOPRIGHT", parent, "TOPLEFT", x + w, y - (i - 1) * step)
    end
  end
  -- data = { { name, value, colour } }
  function list:Set(data)
    for i, r in ipairs(self.rows) do
      local d = data[i]
      r.a:SetText(d and d[1] or "")
      r.b:SetText(d and d[2] or "")
      if d then T.setColor(r.b, d[3] or "ink") end
    end
  end
  return list
end

local function rateText(r) return UI.int(Stats.rates(r).xpPerMin) end

----------------------------------------------------------------------------------------------------
-- Home: the column of this session
----------------------------------------------------------------------------------------------------

local SEGS = 10

local function buildSide(page)
  local s = UI.column(page, UI.SIDE_W)
  page.side = s
  local X, W = 12, UI.SIDE_W - 25
  s.ring = s:CreateTexture(nil, "ARTWORK")
  s.ring:SetTexture(T.MEDIA .. "circle")
  s.ring:SetVertexColor(0.65, 0.54, 0.29, 1)
  s.ring:SetSize(46, 46)
  s.ring:SetPoint("TOPLEFT", X, -12)
  s.hole = s:CreateTexture(nil, "ARTWORK", nil, 1)
  s.hole:SetTexture(T.MEDIA .. "circle")
  s.hole:SetVertexColor(0.16, 0.14, 0.12, 1)
  s.hole:SetSize(40, 40)
  s.hole:SetPoint("CENTER", s.ring, "CENTER", 0, 0)
  s.level = T.text(s, 19, "gold", "CENTER")
  s.level:SetPoint("CENTER", s.ring, "CENTER", 0, 0)
  s.name = T.text(s, 13.5, "ink")
  s.name:SetPoint("TOPLEFT", X + 55, -19)
  s.name:SetWidth(W - 55)
  s.class = T.text(s, 12, "dim")
  s.class:SetPoint("TOPLEFT", X + 55, -37)
  s.class:SetWidth(W - 55)
  s.segs = {}
  for i = 1, SEGS do
    local sw = (W - (SEGS - 1) * 2) / SEGS
    local sg = CreateFrame("Frame", nil, s)
    sg:SetSize(sw, 8)
    sg:SetPoint("TOPLEFT", X + (i - 1) * (sw + 2), -64)
    sg.w = sw
    DWD.Extras.segment(sg)
    s.segs[i] = sg
  end
  s.percent = T.text(s, 11.5, "dim")
  s.percent:SetPoint("TOPLEFT", X, -78)
  local function head(y)
    local h = T.text(s, 13.5, "gold")
    h:SetPoint("TOPLEFT", X, y)
    return h
  end
  s.h1 = head(-104)
  s.now = pairsList(s, W, 5, 21)
  s.now:Place(X, -126)
  s.button = T.button(s, "", nil, 28, "go")
  s.button:SetPoint("TOPLEFT", X, -238)
  s.button.onClick = UI.mainAction
  s.h2 = head(-288)
  s.best = T.text(s, 12.5, "ink")
  s.best:SetPoint("TOPLEFT", X, -308)
  s.best:SetWidth(W)
  s.bestRate = T.text(s, 12, "dim")
  s.bestRate:SetPoint("TOPLEFT", X, -325)
  s.h3 = head(-356)
  s.all = pairsList(s, W, 3, 21)
  s.all:Place(X, -378)

  function s:Refresh(c)
    local demo = DWD.Demo.on
    local lvl = demo and DWD.Demo.live.level or Core.readLevel()
    local name, class = demo and "Grindwell" or nil, demo and "WARRIOR" or nil
    if not demo and UnitClass then
      local ok, _, token = pcall(UnitClass, "player")
      if ok and not Core.isSecret(token) then class = token end
      ok, name = pcall(UnitName, "player")
      if not ok or Core.isSecret(name) then name = nil end
    end
    self.level:SetText(lvl and tostring(lvl) or "?")
    self.name:SetText(name or "")
    self.class:SetText(string.format(L["Level %s %s"], lvl and tostring(lvl) or "?", T.className(class)))
    local frac = DWD.Extras.paintSegments(self.segs, SEGS, true)
    self.percent:SetText(frac and string.format(L["%d%% of this level"], math.floor(frac * 100)) or L["XP not readable right now"])
    self.h1:SetText(L["This session"])
    local status, color = UI.status(c)
    self.now:Set({
      { L["Status"], status, color },
      { L["Time"], UI.duration(c.elapsed) },
      { L["Kills"], UI.int(c.kills) },
      { L["XP from kills"], UI.int(c.xpGained) },
      { L["XP left"], UI.int(c.xpLeft) },
    })
    self.button:SetLabel(UI.mainLabel(c), true)
    self.button:SetEnabledLook(UI.mainEnabled(c))
    self.h2:SetText(L["Your best spot"])
    local best, rate = UI.bestRecord()
    self.best:SetText(best and UI.recordName(best) or L["No sessions yet"])
    self.bestRate:SetText(best and string.format(L["%s XP per minute"], UI.int(rate)) or "")
    self.h3:SetText(L["All sessions"])
    local hist, secs, kills = DB.history(), 0, 0
    for _, r in ipairs(hist) do secs, kills = secs + r.duration, kills + r.kills end
    self.all:Set({
      { L["Saved"], string.format(L["%d of %d"], #hist, DB.MAX_HISTORY) },
      { L["Time"], UI.duration(secs) },
      { L["Kills"], UI.int(kills) },
    })
  end
end

----------------------------------------------------------------------------------------------------
-- Home
----------------------------------------------------------------------------------------------------

local function buildHome(page)
  buildSide(page)
  local m = CreateFrame("Frame", nil, page)
  page.main = m
  m:SetPoint("BOTTOMRIGHT")
  m.title, m.desc = T.heading(m)
  m.title:SetPoint("TOPLEFT", 14, -14)
  m.status = T.text(m, 13, "up", "RIGHT")
  m.status:SetPoint("TOPRIGHT", -14, -22)

  -- with numbers
  local n = CreateFrame("Frame", nil, m)
  m.numbers = n
  n:SetAllPoints()
  m.tiles = {}
  for i = 1, 4 do
    local c = T.card(n)
    c:SetHeight(68)
    c.a = T.text(c, 12.5, "dim") c.a:SetPoint("TOPLEFT", 12, -11)
    c.b = T.text(c, 24, i == 1 and "gold" or "ink") c.b:SetPoint("TOPLEFT", 12, -31)
    m.tiles[i] = c
  end
  m.h1 = T.text(n, 13.5, "gold") m.h1:SetPoint("TOPLEFT", 14, -154)
  m.h1d = T.text(n, 12, "dim") m.h1d:SetPoint("LEFT", m.h1, "RIGHT", 7, 0)
  m.open = T.button(n, "", nil, 26, "btn")
  m.open:SetPoint("TOPRIGHT", -14, -147)
  m.open.onClick = function() UI.selectTab("history") end
  local function t(key) return function() return L[key] end end
  m.table = T.table(n, {
    { key = "name", title = t("Name"), flex = true, width = 180 },
    { key = "lvl", title = t("Level"), width = 74, justify = "CENTER" },
    { key = "time", title = t("Time"), width = 82, justify = "CENTER" },
    { key = "kills", title = t("Kills"), width = 66, justify = "CENTER" },
    { key = "xp", title = "XP", width = 78, justify = "CENTER" },
    { key = "rate", title = t("XP per min"), width = 126, justify = "CENTER" },
  }, 30)
  m.table:SetPoint("TOPLEFT", 14, -182)
  m.table:SetPoint("TOPRIGHT", -14, -182)
  m.h2 = T.text(n, 13.5, "gold")
  m.h3 = T.text(n, 13.5, "gold")
  m.kills, m.facts = {}, {}
  for i = 1, 3 do
    local function line()
      local r = CreateFrame("Frame", nil, n)
      r:SetHeight(27)
      r.line = r:CreateTexture(nil, "BORDER")
      r.line:SetHeight(1) r.line:SetPoint("BOTTOMLEFT") r.line:SetPoint("BOTTOMRIGHT")
      r.line:SetColorTexture(1, 1, 1, 0.05)
      r.a = T.text(r, 12.5, "ink") r.a:SetPoint("LEFT", 2, 0)
      r.c = T.text(r, 12.5, "dim", "RIGHT") r.c:SetPoint("RIGHT", -2, 0)
      return r
    end
    m.kills[i] = line()
    m.kills[i].b = T.text(m.kills[i], 12.5, "up")
    m.facts[i] = line()
    T.setColor(m.facts[i].a, "dim")
  end

  -- the first day, no numbers yet
  local f = T.card(m)
  m.first = f
  f:SetPoint("TOPLEFT", 14, -92) f:SetPoint("TOPRIGHT", -14, -92)
  f:SetHeight(3 * 62)
  m.suite = T.text(m, 12, "dim")
  m.suite:SetPoint("TOPLEFT", m.desc, "BOTTOMLEFT", 0, -5)
  local go = T.button(f, "", nil, 28, "go") go.onClick = UI.mainAction
  local set = T.button(f, "", nil, 26, "btn") set.onClick = function() DWD.Settings.open("small") end
  local try = T.button(f, "", nil, 26, "btn") try.onClick = function() DWD.Demo.set(true) end
  m.steps = {
    { go, "Start", "Start your first session", "DWD counts the XP of every mob you kill. Quest XP is left out." },
    { set, "Open settings", "Choose what the small window shows", "Hide the parts you do not need." },
    { try, "Try it", "See DWD with sample data", "Made-up sessions. Nothing is saved." },
  }
  for i, st in ipairs(m.steps) do
    st.row = T.settingRow(f, 600, "", "", st[1], 62)
    st.row.title:ClearAllPoints()
    st.row.title:SetPoint("TOPLEFT", 14, -14)
    st.row:SetPoint("TOPLEFT", f, "TOPLEFT", 1, -(i - 1) * 62)
    st.row:SetPoint("RIGHT", f, "RIGHT", -1, 0)
  end

  function page:Refresh()
    local c, side = UI.now(), DB.settings().sidebar
    self.side:SetShown(side)
    if side then self.side:Refresh(c) end
    m:SetPoint("TOPLEFT", self, "TOPLEFT", side and UI.SIDE_W or 0, 0)
    local first = #DB.history() == 0 and c.state == "ready"
    m.title:SetText(L["Your next level"])
    m.desc:SetText(first and L["Press Start, kill mobs, and the numbers show up here by themselves."]
      or DWD.Demo.on and L["Sample data. Settings > Data and help switches it off."] or L["How long you still need if you keep this pace."])
    n:SetShown(not first) f:SetShown(first) m.status:SetShown(not first) m.suite:SetShown(first)
    if first then
      m.suite:SetText(DWD.Suite.text("partOf", DWD.LOCALE))
      for _, st in ipairs(m.steps) do
        st[1]:SetLabel(L[st[2]], true)
        st.row.title:SetText(L[st[3]])
        st.row.desc:SetText(L[st[4]])
      end
      go:SetEnabledLook(UI.mainEnabled(c))
      return
    end
    local status, color = UI.status(c)
    m.status:SetText(c.state == "ready" and status or status .. " · " .. UI.duration(c.elapsed))
    T.setColor(m.status, color)
    local width = UI.W - 2 - (side and UI.SIDE_W or 0) - 28
    local tw = (width - 3 * 8) / 4
    local values = {
      { L["Time to next level"], c.state == "levelup" and L["Ding!"] or c.timeLeft and UI.duration(c.timeLeft) or "--:--" },
      { L["Kills left"], c.killsLeft and c.state ~= "levelup" and UI.int(c.killsLeft) or "--" },
      { L["XP per minute"], c.xpPerMin and UI.int(c.xpPerMin) or "--" },
      { L["XP per kill"], c.xpPerKill and UI.int(c.xpPerKill) or "--" },
    }
    for i, card in ipairs(m.tiles) do
      card:SetPoint("TOPLEFT", 14 + (i - 1) * (tw + 8), -62)
      card:SetWidth(tw)
      card.a:SetText(values[i][1]) card.b:SetText(values[i][2])
    end
    m.h1:SetText(L["Last sessions"])
    m.h1d:SetText(L["Click one to see everything about it"])
    m.open:SetLabel(L["Open history"], true)
    local data = {}
    for i, r in ipairs(UI.candidates()) do
      if i > 5 then break end
      data[i] = { selected = r.live, onClick = function() ui.picked = r.id UI.selectTab("history") end, cells = {
        name = { UI.recordName(r), r.live and "up" or "ink" }, lvl = r.level or "?", time = UI.duration(r.duration),
        kills = UI.int(r.kills), xp = UI.int(r.xp), rate = { rateText(r), r.live and "gold" or "ink" } } }
    end
    m.table:SetData(data)
    local y = -182 - m.table:GetHeight() - 14
    local half = (width - 18) / 2
    m.h2:SetPoint("TOPLEFT", 14, y)
    m.h3:SetPoint("TOPLEFT", 14 + half + 18, y)
    m.h2:SetText(L["Latest kills"])
    m.h3:SetText(L["Good to know"])
    for i = 1, 3 do
      local yy = y - 20 - (i - 1) * 27
      m.kills[i]:SetPoint("TOPLEFT", 14, yy) m.kills[i]:SetWidth(half)
      m.facts[i]:SetPoint("TOPLEFT", 14 + half + 18, yy) m.facts[i]:SetWidth(half)
    end
    -- the last three kills
    local live = UI.liveRecord()
    local log = live and live.log or {}
    for i, row in ipairs(m.kills) do
      local e = log[#log + 1 - i]
      row.a:SetText(e and (e.n or L["Unknown mob"]) or (i == 1 and L["No kills yet"] or ""))
      T.setColor(row.a, e and e.n and "ink" or "dim")
      row.a:SetWidth(half - 150)
      row.b:SetPoint("LEFT", half - 145, 0)
      row.b:SetText(e and "+" .. UI.int(e.xp) .. " XP" or "")
      row.c:SetText(e and c.state == "running" and string.format(L["%s ago"], UI.duration(c.elapsed - e.t)) or "")
      row.line:SetShown(e ~= nil or i == 1)
    end
    -- how this session does
    local facts, _, best = {}, UI.bestRecord()
    if c.xpPerMin and best and best > 0 then
      local p = (c.xpPerMin - best) / best * 100
      facts[1] = { p >= 0 and L["Faster than your best"] or L["Slower than your best"], UI.signed(p) .. "%", p >= 0 and "up" or "dn" }
    end
    if c.excludedQuest > 0 then facts[#facts + 1] = { L["Quest XP, not counted"], UI.int(c.excludedQuest) .. " XP" } end
    if c.excludedOther > 0 then facts[#facts + 1] = { L["Other XP, not counted"], UI.int(c.excludedOther) .. " XP" } end
    if #facts == 0 then facts[1] = { UI.hint(c) ~= "" and UI.hint(c) or L["Only mob kills count."], "" } end
    for i, row in ipairs(m.facts) do
      local d = facts[i]
      row.a:SetText(d and d[1] or "") row.c:SetText(d and d[2] or "")
      if d then T.setColor(row.c, d[3] or "ink") end
      row.line:SetShown(d ~= nil)
    end
  end
end

----------------------------------------------------------------------------------------------------
-- History
----------------------------------------------------------------------------------------------------

local DETAIL_W = 294

local function historyCols()
  local function t(key) return function() return L[key] end end
  return {
    { key = "name", title = t("Name"), flex = true, width = 200 },
    { key = "when", title = t("When"), width = 104, color = "dim" },
    { key = "lvl", title = t("Level"), width = 56, justify = "RIGHT" },
    { key = "time", title = t("Time"), width = 76, justify = "RIGHT" },
    { key = "rate", title = t("XP per min"), width = 104, justify = "RIGHT" },
  }
end

local function buildHistory(page)
  page.title, page.desc = T.heading(page)
  page.title:SetPoint("TOPLEFT", 14, -14)
  page.count = T.text(page, 12.5, "dim", "RIGHT")
  page.count:SetPoint("TOPRIGHT", -14, -22)
  local right = -14 - DETAIL_W - 8
  page.head = T.table(page, historyCols(), 30)         -- only the titles: they stay while the list scrolls
  page.head:SetPoint("TOPLEFT", 14, -62)
  page.head:SetPoint("TOPRIGHT", right - 8, -62)
  page.scroll = T.scroll(page)
  page.scroll:SetPoint("TOPLEFT", 14, -84)
  page.scroll:SetPoint("BOTTOMRIGHT", right, 12)
  page.list = T.table(page.scroll.child, historyCols(), 30, { noHead = true })
  page.list:SetPoint("TOPLEFT") page.list:SetPoint("RIGHT", -8, 0)
  page.empty = T.wrap(T.text(page, 12.5, "dim"), 480)
  page.empty:SetPoint("TOPLEFT", 20, -98)

  local d = T.card(page)
  page.detail = d
  d:SetPoint("TOPRIGHT", -14, -62)
  d:SetSize(DETAIL_W, 420)
  d.name = T.text(d, 16, "gold") d.name:SetPoint("TOPLEFT", 12, -12) d.name:SetWidth(DETAIL_W - 24)
  d.sub = T.text(d, 12, "dim") d.sub:SetPoint("TOPLEFT", 12, -33) d.sub:SetWidth(DETAIL_W - 24)
  d.list = pairsList(d, DETAIL_W - 24, 11, 21)
  d.list:Place(12, -58)
  d.h = T.text(d, 13.5, "gold")
  d.a = T.button(d, "", nil, 26, "btn")
  d.b = T.button(d, "", nil, 26, "btn")
  d.a.onClick = function() UI.setSlot("a", UI.sel.a ~= ui.picked and ui.picked or nil) end
  d.b.onClick = function() UI.setSlot("b", UI.sel.b ~= ui.picked and ui.picked or nil) end
  d.cmp = T.button(d, "", nil, 26, "go")
  d.cmp.onClick = function() UI.selectTab("compare") end
  d.line = T.tex(d, "line", "BORDER")
  d.line:SetHeight(1)
  d.rename = T.button(d, "", nil, 26, "btn")
  d.rename.onClick = function() UI.openRenamePopup(UI.getRecord(ui.picked)) end
  d.delete = T.button(d, "", nil, 26, "danger")
  UI.confirm(d.delete, "Delete", function()
    DB.deleteRecord(ui.picked)
    ui.picked = nil
    UI.validateSelection()
    UI.refresh()
  end)

  function page:Refresh()
    UI.validateSelection()
    local all = UI.candidates()
    local best = UI.bestRecord()
    local r = UI.getRecord(ui.picked) or all[1]
    ui.picked = r and r.id
    self.title:SetText(L["History"])
    self.desc:SetText(string.format(L["Your last %d sessions. Click one to see more."], DB.MAX_HISTORY))
    self.count:SetText(string.format(L["%d of %d"], #DB.history(), DB.MAX_HISTORY))
    self.head:SetData({})
    local data = {}
    for i, x in ipairs(all) do
      local rate = { rateText(x), x.live and "up" or "ink" }
      if best and best.id == x.id then rate[1] = T.color(L["best"], "gold") .. "  " .. rate[1] end
      data[i] = { selected = x.id == ui.picked, onClick = function() ui.picked = x.id UI.refresh() end, cells = {
        name = { UI.recordName(x), x.live and "up" or x.id == ui.picked and "gold" or "ink" },
        when = { x.live and L["now"] or UI.ago(x.date), x.live and "up" or "dim" },
        lvl = x.level or "?", time = UI.duration(x.duration), rate = rate } }
    end
    self.list:SetData(data)
    self.scroll.child:SetHeight(math.max(1, self.list:GetHeight()))
    self.scroll:Update()
    self.empty:SetShown(#all == 0)
    self.empty:SetText(L["No sessions yet. Press Start, kill mobs, then Stop and save: the session shows up here."])
    d:SetShown(r ~= nil)
    if not r then return end
    local rt = Stats.rates(r)
    d.name:SetText(UI.recordName(r))
    d.sub:SetText(string.format("%s · %s", r.zone or "?", r.live and L["now"] or UI.date(r.date)))
    local rows = {
      { L["Character"], string.format(L["%s, level %s"], r.char or "?", tostring(r.level or "?")) },
      { L["Time"], UI.duration(r.duration) },
      { L["Mob kills"], UI.int(r.kills) },
      { L["XP from kills"], UI.int(r.xp) },
      { L["XP per minute"], UI.num(rt.xpPerMin) },
      { L["XP per hour"], UI.int(rt.xpPerHour) },
      { L["XP per kill"], UI.num(rt.xpPerKill) },
      { L["Seconds per kill"], UI.num(rt.secPerKill) },
    }
    if rt.ignored > 0 then rows[#rows + 1] = { L["XP not counted"], UI.int(rt.ignored) } end
    if r.endState == "levelup" then rows[#rows + 1] = { L["Ended with"], L["Level up!"], "gold" } end
    d.list:Set(rows)
    local y = -58 - #rows * 21 - 10
    d.h:SetPoint("TOPLEFT", 12, y)
    d.h:SetText(L["Compare this session"])
    d.a:SetLabel(UI.sel.a == r.id and L["Is A"] or L["Use as A"], true)
    d.b:SetLabel(UI.sel.b == r.id and L["Is B"] or L["Use as B"], true)
    T.setColor(d.a.label, UI.sel.a == r.id and "gold" or "ink")
    T.setColor(d.b.label, UI.sel.b == r.id and "gold" or "ink")
    d.a:SetPoint("TOPLEFT", 12, y - 22)
    d.b:SetPoint("LEFT", d.a, "RIGHT", 8, 0)
    d.cmp:SetShown(UI.sel.a ~= nil and UI.sel.b ~= nil)
    d.cmp:SetLabel(L["Compare them"], true)
    d.cmp:SetPoint("LEFT", d.b, "RIGHT", 8, 0)
    y = y - 22 - 26 - 14
    local saved = not r.live
    d.line:SetShown(saved) d.rename:SetShown(saved) d.delete:SetShown(saved)
    if saved then
      d.line:SetPoint("TOPLEFT", 12, y) d.line:SetPoint("TOPRIGHT", -12, y)
      d.rename:SetPoint("TOPLEFT", 12, y - 13)
      d.delete:SetPoint("LEFT", d.rename, "RIGHT", 8, 0)
      d.rename:SetLabel(L["Rename"], true)
      d.delete:Relabel()
      y = y - 13 - 26 - 14
    end
    d:SetHeight(-y)
  end
end

----------------------------------------------------------------------------------------------------
-- Compare: the rows of "Side by side"
----------------------------------------------------------------------------------------------------

-- a difference in green when B is better, red when A is better, dim when there is no better
local function diff(d, text, moreIsBetter)
  if moreIsBetter == nil or math.abs(d) < 1e-9 then return { text, "dim" } end
  return { text, (d > 0) == moreIsBetter and "up" or "dn" }
end
local function signedDuration(d) return (d < 0 and "-" or "+") .. UI.duration(math.abs(d)) end
local function pct(a, b) return a and a > 0 and string.format(" (%s%%)", UI.signed((b - a) / a * 100)) or "" end

local function compareRows(A, B)
  local c = Stats.compare(A, B)
  local a, b = c.a, c.b
  local out = {}
  local function add(label, va, vb, d) out[#out + 1] = { label, va, vb, d } end
  local function who(r) return string.format(L["%s, level %s"], r.char or "?", tostring(r.level or "?")) end
  add(L["Character"], who(A), who(B))
  add(L["Zone"], A.zone or "?", B.zone or "?")
  add(L["Duration"], UI.duration(A.duration), UI.duration(B.duration), diff(0, signedDuration(B.duration - A.duration)))
  add(L["Mob kills"], UI.int(A.kills), UI.int(B.kills), diff(0, UI.signed(B.kills - A.kills, UI.int)))
  add(L["XP from kills"], UI.int(A.xp), UI.int(B.xp), diff(0, UI.signed(B.xp - A.xp, UI.int)))
  add(L["XP per minute"], UI.num(a.xpPerMin), UI.num(b.xpPerMin),
    diff(c.diffPerMin, UI.signed(c.diffPerMin) .. pct(a.xpPerMin, b.xpPerMin), true))
  out[#out].main = true
  add(L["XP per hour"], UI.int(a.xpPerHour), UI.int(b.xpPerHour), diff(c.diffPerHour, UI.signed(c.diffPerHour, UI.int), true))
  local both = a.xpPerKill and b.xpPerKill
  add(L["XP per kill"], UI.num(a.xpPerKill), UI.num(b.xpPerKill),
    both and diff(b.xpPerKill - a.xpPerKill, UI.signed(b.xpPerKill - a.xpPerKill) .. pct(a.xpPerKill, b.xpPerKill), true) or "--")
  add(L["Kills per minute"], UI.num(a.killsPerMin), UI.num(b.killsPerMin),
    diff(b.killsPerMin - a.killsPerMin, UI.signed(b.killsPerMin - a.killsPerMin), true))
  add(L["Seconds per kill"], UI.num(a.secPerKill), UI.num(b.secPerKill),
    both and diff(b.secPerKill - a.secPerKill, UI.signed(b.secPerKill - a.secPerKill), false) or "--")
  add(L["XP not counted (quests, other)"], UI.int(a.ignored), UI.int(b.ignored))
  add(string.format(L["XP in %s (A's time)"], UI.duration(A.duration)), UI.int(A.xp), UI.int(c.bAtA),
    diff(c.bAtA - A.xp, UI.signed(c.bAtA - A.xp, UI.int), true))
  add(string.format(L["XP in %s (B's time)"], UI.duration(B.duration)), UI.int(c.aAtB), UI.int(B.xp),
    diff(B.xp - c.aAtB, UI.signed(B.xp - c.aAtB, UI.int), true))
  local ta, tb = a.xpPerMin > 0 and 60000 / a.xpPerMin, b.xpPerMin > 0 and 60000 / b.xpPerMin
  add(L["Time for 1,000 XP"], ta and UI.duration(ta) or "--", tb and UI.duration(tb) or "--",
    ta and tb and diff(tb - ta, signedDuration(tb - ta), false) or "--")
  return out, c
end

----------------------------------------------------------------------------------------------------
-- Compare: the lists of "In depth"
----------------------------------------------------------------------------------------------------

local depth = {}

function depth.log(r)
  local out, sum = {}, 0
  for i, e in ipairs(r.log or {}) do
    sum = sum + e.xp
    local name = e.n or L["Unknown mob"]
    if e.l then name = string.format("%s (%d)", name, e.l) end
    out[i] = { a = tostring(i), b = UI.duration(e.t), c = { name, e.n and "ink" or "dim" }, d = { UI.int(e.xp), "up" }, e = UI.int(sum) }
  end
  return out
end

function depth.mobs(r)
  local out = {}
  for i, m in ipairs(Stats.mobs(r, L["Unknown mob"])) do
    out[i] = { a = UI.int(m.kills), b = { UI.int(m.xp), "up" }, c = m.lvl and string.format("%s (%d)", m.name, m.lvl) or m.name,
      d = UI.num(m.avg), e = { UI.num(m.share) .. "%", "gold" } }
  end
  return out
end

function depth.details(r)
  local d, rt, out = Stats.deep(r), Stats.rates(r), {}
  local function add(key, value, color) out[#out + 1] = { c = { L[key], "dim" }, e = { value, color or "ink" } } end
  local function dur(v) return v and UI.duration(v) or "--" end
  add("Kills in the list", UI.int(d.n))
  add("XP per kill: lowest", UI.num(d.minXP))
  add("XP per kill: average", UI.num(d.avgXP or rt.xpPerKill))
  add("XP per kill: middle value", UI.num(d.medianXP))
  add("XP per kill: highest", UI.num(d.maxXP))
  add("First kill after", dur(d.firstKill))
  add("Average time between kills", dur(d.avgGap))
  add("Longest time without a kill", dur(d.longestGap))
  add("XP per minute, first half", UI.num(d.firstHalfPerMin))
  add("XP per minute, second half", UI.num(d.secondHalfPerMin))
  if d.firstHalfPerMin and d.firstHalfPerMin > 0 and d.secondHalfPerMin then
    local t = (d.secondHalfPerMin - d.firstHalfPerMin) / d.firstHalfPerMin * 100
    add("Second half against first half", UI.signed(t) .. "%", t >= 0 and "up" or "dn")
  end
  if r.startNeeded then add("XP needed at Start", UI.int(r.startNeeded)) end
  if rt.levelTime then add("Time for that level at this pace", UI.duration(rt.levelTime)) end
  return out
end

local DEPTH = { "log", "mobs", "details" }
local DEPTH_TITLES = {
  log = { a = "#", b = "Time", c = "Mob", d = "XP", e = "Total" },
  mobs = { a = "Kills", b = "XP", c = "Mob", d = "Average", e = "Share" },
  details = { c = "What", e = "Value" },
}
local DEPTH_W = { log = { 34, 50, 190, 50, 62 }, mobs = { 44, 56, 190, 62, 56 }, details = { 0, 0, 260, 0, 100 } }

----------------------------------------------------------------------------------------------------
-- Compare
----------------------------------------------------------------------------------------------------

local VIEW_TEXT = { "Which spot gives you more XP per minute?", "Every kill, every mob and every number of both sessions.",
  "What both spots would give you in a session with breaks." }

-- one side of "In depth": a title, a fixed header and a list that scrolls
local function depthSide(parent, view)
  local s = CreateFrame("Frame", nil, parent)
  local function cols()
    local out = {}
    for i, k in ipairs({ "a", "b", "c", "d", "e" }) do
      if DEPTH_W[view][i] > 0 then
        out[#out + 1] = { key = k, width = DEPTH_W[view][i], flex = k == "c", justify = (k == "d" or k == "e") and "RIGHT" or "LEFT",
          color = (k == "a" or k == "b") and "dim" or "ink",
          title = function() return DEPTH_TITLES[view][k] == "#" and "#" or L[DEPTH_TITLES[view][k]] end }
      end
    end
    return out
  end
  s.title = T.text(s, 13.5, "gold")
  s.title:SetPoint("TOPLEFT") s.title:SetWidth(418)
  s.head = T.table(s, cols(), 24)
  s.head:SetPoint("TOPLEFT", 0, -22) s.head:SetPoint("RIGHT", -8, 0)      -- room for the scroll bar
  s.scroll = T.scroll(s)
  s.scroll:SetPoint("TOPLEFT", 0, -44) s.scroll:SetPoint("BOTTOMRIGHT")
  s.list = T.table(s.scroll.child, cols(), 24, { noHead = true })
  s.list:SetPoint("TOPLEFT") s.list:SetPoint("RIGHT", -8, 0)
  s.empty = T.wrap(T.text(s, 12.5, "dim"), 380)
  s.empty:SetPoint("TOPLEFT", 6, -56)
  function s:Set(letter, r)
    self.title:SetText(letter .. ": " .. (r and UI.recordName(r) or L["pick a session"]))
    self.head:SetData({})
    local data = {}
    for i, cells in ipairs(r and depth[view](r) or {}) do data[i] = { cells = cells } end
    self.list:SetData(data)
    self.scroll.child:SetHeight(math.max(1, self.list:GetHeight()))
    self.scroll:Update()
    self.empty:SetShown(#data == 0)
    self.empty:SetText(r and L["No list of kills for this session."] or L["Pick a session above."])
  end
  return s
end

local function buildCompare(page)
  page.view, page.depthView = 1, 1
  page.title, page.desc = T.heading(page)
  page.title:SetPoint("TOPLEFT", 14, -14)
  page.seg = T.seg(page, { "", "", "" }, function(i) page.view = i page:Refresh() end)
  page.seg:SetPoint("TOPRIGHT", -14, -16)

  -- A and B
  page.slots = {}
  for i, slot in ipairs({ "a", "b" }) do
    local letter = T.text(page, 13.5, "gold")
    letter:SetText(slot:upper())
    letter:SetPoint("TOPLEFT", 14 + (i - 1) * 394, -71)
    local dd = T.dropdown(page, 356, {}, function(_, key) UI.setSlot(slot, key ~= "none" and key or nil) end)
    dd:SetPoint("TOPLEFT", 32 + (i - 1) * 394, -66)
    page.slots[slot] = dd
  end
  page.clear = T.button(page, "", nil, 24, "quiet")
  page.clear:SetPoint("TOPRIGHT", -14, -66)
  page.clear.onClick = function() UI.sel.a, UI.sel.b = nil, nil UI.refresh() end

  -- nothing picked yet
  page.pick = T.wrap(T.text(page, 13, "dim"), 640)
  page.pick:SetPoint("TOPLEFT", 14, -112)

  -- 1: side by side
  local one = CreateFrame("Frame", nil, page)
  one:SetPoint("TOPLEFT", 14, -98) one:SetPoint("BOTTOMRIGHT", -14, 8)
  page.verdictCard = T.card(one)
  page.verdictCard:SetPoint("TOPLEFT") page.verdictCard:SetPoint("TOPRIGHT")
  page.verdictCard:SetHeight(38)
  page.verdict = T.text(page.verdictCard, 16, "up")
  page.verdict:SetPoint("LEFT", 12, 0)
  page.verdictText = T.text(page.verdictCard, 12.5, "dim")
  page.verdictText:SetPoint("LEFT", page.verdict, "RIGHT", 14, 0)
  page.table = T.table(one, {
    { key = "label", title = "", width = 250, color = "dim" },
    { key = "a", width = 200, justify = "RIGHT", title = function() return page.headA or "A" end },
    { key = "b", width = 200, justify = "RIGHT", title = function() return page.headB or "B" end },
    { key = "d", width = 218, justify = "RIGHT", flex = true, title = function() return L["Difference (B - A)"] end },
  }, 24)
  page.table:SetPoint("TOPLEFT", 0, -45) page.table:SetPoint("TOPRIGHT", 0, -45)

  -- 2: in depth
  local two = CreateFrame("Frame", nil, page)
  two:SetPoint("TOPLEFT", 14, -98) two:SetPoint("BOTTOMRIGHT", -14, 12)
  page.depthSeg = T.seg(two, { "", "", "" }, function(i) page.depthView = i page:Refresh() end)
  page.depthSeg:SetPoint("TOPLEFT", 0, -2)
  page.depth = {}
  for i, view in ipairs(DEPTH) do
    local pair = {}
    for k = 1, 2 do
      local s = depthSide(two, view)
      s:SetWidth(426)
      s:SetPoint("TOPLEFT", (k - 1) * 444, -38)
      s:SetPoint("BOTTOM", two, "BOTTOM", 0, 0)
      pair[k] = s
    end
    page.depth[i] = pair
  end

  -- 3: plan a session
  local three = CreateFrame("Frame", nil, page)
  three:SetPoint("TOPLEFT", 14, -98) three:SetPoint("BOTTOMRIGHT", -14, 12)
  local card = T.card(three)
  card:SetPoint("TOPLEFT") card:SetPoint("TOPRIGHT") card:SetHeight(3 * 46)
  local function minutes(v)
    if v >= 60 then return string.format("%d:%02d h", math.floor(v / 60), v % 60) end
    return string.format(L["%d min"], v)
  end
  local PLAN = {
    { "simDuration", 5, 480, 5, "Session length", "How long you want to play in total." },
    { "simEvery", 0, 120, 5, "Play time between breaks", "0 means no breaks." },
    { "simBreak", 0, 30, 1, "Break length", "How long each break lasts." },
  }
  page.plan = {}
  for i, p in ipairs(PLAN) do
    local sl = T.slider(card, 260, p[2], p[3], p[4], minutes, function(v) DB.settings()[p[1]] = v page:Refresh() end)
    sl:SetWidth(320) sl.val:SetWidth(54)
    local r = T.settingRow(card, 600, "", "", sl, 46)
    r:SetPoint("TOPLEFT", card, "TOPLEFT", 0, -(i - 1) * 46)
    r:SetPoint("RIGHT", card, "RIGHT", 0, 0)
    page.plan[i] = { row = r, slider = sl, key = p[1], title = p[5], desc = p[6] }
  end
  page.planTable = T.table(three, {
    { key = "label", title = "", width = 400, color = "dim", flex = true },
    { key = "a", title = "A", width = 226, justify = "RIGHT" },
    { key = "b", title = "B", width = 226, justify = "RIGHT" },
  }, 27)
  page.planTable:SetPoint("TOPLEFT", 0, -150) page.planTable:SetPoint("TOPRIGHT", 0, -150)
  page.planVerdict = T.text(three, 13.5, "up")

  local function planRefresh(A, B)
    local s = DB.settings()
    for _, p in ipairs(page.plan) do
      p.slider:Set(s[p.key])
      p.row.title:SetText(L[p.title]) p.row.desc:SetText(L[p.desc])
    end
    local sa = A and Stats.simulate(A, s.simDuration * 60, s.simEvery * 60, s.simBreak * 60)
    local sb = B and Stats.simulate(B, s.simDuration * 60, s.simEvery * 60, s.simBreak * 60)
    local lead = sa and sb and math.floor(sa.xp + 0.5) - math.floor(sb.xp + 0.5) or 0
    local data = {}
    local function add(key, fn, win)
      data[#data + 1] = { cells = { label = L[key],
        a = { sa and fn(sa) or "--", win and lead > 0 and "up" or "ink" }, b = { sb and fn(sb) or "--", win and lead < 0 and "up" or "ink" } } }
    end
    add("Time you play", function(x) return UI.duration(x.active) end)
    add("Breaks", function(x) return UI.duration(x.breakTime) end)
    add("XP you would make", function(x) return UI.int(x.xp) end, true)
    add("Kills", function(x) return UI.int(x.kills) end)
    add("XP per hour, with breaks", function(x) return UI.int(x.xpPerHour) end)
    add("XP lost to breaks", function(x) return UI.int(x.lostXP) end)
    add("Level up after, with breaks", function(x) return x.dingAt and UI.duration(x.dingAt) or "--" end)
    page.planTable:SetData(data)
    page.planVerdict:SetPoint("TOPLEFT", 0, -150 - page.planTable:GetHeight() - 12)
    local one = sa or sb
    if sa and sb then
      T.setColor(page.planVerdict, lead == 0 and "gold" or "up")
      page.planVerdict:SetText(lead == 0 and L["With this plan, both make the same XP."]
        or string.format(L["With this plan, %s makes %s XP more."], lead > 0 and "A" or "B", UI.int(math.abs(lead))))
    elseif one then
      T.setColor(page.planVerdict, "up")
      page.planVerdict:SetText(string.format(L["With this plan, you would make %s XP in %s."], UI.int(one.xp), UI.duration(one.total)))
    else
      T.setColor(page.planVerdict, "dim")
      page.planVerdict:SetText(L["Pick a session above."])
    end
  end

  function page:Refresh()
    UI.validateSelection()
    local A, B = UI.getRecord(UI.sel.a), UI.getRecord(UI.sel.b)
    self.title:SetText(L["Compare"])
    self.desc:SetText(L[VIEW_TEXT[self.view]])
    self.seg:SetLabels({ L["Side by side"], L["In depth"], L["Plan a session"] })
    self.seg:Set(self.view)
    self.clear:SetLabel(L["Clear both"], true)
    self.clear:SetShown(A ~= nil or B ~= nil)
    local opts = { { "none", L["pick a session"] } }
    for _, r in ipairs(UI.candidates()) do
      opts[#opts + 1] = { r.id, string.format("%s, %s", UI.recordName(r), r.live and L["now"] or UI.ago(r.date)) }
    end
    for slot, dd in pairs(self.slots) do dd:SetOptions(opts) dd:SetKey(UI.sel[slot] or "none") end

    local two_ = A ~= nil and B ~= nil
    one:SetShown(self.view == 1 and two_)
    two:SetShown(self.view == 2)
    three:SetShown(self.view == 3)
    self.pick:SetShown(self.view == 1 and not two_)
    self.pick:SetText(L["Pick two sessions above, or use \"Use as A\" and \"Use as B\" in the history. They are compared by XP per minute, so different lengths are fair."])

    if self.view == 1 and two_ then
      local rows, c = compareRows(A, B)
      if c.winner == "tie" then
        T.setColor(self.verdict, "gold")
        self.verdict:SetText(L["Both are equally good"])
        self.verdictText:SetText(L["The difference is smaller than half a percent."])
      else
        T.setColor(self.verdict, "up")
        self.verdict:SetText(string.format(L["%s is the better spot"], c.winner:upper()))
        self.verdictText:SetText(string.format(L["%s%% more XP per minute than %s."], UI.num(c.percent), c.winner == "a" and "B" or "A"))
      end
      self.headA = c.winner == "a" and T.color("A " .. L["(better)"], "up") or "A"
      self.headB = c.winner == "b" and T.color("B " .. L["(better)"], "up") or "B"
      local data = {}
      for i, r in ipairs(rows) do
        data[i] = { cells = { label = r[1], a = { r[2], r.main and c.winner == "a" and "up" or "ink" },
          b = { r[3], r.main and c.winner == "b" and "up" or "ink" }, d = r[4] or "" } }
      end
      self.table:SetData(data)
    elseif self.view == 2 then
      self.depthSeg:SetLabels({ L["Every kill"], L["Mobs"], L["Details"] })
      self.depthSeg:Set(self.depthView)
      for i, pair in ipairs(self.depth) do
        for k, s in ipairs(pair) do
          s:SetShown(i == self.depthView)
          if i == self.depthView then s:Set(k == 1 and "A" or "B", k == 1 and A or B) end
        end
      end
    elseif self.view == 3 then planRefresh(A, B) end
  end
end

function Pages.build()
  buildHome(UI.pages.home)
  buildHistory(UI.pages.history)
  buildCompare(UI.pages.compare)
end
