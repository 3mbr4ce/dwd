-- DWD: Ding When Done - guided tour: darkens everything but one part of DWD and explains it
-- in a speech bubble. Offered on the first start, again from Settings > General or /dwd tour.
local _, DWD = ...

local L = DWD.L
local Style, DB, UI = DWD.Style, DWD.DB, DWD.UI
local ui = UI.ui

local Tour = { active = false, index = 0 }
DWD.Tour = Tour

local function page(name) return UI.pages[name] end
local function expandTo(tab, sub)
  return function()
    if not ui.expanded then UI.setExpanded(true) end
    if UI.activeTab ~= tab then UI.selectTab(tab) end
    if sub then
      local P = page("settings")
      P.sub = sub
      P.refresh()
    end
  end
end
local function mini()
  if ui.expanded then UI.setExpanded(false) end
end
local function advancedOn()
  DB.settings().advancedCompare = true
  expandTo("compare")()
  UI.layout()
  UI.refreshPage()
end

-- { text key, target function, setup function }
Tour.STEPS = {
  { "Welcome to DWD – Ding When Done! This tour shows you every part of the addon. Use Next and Back, or end the tour at any time.", function() return ui.frame end, mini },
  { "The title bar. Drag the window with the left mouse button. Its top edge stays where you put it, so DWD always grows downwards.", function() return ui.mini.header end, mini },
  { "The key locks the window position, so you cannot drag it by accident.", function() return ui.lockBtn end, mini },
  { "/dwd opens and hides DWD from the chat. Rumour has it that clicking this little tag does something, too ...", function() return ui.slashTag end, mini },
  { "+ opens the big window with History, Compare and Settings. - makes DWD small again.", function() return ui.expandBtn end, mini },
  { "X or ESC hides DWD. Type /dwd or use the minimap button to bring it back.", function() return ui.closeBtn end, mini },
  { "Time to next level: how long you still need at the pace of this session's mob-kill XP.", function() return ui.timeBlock end, mini },
  { "Kills left: how many kills of your average XP you still need.", function() return ui.killsBlock end, mini },
  { "The status: READY, RUNNING, NOT SAVED or LEVEL UP. MAX LEVEL, XP OFF and XP HIDDEN tell you when DWD cannot measure.", function() return ui.statusText end, mini },
  { "START begins a session. DWD remembers how much XP you still need for the next level.", function() return ui.startBtn end, mini },
  { "STOP ends the session and asks for a name. SAVE keeps it in the history and starts fresh. On a level-up DWD stops by itself.", function() return ui.stopBtn end, mini },
  { "The session clock: active time since START.", function() return ui.clockText end, mini },
  { "XP per minute, XP per kill, kills and XP left. Only mob kills count, quest and exploration XP are ignored.", function() return ui.detailText end, mini },
  { "Total: all mob-kill XP you made in this session.", function() return ui.totalText end, mini },
  { "Hints, and how much non-kill XP was ignored.", function() return ui.hintText end, mini },
  { "The big window has three tabs: History, Compare and Settings.", function() return ui.tabs end, expandTo("history") },
  { "History: your last 50 sessions with name, date, level, time, kills, XP and XP per minute. Hover a row for all details. The best session is shown in gold.", function() return page("history").list end, expandTo("history") },
  { "On every row: the pencil renames the session, A and B add it to Compare, x deletes it.", function()
      local r = page("history").list.rows[1]
      return (r and r:IsShown()) and r or page("history").list end, expandTo("history") },
  { "Clear history removes all sessions. Click twice to be sure.", function() return page("history").clear end, expandTo("history") },
  { "Drag this corner to make the big window wider or taller. Double-click it for the default size.", function() return ui.grip end, expandTo("history") },
  { "Compare: pick session A and session B with the arrows, or with A / B in the History tab.", function() return page("compare").aText end, expandTo("compare") },
  { "Reset clears both sessions so you can compare anew.", function() return page("compare").reset end, expandTo("compare") },
  { "Every number side by side, normalised by time: XP per minute and hour, XP per kill, and what each session would make in the other one's time. The more profitable session gets a green border.", function() return page("compare").tableArea end, expandTo("compare") },
  { "The verdict: which session pays off more, and by how much.", function() return page("compare").verdict end, expandTo("compare") },
  { "Advanced comparison: the simulator plays a session on with your own length and breaks, for A and B side by side.", function() return page("compare").sim end, advancedOn },
  { "The in-depth window: every kill in order with mob and XP, XP per mob, and detailed numbers for A or B.", function() return ui.side end, advancedOn },
  { "Settings are sorted into sub-tabs.", function() return page("settings").subBar1 end, expandTo("settings", "appearance") },
  { "Appearance: Modern or Blizzard look, background opacity, window size and font size.", function() return page("settings").subs.appearance end, expandTo("settings", "appearance") },
  { "Layout: your small window, live. Click any part to remove it or bring it back, drag the = grip to move a row.", function() return page("settings").previewRoot end, expandTo("settings", "layout") },
  { "XP bar: an optional segmented XP bar under DWD, with segments, size and colour to choose.", function() return page("settings").subs.xpbar end, expandTo("settings", "xpbar") },
  { "Visibility: hide DWD in combat or show it only in combat, hide it while resting, fade it out, and the minimap button.", function() return page("settings").subs.visibility end, expandTo("settings", "visibility") },
  { "Language: English or Deutsch, switched instantly.", function() return page("settings").subs.language end, expandTo("settings", "language") },
  { "Comparison: turn the advanced comparison on or off, and choose how strictly kills are counted.", function() return page("settings").subs.comparison end, expandTo("settings", "comparison") },
  { "General: start this tour again any time (or type /dwd tour), lock the window, clear the history.", function() return page("settings").tourBtn end, expandTo("settings", "general") },
  { "Demo mode fills DWD with made-up sessions, great for trying everything out or for screenshots. Nothing is saved, your own data comes back when you turn it off.", function() return page("settings").cbDemo end, expandTo("settings", "general") },
  { "About: who made DWD and where to find more.", function() return page("settings").subs.about end, expandTo("settings", "about") },
  { "DWD also has its own page in the game's Options > AddOns, with the same links to copy. /dwd about takes you there.", function() return page("settings").optionsBtn end, expandTo("settings", "about") },
  { "The minimap button: left-click shows or hides DWD, right-click opens the settings, drag it around the minimap.", function() return ui.minimapButton end, mini },
  { "That's it! Press START and go farm. Good luck with your next ding!", function() return ui.frame end, mini },
}

