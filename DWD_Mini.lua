-- DWD: Ding When Done - the mini window (timer) as a rebuildable, customizable block
--
-- The same builder makes the real timer (top of the DWD window) and the live preview in
-- Settings > Layout. Every element can be removed (miniHidden) and the body rows can be reordered
-- (miniOrder). When icon, title, /dwd and lock are all removed the title bar disappears and the
-- - / + and X buttons move down into the body.
local _, DWD = ...

local L = DWD.L
local Core, Style, DB = DWD.Core, DWD.Style, DWD.DB

local Mini = {}
DWD.Mini = Mini

Mini.HEADER_H = 38
Mini.HEADER_ELEMENTS = { "icon", "title", "slash", "lock" }
Mini.ROWS = {
  readout = { "time", "kills", "status" },
  controls = { "start", "stop", "clock" },
  detail = { "detail", "total" },
  hint = { "hint" },
}
Mini.NAMES = {          -- English keys, translated live
  icon = "Icon", title = "Title", slash = "/dwd tag", lock = "Lock button",
  time = "Time to next level", kills = "Kills left", status = "Status",
  start = "START button", stop = "STOP / SAVE button", clock = "Session clock",
  detail = "Detail line", total = "Session total", hint = "Hint line",
}
Mini.ROW_NAMES = { readout = "Readout", controls = "Buttons", detail = "Details", hint = "Hint" }

local instances = {}
Mini.instances = instances

local function hiddenSet()
  return DB.settings().miniHidden
end

----------------------------------------------------------------------------------------------------
-- Build
----------------------------------------------------------------------------------------------------

