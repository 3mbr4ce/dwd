-- DWD: Ding When Done - the Settings page: a list of pages on the left with a search box, one page at a time on the
-- right. Every row has a title, one line that says what it does and the control. Changes are saved right away.
-- The last page is About: DWD, the WASD AddOn Suite and the links.
local _, DWD = ...

local L = DWD.L
local T, Core, DB, UI = DWD.Theme, DWD.Core, DWD.DB, DWD.UI
local ui = UI.ui

local Settings = {}
DWD.Settings = Settings
local TREE_W = 186

local PAGES = {
  { key = "general", name = "General", desc = "Language, look and size." },
  { key = "small", name = "Small window", desc = "This is your small window. Click a part to hide it, drag a row to move it." },
  { key = "when", name = "When to show", desc = "When you see the small window." },
  { key = "xpbar", name = "XP bar", desc = "An extra XP bar under the small window." },
  { key = "data", name = "Data and help", desc = "Try things out, get help, or start over." },
  { key = "fine", name = "Fine details", desc = "Small things most players never need.", fine = true },
  { key = "about", name = "About DWD", last = true },
}
local BY = {}
for _, p in ipairs(PAGES) do BY[p.key] = p end

-- which settings each page resets ("Reset this page")
local RESET = {
  general = { "skin", "scale", "bgOpacity", "minimap", "minimapAngle" },
  small = { "miniHidden", "miniOrder", "miniWidth", "miniCompact", "numberSize", "locked" },
  when = { "visibility", "hideResting", "fadeIdle", "idleAlpha" },
  xpbar = { "xpBar", "xpColor", "xpSegments", "xpHeight", "xpRested", "xpSession" },
  fine = { "strictKills", "fontScale", "strata", "clamp", "xpWidth", "xpGap", "debug" },
}

local function S() return DB.settings() end

-- everything that can depend on a setting, done again
function Settings.changed()
  local s = S()
  Core.strict = s.strictKills
  UI.applyAppearance()
  DWD.Mini.setLocked(s.locked)
  DWD.Mini.applyAll()
  DWD.Extras.applyAll()
  UI.refreshAll()
end
local changed = Settings.changed

----------------------------------------------------------------------------------------------------
-- Building blocks of a page
----------------------------------------------------------------------------------------------------