----------------------------------------------------------------------------------------------------
-- Frames
----------------------------------------------------------------------------------------------------

local overlay, bubble

local function build()
  if overlay then return end
  overlay = CreateFrame("Frame", "DWDTourOverlay", UIParent)
  overlay:SetAllPoints(UIParent)
  overlay:SetFrameStrata("FULLSCREEN")
  overlay:EnableMouse(true)
  overlay:Hide()
  overlay.dark = {}
  for i = 1, 4 do
    local t = overlay:CreateTexture(nil, "BACKGROUND")
    t:SetColorTexture(0, 0, 0, 0.72)
    overlay.dark[i] = t
  end
  overlay.ring = CreateFrame("Frame", nil, overlay)
  Style.setEdges(overlay.ring, Style.C("amberText"), 2)

  local template = BackdropTemplateMixin and "BackdropTemplate" or nil
  bubble = Style.panel("Frame", "DWDTourBubble", UIParent, "app", template)
  bubble.noOpacity = true
  Style.applyPanel(bubble)
  bubble:SetFrameStrata("FULLSCREEN_DIALOG")
  bubble:SetWidth(320)
  bubble:EnableMouse(true)
  bubble:Hide()
  bubble.step = Style.text(bubble, 10, "textMuted")
  bubble.step:SetPoint("TOPLEFT", bubble, "TOPLEFT", 16, -14)
  bubble.text = Style.text(bubble, 12, "textPri")
  bubble.text:SetPoint("TOPLEFT", bubble, "TOPLEFT", 16, -30)
  bubble.text:SetWidth(288)
  bubble.text:SetJustifyH("LEFT")
  if bubble.text.SetWordWrap then bubble.text:SetWordWrap(true) end
  bubble.next = UI.button(bubble, 80, 22, "Next", "emerald")
  bubble.next:SetPoint("BOTTOMRIGHT", bubble, "BOTTOMRIGHT", -14, 12)
  bubble.back = UI.button(bubble, 70, 22, "Back", "slate")
  bubble.back:SetPoint("RIGHT", bubble.next, "LEFT", -6, 0)
  bubble.stop = UI.button(bubble, 90, 22, "End tour", "dangerHover")
  bubble.stop:SetPoint("BOTTOMLEFT", bubble, "BOTTOMLEFT", 14, 12)
  bubble.arrow = Style.text(bubble, 14, "amberText")
end

local function rectOf(target)
  if not target or not target.GetLeft then return nil end
  local l, r, t, b = target:GetLeft(), target:GetRight(), target:GetTop(), target:GetBottom()
  if not (l and r and t and b) then return nil end
  local scale = (target.GetEffectiveScale and target:GetEffectiveScale())
    or (target.GetParent and target:GetParent() and target:GetParent():GetEffectiveScale()) or 1
  local k = scale / (UIParent:GetEffectiveScale() or 1)
  return l * k - 4, r * k + 4, t * k + 4, b * k - 4
end