-- root: frame to build into. opts = { preview = bool, actions = { start, stop, expand, close, lock, slash } }
function Mini.build(root, opts)
  opts = opts or {}
  local UI = DWD.UI
  local inst = { root = root, preview = opts.preview, el = {}, rows = {}, hot = {} }
  local el = inst.el

  local header = Style.panel("Frame", nil, root, "header")
  header:SetHeight(Mini.HEADER_H)
  inst.header = header

  el.icon = header:CreateTexture(nil, "ARTWORK")
  el.icon:SetSize(28, 28)
  el.icon:SetTexture(UI.MEDIA .. "Icon")

  -- title: "DWD" + "— Ding When Done"; in the big window also a sub line
  el.title = Style.text(header, 16, "amberText")
  el.title:SetText("DWD")
  el.fullName = Style.text(header, 12, "textPri")
  el.fullName:SetText("— Ding When Done")
  el.fullName:SetJustifyH("LEFT")
  if el.fullName.SetWordWrap then el.fullName:SetWordWrap(false) end
  el.sub = Style.text(header, 10, "textMuted")
  el.sub:SetJustifyH("LEFT")
  if el.sub.SetWordWrap then el.sub:SetWordWrap(false) end

  -- "/dwd" is a hidden button (easter egg)
  el.slash = CreateFrame("Button", nil, header)
  el.slash:SetSize(34, 16)
  el.slash.text = Style.text(el.slash, 10, "textMuted")
  el.slash.text:SetPoint("CENTER")
  el.slash.text:SetText("/dwd")
  if not opts.preview and opts.actions and opts.actions.slash then
    el.slash:SetScript("OnClick", opts.actions.slash)
  end

  el.lock = UI.button(header, 24, 24, nil, "slate")
  el.lock.icon = el.lock:CreateTexture(nil, "OVERLAY")
  el.lock.icon:SetSize(16, 16)
  el.lock.icon:SetTexture("Interface\\Icons\\INV_Misc_Key_03")
  el.lock.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
  el.lock.icon:SetPoint("CENTER")

  -- always visible: - / + and X (children of root so they survive a hidden title bar)
  inst.close = UI.button(root, 24, 24, nil, "dangerHover")
  inst.close:SetLabel("X")
  inst.expand = UI.button(root, 24, 24, nil, "slate")
  inst.expand:SetLabel("+")
  inst.close:SetFrameLevel(header:GetFrameLevel() + 5)
  inst.expand:SetFrameLevel(header:GetFrameLevel() + 5)

  local body = Style.panel("Frame", nil, root, "well")
  inst.body = body

  local function row(name)
    local r = CreateFrame("Frame", nil, body)
    r.name = name
    inst.rows[name] = r
    return r
  end

  -- readout
  local ro = row("readout")
  el.time = CreateFrame("Frame", nil, ro)
  el.time:SetSize(170, 40)
  el.time.caption = UI.label(el.time, "TIME TO NEXT LEVEL", 10, "textMuted")
  el.time.caption:SetPoint("TOPLEFT", el.time, "TOPLEFT", 0, 0)
  el.time.value = Style.text(el.time, 17, "textMuted")
  el.time.value:SetPoint("TOPLEFT", el.time, "TOPLEFT", 0, -14)
  el.time.value:SetText("--:--")
  el.kills = CreateFrame("Frame", nil, ro)
  el.kills:SetSize(120, 40)
  el.kills.caption = UI.label(el.kills, "KILLS LEFT", 10, "textMuted")
  el.kills.caption:SetPoint("TOPLEFT", el.kills, "TOPLEFT", 0, 0)
  el.kills.value = Style.text(el.kills, 17, "textMuted")
  el.kills.value:SetPoint("TOPLEFT", el.kills, "TOPLEFT", 0, -14)
  el.kills.value:SetText("--")
  el.status = Style.text(ro, 10, "textSec")
  el.status:SetJustifyH("RIGHT")

  -- controls
  local co = row("controls")
  el.start = UI.button(co, 64, 22, "START", "emerald")
  el.stop = UI.button(co, 88, 22, "STOP", "amber")
  if not opts.preview and opts.actions then
    el.start:SetScript("OnClick", opts.actions.start)
    el.stop:SetScript("OnClick", opts.actions.stop)
    el.start:SetTooltip("Starts the session and remembers the XP you still need.")
    el.stop:SetTooltip(function()
      local st = Core.S.state
      if st == "stopped" or st == "levelup" then return L["Name the session and save it to the history. Starts a fresh session."] end
      return L["Stops the session and asks for a name to save it."]
    end)
  end
  el.clock = Style.text(co, 11, "textSec")
  el.clock:SetJustifyH("RIGHT")

  -- detail
  local de = row("detail")
  inst.sep = de:CreateTexture(nil, "BORDER")
  inst.sep:SetHeight(1)
  inst.sep:SetPoint("TOPLEFT", de, "TOPLEFT", 8, 0)
  inst.sep:SetPoint("TOPRIGHT", de, "TOPRIGHT", -8, 0)
  el.total = Style.text(de, 11, "emeraldTxt")
  el.total:SetJustifyH("RIGHT")
  el.detail = Style.text(de, 11, "textPri")
  el.detail:SetJustifyH("LEFT")
  if el.detail.SetWordWrap then el.detail:SetWordWrap(false) end

  -- hint
  local hi = row("hint")
  el.hint = Style.text(hi, 10, "textMuted")
  el.hint:SetJustifyH("LEFT")
  if el.hint.SetWordWrap then el.hint:SetWordWrap(false) end

  local function skinSep()
    local c = Style.isClassic() and { 0.5, 0.42, 0.24, 0.7 } or Style.PALETTE.borderSub
    inst.sep:SetColorTexture(c[1], c[2], c[3], 0.85)
  end
  skinSep()
  Style.onSkinChanged(skinSep)

  if opts.preview then Mini.addHotspots(inst) end
  instances[#instances + 1] = inst
  return inst
end

----------------------------------------------------------------------------------------------------
-- Preview editing: click an element to remove / bring it back, drag a row grip to move the row
----------------------------------------------------------------------------------------------------

local function regionOf(inst, name)
  return inst.el[name]
end

function Mini.addHotspots(inst)
  local UI = DWD.UI
  for name in pairs(Mini.NAMES) do
    local target = regionOf(inst, name)
    local parentFrame = (target.GetParent and target:GetParent()) or inst.root
    local hs = CreateFrame("Button", nil, parentFrame)
    hs:SetFrameLevel((parentFrame:GetFrameLevel() or 1) + 10)
    hs:SetPoint("TOPLEFT", target, "TOPLEFT", -2, 2)
    hs:SetPoint("BOTTOMRIGHT", target, "BOTTOMRIGHT", 2, -2)
    hs.name = name
    Style.setEdges(hs, nil)
    hs:SetScript("OnEnter", function(self)
      local hidden = hiddenSet()[self.name]
      Style.setEdges(self, Style.C(hidden and "emeraldTxt" or "redText"), 1)
      if GameTooltip then
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText(string.format(hidden and L["Click to show: %s"] or L["Click to remove: %s"],
          L[Mini.NAMES[self.name]]), 1, 1, 1, 1, true)
        GameTooltip:Show()
      end
    end)
    hs:SetScript("OnLeave", function(self)
      Style.setEdges(self, nil)
      if GameTooltip and GameTooltip.IsOwned and GameTooltip:IsOwned(self) then GameTooltip:Hide() end
    end)
    hs:SetScript("OnClick", function(self)
      local h = hiddenSet()
      h[self.name] = (not h[self.name]) or nil
      Mini.applyAll()
      if self:GetScript("OnEnter") then self:GetScript("OnEnter")(self) end
    end)
    inst.hot[name] = hs
  end

  -- row grips (left of the preview)
  inst.grips = {}
  for rowName, r in pairs(inst.rows) do
    local g = UI.button(inst.root, 14, 16, nil, "slate")
    g:SetLabel("=")
    g.rowName = rowName
    g:SetTooltip(function() return string.format(L["Drag to move the row: %s"], L[Mini.ROW_NAMES[rowName]]) end)
    g:SetScript("OnMouseUp", function(self)
      self.isPressed = false
      Style.applyButtonVisuals(self)
      Mini.dropRow(inst, self.rowName)
    end)
    inst.grips[rowName] = g
  end
end

-- reorder after a grip was released: the row goes to the slot nearest to the cursor
function Mini.dropRow(inst, rowName)
  if not GetCursorPosition then return end
  local _, cy = GetCursorPosition()
  local scale = inst.body:GetEffectiveScale() or 1
  cy = cy / scale
  local order = DB.settings().miniOrder
  local bestIdx, bestD
  for i, name in ipairs(order) do
    local r = inst.rows[name]
    local top, bottom = r:GetTop(), r:GetBottom()
    if top and bottom then
      local d = math.abs((top + bottom) / 2 - cy)
      if not bestD or d < bestD then bestIdx, bestD = i, d end
    end
  end
  if not bestIdx then return end
  local from
  for i, name in ipairs(order) do if name == rowName then from = i end end
  if not from or from == bestIdx then return end
  table.remove(order, from)
  table.insert(order, bestIdx, rowName)
  Mini.applyAll()
end

-- move a row one step up (-1) or down (+1)
function Mini.moveRow(rowName, dir)
  local order = DB.settings().miniOrder
  for i, name in ipairs(order) do
    if name == rowName then
      local j = i + dir
      if j >= 1 and j <= #order then order[i], order[j] = order[j], order[i] end
      break
    end
  end
  Mini.applyAll()
end

----------------------------------------------------------------------------------------------------
-- Layout
----------------------------------------------------------------------------------------------------

function Mini.headerVisible()
  local h = hiddenSet()
  for _, n in ipairs(Mini.HEADER_ELEMENTS) do
    if not h[n] then return true end
  end
  return false
end

-- width: inner width of the block. Returns the height it uses.
function Mini.layout(inst, width, big)
  local s = DB.settings()
  local h = s.miniHidden
  local preview = inst.preview
  local compact = s.miniCompact
  local el = inst.el
  inst.width = width

  local function vis(name) return preview or not h[name] end
  local function show(region, name)
    if vis(name) then
      region:Show()
      if region.SetAlpha then region:SetAlpha((preview and h[name]) and 0.3 or 1) end
    else
      region:Hide()
    end
  end

  -- header
  local headerOn = preview or Mini.headerVisible()
  local y = 0
  inst.header:ClearAllPoints()
  inst.close:ClearAllPoints()
  inst.expand:ClearAllPoints()
  if headerOn then
    inst.header:Show()
    inst.header:SetPoint("TOPLEFT", inst.root, "TOPLEFT", 0, 0)
    inst.header:SetPoint("TOPRIGHT", inst.root, "TOPRIGHT", 0, 0)
    local headerH = big and 46 or (compact and 30 or Mini.HEADER_H)
    inst.header:SetHeight(headerH)
    inst.close:SetPoint("RIGHT", inst.header, "RIGHT", -8, 0)
    inst.expand:SetPoint("RIGHT", inst.close, "LEFT", -4, 0)
    local x = 8
    show(el.icon, "icon")
    el.icon:ClearAllPoints()
    local iconS = big and 34 or (compact and 22 or 28)
    el.icon:SetSize(iconS, iconS)
    if vis("icon") then
      el.icon:SetPoint("LEFT", inst.header, "LEFT", x, 0)
      x = x + iconS + 8
    end
    show(el.title, "title")
    show(el.fullName, "title")
    el.title:ClearAllPoints()
    el.sub:ClearAllPoints()
    if big and vis("title") then
      el.title:SetPoint("TOPLEFT", inst.header, "TOPLEFT", x, -7)
      el.sub:SetPoint("TOPLEFT", el.title, "BOTTOMLEFT", 0, -3)
      el.sub:SetText(string.format("%s  ·  /dwd  ·  v%s", L["Grind tracker for WoW: Forever"], DWD.VERSION))
      el.sub:Show()
    else
      el.title:SetPoint("LEFT", inst.header, "LEFT", x, 0)
      el.sub:Hide()
    end
    el.fullName:ClearAllPoints()
    el.fullName:SetPoint("BOTTOMLEFT", el.title, "BOTTOMRIGHT", 6, 1)
    local right = inst.expand
    show(el.lock, "lock")
    el.lock:ClearAllPoints()
    if vis("lock") then
      el.lock:SetPoint("RIGHT", inst.expand, "LEFT", -4, 0)
      right = el.lock
    end
    show(el.slash, "slash")
    el.slash:ClearAllPoints()
    if vis("slash") then
      el.slash:SetPoint("RIGHT", right, "LEFT", -4, 0)
      right = el.slash
    end
    el.fullName:SetPoint("RIGHT", right, "LEFT", -6, 0)
    el.sub:SetPoint("RIGHT", right, "LEFT", -6, 0)
    y = -(headerH + 4)
  else
    inst.header:Hide()
  end

  inst.body:ClearAllPoints()
  inst.body:SetPoint("TOPLEFT", inst.root, "TOPLEFT", 6, y)
  inst.body:SetPoint("TOPRIGHT", inst.root, "TOPRIGHT", -6, y)

  -- rows
  local pad = compact and 4 or 8
  local gap = compact and 2 or 6
  local rowY = -pad
  local firstRow = true
  local reserveRight = headerOn and 0 or 58         -- room for - / + and X when there is no title bar
  if not headerOn then
    inst.close:SetPoint("TOPRIGHT", inst.body, "TOPRIGHT", -4, -4)
    inst.expand:SetPoint("RIGHT", inst.close, "LEFT", -4, 0)
    inst.close:SetSize(22, 20)
    inst.expand:SetSize(22, 20)
  else
    inst.close:SetSize(24, 24)
    inst.expand:SetSize(24, 24)
  end
  local numSize = s.numberSize or 17

  for _, rowName in ipairs(s.miniOrder) do
    local r = inst.rows[rowName]
    local any = false
    for _, n in ipairs(Mini.ROWS[rowName]) do if vis(n) then any = true end end
    if any then
      r:Show()
      local rr = firstRow and reserveRight or 0
      local rowH
      if rowName == "readout" then
        rowH = 16 + numSize + (compact and 0 or 4)
        el.time.value.dwdSize, el.kills.value.dwdSize = numSize, numSize
        Style.applyText(el.time.value) Style.applyText(el.kills.value)
        el.time:SetHeight(rowH) el.kills:SetHeight(rowH)
        show(el.time, "time") show(el.kills, "kills") show(el.status, "status")
        el.time:ClearAllPoints() el.kills:ClearAllPoints() el.status:ClearAllPoints()
        local x = 10
        if vis("time") then el.time:SetPoint("TOPLEFT", r, "TOPLEFT", x, 0) x = x + 180 end
        el.kills:SetPoint("TOPLEFT", r, "TOPLEFT", x, 0)
        el.status:SetPoint("TOPRIGHT", r, "TOPRIGHT", -10 - rr, 0)
      elseif rowName == "controls" then
        rowH = 24
        show(el.start, "start") show(el.stop, "stop") show(el.clock, "clock")
        el.start:ClearAllPoints() el.stop:ClearAllPoints() el.clock:ClearAllPoints()
        local x = 8
        if vis("start") then el.start:SetPoint("LEFT", r, "LEFT", x, 0) x = x + 68 end
        el.stop:SetPoint("LEFT", r, "LEFT", x, 0)
        el.clock:SetPoint("RIGHT", r, "RIGHT", -10 - rr, 0)
      elseif rowName == "detail" then
        rowH = compact and 18 or 24
        show(el.detail, "detail") show(el.total, "total")
        el.detail:ClearAllPoints() el.total:ClearAllPoints()
        local ty = compact and -4 or -8
        el.total:SetPoint("TOPRIGHT", r, "TOPRIGHT", -10 - rr, ty)
        el.detail:SetPoint("TOPLEFT", r, "TOPLEFT", 10, ty)
        if vis("total") then
          el.detail:SetPoint("RIGHT", el.total, "LEFT", -8, 0)
        else
          el.detail:SetPoint("RIGHT", r, "RIGHT", -10 - rr, 0)
        end
        if firstRow then inst.sep:Hide() else inst.sep:Show() end
      else
        rowH = 14
        show(el.hint, "hint")
        el.hint:ClearAllPoints()
        el.hint:SetPoint("LEFT", r, "LEFT", 8, 0)
        el.hint:SetPoint("RIGHT", r, "RIGHT", -8 - rr, 0)
      end
      if firstRow and not headerOn and rowH < 22 then rowH = 22 end
      r:ClearAllPoints()
      r:SetPoint("TOPLEFT", inst.body, "TOPLEFT", 0, rowY)
      r:SetPoint("TOPRIGHT", inst.body, "TOPRIGHT", 0, rowY)
      r:SetHeight(rowH)
      rowY = rowY - rowH - gap
      firstRow = false
      if inst.grips then
        local g = inst.grips[rowName]
        g:ClearAllPoints()
        g:SetPoint("RIGHT", inst.root, "LEFT", -4, 0)
        g:SetPoint("TOP", r, "TOP", 0, 0)
        g:Show()
      end
    else
      r:Hide()
      if inst.grips then inst.grips[rowName]:Hide() end
    end
  end
  local bodyH = -rowY - gap + pad
  if bodyH < 26 then bodyH = 26 end
  inst.body:SetHeight(bodyH)
  inst.height = -y + bodyH
  return inst.height
end

-- re-layout every instance and the main window
function Mini.applyAll()
  local UI = DWD.UI
  for _, inst in ipairs(instances) do
    if inst.preview then
      local w = DB.settings().miniWidth
      local hgt = Mini.layout(inst, w)
      inst.root:SetSize(w, hgt + 6)
    end
  end
  if UI.layout then UI.layout() end
  if UI.refreshTimer then UI.refreshTimer() end
end

----------------------------------------------------------------------------------------------------
-- Values
----------------------------------------------------------------------------------------------------

local STATUS = {
  ready = { "READY", "textSec" },
  running = { "RUNNING", "emeraldTxt" },
  stopped = { "STOPPED", "amberText" },
  levelup = { "LEVEL UP", "amberText" },
}

function Mini.refresh(inst, c)
  local UI = DWD.UI
  local el = inst.el
  local state = c.state

  local label, color = STATUS[state][1], STATUS[state][2]
  if c.noXP == "max" then label, color = "MAX LEVEL", "textMuted"
  elseif c.noXP == "xpoff" then label, color = "XP OFF", "textMuted"
  elseif c.hidden then label, color = "XP HIDDEN", "amberText" end
  if state == "stopped" and not c.archived then label = "NOT SAVED" end
  el.status:SetText(L[label])
  Style.setColor(el.status, color)

  local timeStr, killsStr = "--:--", "--"
  local timeColor, killsColor = "textMuted", "textMuted"
  if state == "levelup" then
    timeStr, killsStr = L["LEVEL UP!"], "--"
    timeColor = "amberText"
  elseif c.timeLeft then
    timeStr = UI.duration(c.timeLeft)
    killsStr = string.format("%d", c.killsLeft)
    if state == "running" then
      timeColor, killsColor = "emeraldTxt", "emeraldTxt"
    else
      timeColor, killsColor = "textPri", "textPri"
    end
  end
  el.time.value:SetText(timeStr)
  el.kills.value:SetText(killsStr)
  Style.setColor(el.time.value, timeColor)
  Style.setColor(el.kills.value, killsColor)

  if state == "ready" then
    el.clock:SetText(inst.preview and string.format(L["Session %s"], "12:34") or "")
  else
    el.clock:SetText(string.format(L["Session %s"], UI.duration(c.elapsed)))
  end

  local detail, hint = "", ""
  local xpLeft = c.xpLeft
  if state == "ready" then
    if xpLeft then detail = string.format(L["%s XP left to the next level"], UI.int(xpLeft)) end
  elseif c.xpPerMin then
    detail = string.format(L["%s XP/min · %s XP/kill · %d kills · %s XP left"],
      UI.num(c.xpPerMin), UI.num(c.xpPerKill), c.kills, UI.int(xpLeft or 0))
  else
    detail = string.format(L["%d kills · %s XP left"], c.kills, UI.int(xpLeft or 0))
  end
  if state == "ready" and not inst.preview then
    el.total:SetText("")
  else
    el.total:SetText(string.format(L["Total: %s XP"], UI.int(c.xpGained)))
  end

  if c.noXP == "max" then hint = L["Max level reached. Nothing to grind."]
  elseif c.noXP == "xpoff" then hint = L["XP gain is switched off for this character."]
  elseif c.hidden then hint = L["The game hides your XP right now. Try /dwd check."]
  elseif state == "ready" then hint = L["Press START, then kill mobs. Only mob kills count."]
  elseif state == "levelup" then hint = L["Ding! Press SAVE to name and keep the session."]
  elseif state == "stopped" then hint = L["Stopped. Press SAVE to name and keep the session."]
  elseif c.kills == 0 then hint = L["Waiting for the first kill..."]
  end
  if hint == "" and (c.excludedQuest + c.excludedOther) > 0 then
    hint = string.format(L["Ignored non-kill XP: %s (quests: %s)"], UI.int(c.excludedQuest + c.excludedOther),
      UI.int(c.excludedQuest))
  end
  el.detail:SetText(detail)
  el.hint:SetText(hint)

  -- START | STOP / SAVE
  local finished = state == "stopped" or state == "levelup"
  if finished then
    UI.lt(el.stop, "SAVE")
    el.stop:SetVariant("emerald")
  else
    UI.lt(el.stop, "STOP")
    el.stop:SetVariant("amber")
  end
  if inst.preview then
    el.start:SetActiveEnabled(true)
    el.stop:SetActiveEnabled(true)
  else
    el.start:SetActiveEnabled(state == "ready" and not c.noXP and not c.hidden)
    el.stop:SetActiveEnabled(state == "running" or finished)
  end
end