-- a page's content: rows stacked from the top, each as wide as the page
local function newContent(parent)
  local c = CreateFrame("Frame", nil, parent)
  c.rows, c.y, c.refresh = {}, 0, {}
  function c:Add(frame, h)
    frame:ClearAllPoints()
    frame:SetPoint("TOPLEFT", self, "TOPLEFT", 0, -self.y)
    frame:SetPoint("RIGHT", self, "RIGHT", 0, 0)
    frame:SetHeight(h)
    self.y = self.y + h
    self.rows[#self.rows + 1] = frame
    return frame
  end
  function c:OnRefresh(fn) self.refresh[#self.refresh + 1] = fn end
  function c:Refresh()
    for _, fn in ipairs(self.refresh) do fn() end
    self:SetHeight(math.max(1, self.y))
  end
  return c
end

local function row(c, title, desc, control)
  local r = T.settingRow(c, 600, "", "", control, 46)
  c:Add(r, 46)
  c:OnRefresh(function() r.title:SetText(L[title]) r.desc:SetText(L[desc]) end)
  return r
end

local function toggle(c, title, desc, key)
  local tg = T.toggle(c, function(on) S()[key] = on changed() end)
  row(c, title, desc, tg)
  c:OnRefresh(function() tg:Set(S()[key]) end)
  c[key] = tg
end

local function slider(c, title, desc, key, from, to, step, fmt)
  local sl = T.slider(c, 180, from, to, step, fmt, function(v) S()[key] = v changed() end)
  row(c, title, desc, sl)
  c:OnRefresh(function() sl:Set(S()[key]) end)
  c[key] = sl
end

-- choices = { { value, name } }
local function seg(c, title, desc, key, choices)
  local function names() local o = {} for i, ch in ipairs(choices) do o[i] = L[ch[2]] end return o end
  local sg = T.seg(c, names(), function(i) S()[key] = choices[i][1] changed() end)
  row(c, title, desc, sg)
  c:OnRefresh(function()
    sg:SetLabels(names())
    for i, ch in ipairs(choices) do if ch[1] == S()[key] then sg:Set(i) end end
  end)
  c[key] = sg
end

local function action(c, title, desc, label, kind, fn)
  local b = T.button(c, "", nil, 26, kind)
  b.onClick = fn
  row(c, title, desc, b)
  if label then c:OnRefresh(function() b:SetLabel(L[label], true) end) end
  return b
end

local function percent(v) return v .. "%" end
local function px(v) return v .. " px" end

----------------------------------------------------------------------------------------------------
-- The pages
----------------------------------------------------------------------------------------------------

local build = {}

function build.general(c)
  local lang = T.seg(c, { "English", "Deutsch" }, function(i) UI.setLanguage(i == 2 and "deDE" or "enUS") end)
  row(c, "Language", "All texts in DWD. Changes right away.", lang)
  c:OnRefresh(function() lang:Set(DWD.LOCALE == "deDE" and 2 or 1) end)
  c.language = lang
  seg(c, "Look", "Colours only. Everything stays in its place.", "skin", { { "modern", "Modern" }, { "classic", "Blizzard" } })
  slider(c, "Window size", "Makes text and buttons bigger or smaller.", "scale", 70, 150, 5, percent)
  slider(c, "Background", "Lower it to see more of the game behind DWD.", "bgOpacity", 30, 100, 5, percent)
  toggle(c, "Minimap button", "Left-click opens DWD, right-click opens the settings.", "minimap")
end

function build.small(c)
  local hold = CreateFrame("Frame", nil, c)
  local box = T.box(hold, "win", "edge")
  box:SetPoint("TOPLEFT", 26, -4)
  local root = CreateFrame("Frame", nil, box)
  root:SetPoint("TOPLEFT", 1, -1)
  c.preview = DWD.Mini.build(root, true)
  local all = T.button(hold, "", nil, 26, "btn")
  all.onClick = function() S().miniHidden = {} changed() end
  c.showAll = all
  c:Add(hold, 200)
  c:OnRefresh(function()
    DWD.Mini.refresh(c.preview, UI.now())
    local h = DWD.Mini.layout(c.preview)
    local w = math.max(S().miniWidth, c.preview.need)
    root:SetSize(w, h)
    box:SetSize(w + 2, h + 2)
    all:SetLabel(L["Show everything"], true)
    all:ClearAllPoints()
    all:SetPoint("LEFT", box, "RIGHT", 14, 0)
    -- the rows below follow the height of the preview
    local y = h + 14
    for i, r in ipairs(c.rows) do
      if i == 1 then r:SetHeight(y) else r:SetPoint("TOPLEFT", c, "TOPLEFT", 0, -y) y = y + 46 end
    end
    c.y = y
  end)
  slider(c, "Width", "How wide the small window is.", "miniWidth", 300, 520, 10, px)
  slider(c, "Number size", "Size of the time and the kills.", "numberSize", 12, 36, 1, function(v) return v .. " pt" end)
  toggle(c, "Less space", "Moves the rows closer together.", "miniCompact")
  toggle(c, "Lock", "You cannot move the window by accident.", "locked")
end

function build.when(c)
  seg(c, "Show DWD", "Combat hides it or brings it up.", "visibility",
    { { "always", "Always" }, { "hideCombat", "Not in combat" }, { "onlyCombat", "Only in combat" } })
  toggle(c, "Hide in inns and cities", "Comes back when you leave.", "hideResting")
  toggle(c, "Fade out", "DWD gets see-through while your mouse is somewhere else.", "fadeIdle")
  slider(c, "How much stays visible", "Used while DWD is faded out.", "idleAlpha", 0, 100, 5, percent)
end

local COLORS = { { "purple", "Purple" }, { "emerald", "Green" }, { "amber", "Gold" }, { "blue", "Blue" }, { "class", "Class colour" } }

function build.xpbar(c)
  local hold = CreateFrame("Frame", nil, c)
  local bar = CreateFrame("Frame", nil, hold)
  bar:SetPoint("TOPLEFT", 12, -4)
  bar.segs = {}
  for i = 1, 20 do bar.segs[i] = CreateFrame("Frame", nil, bar) DWD.Extras.segment(bar.segs[i]) end
  c:Add(hold, 38)
  c:OnRefresh(function()
    local s = S()
    bar:SetSize(402, s.xpHeight)
    DWD.Extras.placeSegments(bar, s.xpSegments, 402, s.xpHeight, s.xpGap)
    DWD.Extras.paintSegments(bar.segs, s.xpSegments)
  end)
  toggle(c, "Show the XP bar", "Hover it in the game to see all numbers.", "xpBar")
  local dd = T.dropdown(c, 150, {}, function(_, key) S().xpColor = key changed() end)
  row(c, "Colour", "Purple, green, gold, blue or your class colour.", dd)
  c:OnRefresh(function()
    local o = {}
    for i, k in ipairs(COLORS) do o[i] = { k[1], L[k[2]] } end
    dd:SetOptions(o) dd:SetKey(S().xpColor)
  end)
  slider(c, "Parts", "Into how many pieces the bar is cut.", "xpSegments", 1, 20, 1, "%d")
  slider(c, "Height", "How thick the bar is.", "xpHeight", 3, 24, 1, px)
  toggle(c, "Rested XP", "Shows your rested XP as a darker part.", "xpRested")
  toggle(c, "XP of this session", "Shows what you made since Start as a lighter part.", "xpSession")
end

function build.data(c)
  c.tour = action(c, "Take the tour", "A short walk through every page.", "Start tour", "btn", function() DWD.Tour.start() end)
  local tg = T.toggle(c, function(on) DWD.Demo.set(on) end)
  row(c, "Try with sample data", "Made-up sessions. Nothing is saved, your own data comes back.", tg)
  c:OnRefresh(function() tg:Set(DWD.Demo.on) end)
  c.demo = tg
  local del = action(c, "Delete all sessions", "Removes your whole history. Your settings stay.", nil, "danger")
  c.delete = del
  UI.confirm(del, "Delete all", function()
    if DWD.Demo.on then UI.say(L["Sample data: nothing is saved."]) return end
    DB.clearHistory()
    UI.validateSelection()
    UI.say(L["History deleted."])
    UI.refresh()
  end)
  c:OnRefresh(function() del:Relabel() end)
  local note = CreateFrame("Frame", nil, c)
  note.t = T.wrap(T.text(note, 12, "dim"), 660)
  note.t:SetPoint("TOPLEFT", 12, -12)
  c:Add(note, 60)
  c:OnRefresh(function()
    note.t:SetText(string.format(L["Want strict kill counting, a different text size or window layers? Turn on %s."],
      T.color(L["Show all settings"], "gold")))
  end)
end

function build.fine(c)
  toggle(c, "Strict kill counting", "On: XP counts only with the kill message. Off: everything except quests counts.", "strictKills")
  slider(c, "Text size", "Makes only the text in the small window bigger or smaller.", "fontScale", 80, 140, 5, percent)
  seg(c, "Window layer", "Higher: the small window lies on top of more windows.", "strata",
    { { "LOW", "Low" }, { "MEDIUM", "Medium" }, { "HIGH", "High" }, { "DIALOG", "Top" } })
  toggle(c, "Keep on the screen", "The small window cannot be dragged off the edge.", "clamp")
  slider(c, "XP bar, width", "Lowest value: as wide as the small window.", "xpWidth", 0, 800, 10,
    function(v) return v == 0 and "auto" or v .. " px" end)
  slider(c, "XP bar, gaps", "Space between the parts of the bar.", "xpGap", 0, 8, 1, px)
  toggle(c, "Show every XP gain in chat", "Helps to find out why something did not count.", "debug")
end

-- a link that can be selected and copied
local function linkField(parent, url)
  local e = T.input(parent, 380, "", 24, 200)
  e:SetText(url)
  e:SetCursorPosition(0)
  e.onChange = function(_, user) if user then e:SetText(url) e:HighlightText() end end
  e:HookScript("OnEditFocusGained", function(self) self:HighlightText() end)
  e:HookScript("OnEditFocusLost", function(self) self:HighlightText(0, 0) end)
  return e
end

-- the suite line in gold with the small WASD logo in front
function Settings.suiteLine(parent, size, key)
  local f = CreateFrame("Frame", nil, parent)
  f:SetSize(300, size + 8)
  f.icon = f:CreateTexture(nil, "ARTWORK")
  f.icon:SetTexture(T.MEDIA .. "Suite\\WASD")
  f.icon:SetSize(size + 7, size + 7)
  f.icon:SetPoint("LEFT", 0, 0)
  f.text = T.text(f, size, key)
  f.text:SetPoint("LEFT", f.icon, "RIGHT", 7, 0)
  function f:Refresh() self.text:SetText(DWD.Suite.text("partOf", DWD.LOCALE)) end
  return f
end

function build.about(c)
  local Suite, W = DWD.Suite, 672
  local logo = c:CreateTexture(nil, "ARTWORK")
  logo:SetTexture(T.MEDIA .. "Logo")
  logo:SetSize(56, 56)
  logo:SetPoint("TOPLEFT", 12, -4)
  local name = T.text(c, 18, "gold") name:SetPoint("TOPLEFT", 80, -2) name:SetText("DWD - " .. DWD.TAGLINE)
  local version = T.text(c, 12, "dim") version:SetPoint("TOPLEFT", 80, -24)
  local line = Settings.suiteLine(c, 13.5, "gold")
  line:SetPoint("TOPLEFT", 80, -41)
  c.suiteLine = line
  local texts = {}
  for i = 1, 3 do
    texts[i] = T.wrap(T.text(c, 12.5, "ink"), W)
    texts[i]:SetJustifyV("TOP")
  end
  local head = T.text(c, 15, "gold")
  local list = {}
  for i, a in ipairs(Suite.ADDONS) do
    local r = CreateFrame("Frame", nil, c)
    r:SetSize(W, 35)
    r.icon = r:CreateTexture(nil, "ARTWORK")
    r.icon:SetTexture(T.MEDIA .. "Suite\\" .. a.key)
    r.icon:SetSize(30, 30) r.icon:SetPoint("LEFT", 0, 0)
    r.name = T.text(r, 13, "ink") r.name:SetPoint("TOPLEFT", 40, -4) r.name:SetText(a.key .. " - " .. a.name)
    r.cmd = T.text(r, 13, "gold") r.cmd:SetPoint("LEFT", r.name, "RIGHT", 10, 0) r.cmd:SetText(a.cmd)
    r.desc = T.text(r, 11.5, "dim") r.desc:SetPoint("TOPLEFT", 40, -21)
    list[i] = r
  end
  c.list = list
  local links = {}
  for i, l in ipairs(Suite.LINKS) do
    local r = CreateFrame("Frame", nil, c)
    r:SetSize(W, 28)
    r.name = T.text(r, 12.5, "ink") r.name:SetPoint("LEFT", 0, 0)
    r.field = linkField(r, l.url) r.field:SetPoint("LEFT", 250, 0)
    links[i] = r
  end
  local copy = T.text(c, 11.5, "dim")
  local ai = T.wrap(T.text(c, 11.5, "dim"), W)
  c:OnRefresh(function()
    local lang = DWD.LOCALE
    version:SetText(string.format(L["Version %s"], DWD.VERSION) .. " · /dwd")
    line:Refresh()
    texts[1]:SetText(Suite.text("hello", lang))
    texts[2]:SetText(Suite.story("DWD", lang))
    texts[3]:SetText(Suite.text("why", lang))
    local y = 70
    for _, t in ipairs(texts) do
      t:SetPoint("TOPLEFT", 12, -y)
      y = y + math.ceil(t:GetStringHeight() or 30) + 8
    end
    y = y + 4
    head:SetPoint("TOPLEFT", 12, -y) head:SetText(Suite.text("listTitle", lang))
    y = y + 22
    for i, r in ipairs(list) do
      r:SetPoint("TOPLEFT", 12, -y)
      r.desc:SetText(Suite.label(Suite.ADDONS[i], lang))
      y = y + 35
    end
    y = y + 6
    for i, r in ipairs(links) do
      r:SetPoint("TOPLEFT", 12, -y)
      r.name:SetText(Suite.label(Suite.LINKS[i], lang))
      y = y + 26
    end
    copy:SetPoint("TOPLEFT", 12, -y - 4) copy:SetText(L["Click a link and press Ctrl+C to copy it."])
    y = y + 24
    ai:SetPoint("TOPLEFT", 12, -y) ai:SetText(Suite.text("ai", lang))
    c.y = y + 16
  end)
end

----------------------------------------------------------------------------------------------------
-- The page with its tree
----------------------------------------------------------------------------------------------------

local W = {}              -- the widgets of the page
Settings.w = W

function Settings.build(page)
  W.page, W.contents, W.items = page, {}, {}
  page.current = "general"
  local tree = UI.column(page, TREE_W)
  W.tree = tree
  W.search = T.input(tree, TREE_W - 21, "", 24)
  W.search:SetPoint("TOPLEFT", 10, -10)
  W.search.onChange = function(text) W.query = text ~= "" and text or nil Settings.refresh() end
  for _, p in ipairs(PAGES) do
    local b = CreateFrame("Button", nil, tree)
    b:SetHeight(30)
    b.bg = b:CreateTexture(nil, "BACKGROUND") b.bg:SetAllPoints()
    b.bar = b:CreateTexture(nil, "ARTWORK") b.bar:SetWidth(3) b.bar:SetPoint("TOPLEFT") b.bar:SetPoint("BOTTOMLEFT")
    T.hover(b)
    b.label = T.text(b, 13, "ink")
    b.label:SetPoint("LEFT", 14, 0)
    if p.last then
      b.line = T.tex(b, "line", "BORDER")
      b.line:SetHeight(1)
      b.line:SetPoint("BOTTOMLEFT", b, "TOPLEFT", 0, 4) b.line:SetPoint("BOTTOMRIGHT", b, "TOPRIGHT", 0, 4)
    end
    b.key = p.key
    b:SetScript("OnClick", function() Settings.open(p.key) end)
    W.items[#W.items + 1] = b
  end
  T.paint(function() Settings.refresh() end)
  -- the suite line: a click opens the About page
  local suite = CreateFrame("Button", nil, tree)
  W.suite = suite
  suite:SetPoint("BOTTOMLEFT") suite:SetPoint("BOTTOMRIGHT", -1, 0)
  suite:SetHeight(46)
  suite.line = T.tex(suite, "line", "BORDER")
  suite.line:SetHeight(1) suite.line:SetPoint("TOPLEFT") suite.line:SetPoint("TOPRIGHT")
  T.hover(suite)
  suite.text = T.wrap(T.text(suite, 11.5, "dim"), TREE_W - 26)
  suite.text:SetPoint("LEFT", 12, 0)
  suite:SetScript("OnClick", function() Settings.open("about") end)
  -- Show all settings
  W.all = T.toggle(tree, function(on)
    S().showAll = on
    if not on and page.current == "fine" then page.current = "general" end
    Settings.refresh()
  end)
  W.all:SetPoint("BOTTOMLEFT", 12, 58)
  W.allText = T.wrap(T.text(tree, 12.5, "ink"), TREE_W - 70)
  W.allText:SetPoint("LEFT", W.all, "RIGHT", 9, 0)
  -- the open page
  local right = CreateFrame("Frame", nil, page)
  right:SetPoint("TOPLEFT", TREE_W, 0)
  right:SetPoint("BOTTOMRIGHT")
  W.title, W.desc = T.heading(right)
  W.title:SetPoint("TOPLEFT", 16, -14)
  W.scroll = T.scroll(right)
  W.foot = T.text(right, 12, "dim")
  W.foot:SetPoint("BOTTOMLEFT", 16, 18)
  W.reset = T.button(right, "", nil, 26, "btn")
  W.reset:SetPoint("BOTTOMRIGHT", -14, 12)
  W.reset.onClick = function() Settings.resetPage(page.current) end
  -- search results
  W.results = CreateFrame("Frame", nil, W.scroll.child)
  W.results:SetPoint("TOPLEFT") W.results:SetPoint("RIGHT")
  W.hits = {}
  W.none = T.text(W.results, 12, "dim")
  W.none:SetPoint("TOPLEFT", 12, -8)
  page.Refresh = function() Settings.refresh() end
end

local function content(key)
  local c = W.contents[key]
  if not c then
    c = newContent(W.scroll.child)
    c:SetPoint("TOPLEFT") c:SetPoint("RIGHT", -6, 0)
    c:Hide()
    W.contents[key] = c
    build[key](c)
  end
  return c
end
Settings.content = content

-- opens the big window on that page
function Settings.open(key)
  if not W.page then return end
  key = BY[key] and key or "general"
  if key == "fine" then S().showAll = true end
  W.page.current, W.query = key, nil
  W.search:SetText("")
  W.search:ClearFocus()
  W.scroll:SetVerticalScroll(0)
  UI.showBig(true, "settings")
end

function Settings.resetPage(key)
  for _, k in ipairs(RESET[key] or {}) do S()[k] = DB.copy(DB.DEFAULTS[k]) end
  changed()
end

-- every row whose title or text matches, with the page it is on; a click opens that page
local function search(q)
  q = q:lower()
  local y, n = 0, 0
  for _, p in ipairs(PAGES) do
    local c = content(p.key)
    c:Refresh()
    for _, r in ipairs(c.rows) do
      local title, desc = r.title and r.title:GetText(), r.desc and r.desc:GetText()
      if title and (title:lower():find(q, 1, true) or desc:lower():find(q, 1, true)) then
        n = n + 1
        local b = W.hits[n]
        if not b then
          b = CreateFrame("Button", nil, W.results)
          b:SetHeight(46)
          T.hover(b)
          b.t = T.text(b, 13, "ink") b.t:SetPoint("TOPLEFT", 12, -7)
          b.d = T.text(b, 11.5, "dim") b.d:SetPoint("TOPLEFT", b.t, "BOTTOMLEFT", 0, -3)
          b.p = T.text(b, 12, "gold", "RIGHT") b.p:SetPoint("RIGHT", -12, 0)
          W.hits[n] = b
        end
        b:ClearAllPoints()
        b:SetPoint("TOPLEFT", 0, -y) b:SetPoint("RIGHT")
        b.t:SetText(title) b.d:SetText(desc) b.p:SetText(L[p.name] .. "  >")
        b:SetScript("OnClick", function() Settings.open(p.key) end)
        b:Show()
        y = y + 46
      end
    end
  end
  for i = n + 1, #W.hits do W.hits[i]:Hide() end
  W.none:SetShown(n == 0)
  W.none:SetText(L["Nothing found. Try a shorter word."])
  W.results:SetHeight(math.max(30, y))
  return math.max(30, y)
end

function Settings.refresh()
  if not W.none or not UI.bigShown() or not W.page:IsShown() then return end
  local page, q = W.page, W.query
  W.search:SetHint(L["Search settings"])
  local y = -44
  for _, b in ipairs(W.items) do
    local p = BY[b.key]
    local there = not p.fine or S().showAll
    b:SetShown(there)
    if there then
      if p.last then y = y - 8 end
      b:ClearAllPoints()
      b:SetPoint("TOPLEFT", W.tree, "TOPLEFT", 0, y)
      b:SetPoint("RIGHT", W.tree, "RIGHT", -1, 0)
      y = y - 30
      local on = not q and page.current == b.key
      b.label:SetText(L[p.name])
      T.setColor(b.label, on and "gold" or "ink")
      T.solid(b.bar, "gold")
      b.bar:SetShown(on)
      if on then T.solid(b.bg, "sel") else b.bg:SetColorTexture(0, 0, 0, 0) end
    end
  end
  W.all:Set(S().showAll)
  W.allText:SetText(L["Show all settings"])
  W.suite.text:SetText(DWD.Suite.text("partOf", DWD.LOCALE))

  local p = BY[page.current]
  local about = not q and p.last
  for key, c in pairs(W.contents) do c:SetShown(not q and key == page.current) end
  W.results:SetShown(q ~= nil)
  W.title:SetShown(not about) W.desc:SetShown(not about)
  W.foot:SetShown(not about and not q)
  W.reset:SetShown(not q and RESET[page.current] ~= nil)
  W.scroll:ClearAllPoints()
  W.scroll:SetPoint("TOPLEFT", 4, about and -12 or -58)
  W.scroll:SetPoint("BOTTOMRIGHT", -8, about and 8 or 48)
  local h
  if q then
    W.title:SetText(L["Search"])
    W.desc:SetText(L["Settings that match your word."])
    h = search(q)
  else
    W.title:SetText(L[p.name])
    W.desc:SetText(p.desc and L[p.desc] or "")
    local c = content(page.current)
    c:Show()
    c:Refresh()
    h = c.y
  end
  W.foot:SetText(L["Changes are saved right away."])
  W.reset:SetLabel(L["Reset this page"], true)
  W.scroll.child:SetHeight(math.max(1, h))
  W.scroll:Update()
end