local function place(target)
  local W, H = UIParent:GetWidth() or 1920, UIParent:GetHeight() or 1080
  local l, r, t, b = rectOf(target)
  if not l then l, r, t, b = W / 2, W / 2, H / 2, H / 2 end
  local d = overlay.dark
  local function rect(tex, x1, y1, x2, y2)
    tex:ClearAllPoints()
    if x2 <= x1 or y1 <= y2 then tex:Hide() return end
    tex:SetPoint("TOPLEFT", overlay, "BOTTOMLEFT", x1, y1)
    tex:SetPoint("BOTTOMRIGHT", overlay, "BOTTOMLEFT", x2, y2)
    tex:Show()
  end
  rect(d[1], 0, H, W, t)          -- above
  rect(d[2], 0, b, W, 0)          -- below
  rect(d[3], 0, t, l, b)          -- left
  rect(d[4], r, t, W, b)          -- right
  overlay.ring:ClearAllPoints()
  overlay.ring:SetPoint("TOPLEFT", overlay, "BOTTOMLEFT", l, t)
  overlay.ring:SetPoint("BOTTOMRIGHT", overlay, "BOTTOMLEFT", r, b)

  -- bubble: below the target if there is room, else above; inside the screen
  local bh = bubble:GetHeight() or 120
  local bw = 320
  local x = math.max(8, math.min(l, W - bw - 8))
  local y
  if b - bh - 16 > 0 then y = b - 12 else y = math.min(H - 8, t + bh + 12) end
  if (t - b) > H * 0.6 then         -- very tall target: put the bubble beside it
    y = math.min(H - 8, t)
    x = (r + bw + 16 < W) and (r + 12) or math.max(8, l - bw - 12)
  end
  bubble:ClearAllPoints()
  bubble:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", x, y)
end

local function isUsable(target)
  return target and target.IsShown and target:IsShown() and (not target.IsVisible or target:IsVisible())
end

local function show(i, dir)
  local steps = Tour.STEPS
  while i >= 1 and i <= #steps do
    local st = steps[i]
    if st[3] then st[3]() end
    local target = st[2]()
    if isUsable(target) then break end
    i = i + (dir or 1)
  end
  if i < 1 then i = 1 end
  if i > #steps then Tour.stop() return end
  Tour.index = i
  local st = steps[i]
  Tour.target = st[2]()
  bubble.step:SetText(string.format(L["Step %d of %d"], i, #steps))
  bubble.text:SetText(L[st[1]])
  bubble:SetHeight((bubble.text:GetStringHeight() or 40) + 80)
  UI.lt(bubble.next, i == #steps and "Finish" or "Next")
  bubble.back:SetActiveEnabled(i > 1)
  bubble.next:Show() bubble.back:Show()
  UI.lt(bubble.stop, "End tour")
  overlay:Show()
  bubble:Show()
  place(Tour.target)
end

function Tour.start()
  build()
  DB.settings().tourSeen = true
  Tour.saved = {
    expanded = ui.expanded, tab = UI.activeTab, adv = DB.settings().advancedCompare,
    sub = UI.pages.settings and UI.pages.settings.sub,
  }
  Tour.active = true
  UI.show(true)
  bubble.next:SetScript("OnClick", function()
    if Tour.index >= #Tour.STEPS then Tour.stop() else show(Tour.index + 1, 1) end
  end)
  bubble.back:SetScript("OnClick", function() show(Tour.index - 1, -1) end)
  bubble.stop:SetScript("OnClick", function() Tour.stop() end)
  -- keep the hole on its target while things move (e.g. layout changes)
  local acc = 0
  overlay:SetScript("OnUpdate", function(_, e)
    acc = acc + (e or 0)
    if acc < 0.1 then return end
    acc = 0
    if Tour.active then place(Tour.target) end
  end)
  show(1, 1)
end

function Tour.stop()
  if not Tour.active then return end
  Tour.active = false
  overlay:Hide()
  bubble:Hide()
  local s = Tour.saved or {}
  DB.settings().advancedCompare = s.adv and true or false
  if UI.pages.settings and s.sub then UI.pages.settings.sub = s.sub end
  UI.activeTab = s.tab or "history"
  if ui.tabs then ui.tabs:Select(UI.activeTab) end
  UI.setExpanded(s.expanded)
  if DWD.Extras then DWD.Extras.updateVisibility() end
end

-- first start: a small bubble under DWD that offers the tour (no darkening)
function Tour.offer()
  build()
  if Tour.active or not ui.frame or not ui.frame:IsShown() then return end
  bubble.step:SetText("")
  bubble.text:SetText(L["New here? The tour shows you every button and tab of DWD in a minute."])
  bubble:SetHeight((bubble.text:GetStringHeight() or 40) + 80)
  UI.lt(bubble.next, "Take tour")
  UI.lt(bubble.stop, "No thanks")
  bubble.back:Hide()
  bubble.next:SetScript("OnClick", function() bubble:Hide() Tour.start() end)
  bubble.stop:SetScript("OnClick", function() DB.settings().tourSeen = true bubble:Hide() end)
  bubble:ClearAllPoints()
  bubble:SetPoint("TOPLEFT", ui.frame, "BOTTOMLEFT", 0, -16)
  bubble:Show()
end
