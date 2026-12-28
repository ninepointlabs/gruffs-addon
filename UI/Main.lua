-- Main window shell for Gruff's Addon (/gruff or /warrior).
-- Tabs: Home · Rotation · Gear · Leveling · Reminders · Options
-- Every tab renders inside a ScrollFrame with measured heights so wrapped text
-- never overlaps or clips off the bottom of the window.
local _, ns = ...
local UI = ns.UI

local win, scroll, content, specPill, profBtn
local tabButtons = {}
local activeTab = "home"

local TABS = {
    { key = "home", label = "Home" },
    { key = "rotation", label = "Rotation" },
    { key = "gear", label = "Gear" },
    { key = "leveling", label = "Leveling" },
    { key = "reminders", label = "Reminders" },
    { key = "options", label = "Options" },
}

local CONTENT_W = 582

local function clearContent()
    if not content then return end
    if content.children then
        for _, c in ipairs(content.children) do
            c:Hide()
            if c.SetParent then c:SetParent(nil) end
        end
    end
    content.children = {}
    if scroll and scroll.SetVerticalScroll then scroll:SetVerticalScroll(0) end
end

local function measureHeight(fs, text, width, size)
    if fs.GetStringHeight then
        local ok, h = pcall(fs.GetStringHeight, fs)
        if ok and type(h) == "number" and h > 0 then return h end
    end
    -- Fallback estimator for headless tests
    local charsPerLine = math.max(20, math.floor((width or CONTENT_W) / ((size or 12) * 0.55)))
    local lines = 0
    for seg in (tostring(text or "") .. "\n"):gmatch("([^\n]*)\n") do
        lines = lines + math.max(1, math.ceil(#seg / charsPerLine))
    end
    return lines * ((size or 12) + 4)
end

local function addLine(text, y, size, color, xOffset, width)
    xOffset = xOffset or 16
    width = width or (CONTENT_W - xOffset - 16)
    size = size or 12
    local fs = UI.Text(content, size, color or UI.C.text)
    fs:SetPoint("TOPLEFT", content, "TOPLEFT", xOffset, y)
    fs:SetWidth(width)
    fs:SetText(text)
    table.insert(content.children, fs)
    local h = measureHeight(fs, text, width, size)
    return fs, y - h - 6
end

local function addSectionHeader(title, y)
    y = y - 8
    local line = content:CreateTexture(nil, "ARTWORK")
    line:SetHeight(1)
    line:SetPoint("TOPLEFT", content, "TOPLEFT", 16, y)
    line:SetPoint("TOPRIGHT", content, "TOPRIGHT", -16, y)
    line:SetColorTexture(UI.C.border[1], UI.C.border[2], UI.C.border[3], 0.9)
    table.insert(content.children, line)
    y = y - 8
    local fs
    fs, y = addLine(title, y, 13, UI.Accent(), 16)
    return y
end

local function addCheckbox(label, x, y, getter, setter, width)
    local cb = UI.Check(content, label, getter, setter)
    cb:SetPoint("TOPLEFT", content, "TOPLEFT", x, y)
    if cb.textLabel and width then cb.textLabel:SetWidth(width) end
    table.insert(content.children, cb)
    return cb
end

local function addModRow(label, key, y)
    local fs = UI.Text(content, 12, UI.C.dim)
    fs:SetPoint("TOPLEFT", content, "TOPLEFT", 16, y - 4)
    fs:SetWidth(210)
    fs:SetText(label)
    table.insert(content.children, fs)
    local cur = (ns.db.char[key] and ns.db.char[key].mod) or "shift"
    for i, m in ipairs({ "shift", "ctrl", "alt" }) do
        local b = UI.Button(content, m:sub(1, 1):upper() .. m:sub(2), 62, 22, function()
            ns.db.char[key].mod = m
            ns.WarriorBar.Refresh()
            UI.Render()
        end)
        b:SetPoint("TOPLEFT", content, "TOPLEFT", 236 + (i - 1) * 68, y)
        b:SetActive(cur == m)
        table.insert(content.children, b)
    end
    return y - 28
end

local function renderHome()
    local spec = ns.DB.ActiveSpec() or "Not picked"
    local st = ns.Warrior.StanceInfo()
    local rage = ns.Auras.Rage()
    local y = -14
    _, y = addLine(UI.Hex(UI.Accent()) .. "Gruff's Addon|r — Warrior Companion (WoW Forever)", y, 16)
    _, y = addLine("Spec: " .. spec .. "  ·  Profile: " .. ns.DB.ActiveId() .. "  ·  Stance: " .. st.name .. "  ·  Rage: " .. (rage ~= nil and tostring(rage) or "hidden"), y, 12, UI.C.dim)

    y = addSectionHeader("Needs attention", y)
    local rems = ns.Reminders.Check()
    if #rems == 0 then
        _, y = addLine(UI.Hex(UI.C.good) .. "All good — no urgent reminders right now.|r", y, 12)
    else
        for _, r in ipairs(rems) do
            local col = r.level == "warn" and UI.C.warn or UI.C.info
            _, y = addLine("• " .. UI.Hex(col) .. r.text .. "|r", y, 12)
        end
    end

    y = addSectionHeader("Quick pick spec", y)
    _, y = addLine("Recommended: Arms for leveling, dual spec Arms (A) + Protection (B) at level 40.", y, 11, UI.C.dim)
    for i, sp in ipairs(ns.SPEC_ORDER) do
        local b = UI.Button(content, sp, 110, 26, function()
            ns.DB.SetSpec(sp)
            UI.Render()
        end)
        b:SetPoint("TOPLEFT", content, "TOPLEFT", 16 + (i - 1) * 118, y - 2)
        b:SetActive(ns.DB.ActiveSpec() == sp)
        table.insert(content.children, b)
    end
    y = y - 38

    y = addSectionHeader("About WoW Forever limits", y)
    _, y = addLine("WoW Forever blocks the combat log for addons and hides some combat values as secret values. Reactive alerts (Overpower, Revenge, Execute, Victory Rush) use spell usability and readable target health only. One press = one cast.", y, 11, UI.C.dim)
    return y
end

local function renderRotation()
    local spec = ns.DB.ActiveSpec() or "Arms"
    local prof = ns.DB.Profile()
    local ctx = (prof and prof.pvp) and "pvp" or (prof and prof.rotationContext) or "solo"
    local y = -14
    _, y = addLine(spec .. " Priority (" .. ctx .. ")", y, 15, UI.Accent())
    for i, c in ipairs(ns.Rotation.CONTEXTS) do
        local b = UI.Button(content, c:sub(1, 1):upper() .. c:sub(2), 82, 24, function()
            if prof then
                if c == "pvp" then prof.pvp = true else prof.pvp = false prof.rotationContext = c end
                UI.Render()
            end
        end)
        b:SetPoint("TOPLEFT", content, "TOPLEFT", 16 + (i - 1) * 88, y - 2)
        b:SetActive(ctx == c)
        table.insert(content.children, b)
    end
    y = y - 34
    for i, step in ipairs(ns.Rotation.Steps(spec, ctx)) do
        _, y = addLine(i .. ". " .. step, y, 12)
    end

    y = addSectionHeader("Popular Stance-Dance Macros", y)
    for _, m in ipairs(ns.Warrior.MACROS) do
        _, y = addLine(UI.Hex(UI.C.info) .. m.title .. "|r — " .. m.note, y, 11)
        local code = m.code:gsub("\n", "  /  ")
        _, y = addLine(code, y + 2, 10, UI.C.dim, 28, CONTENT_W - 44)
    end

    y = addSectionHeader("Key Cooldowns", y)
    for _, cd in ipairs(ns.Warrior.COOLDOWNS) do
        _, y = addLine("• " .. UI.Hex(UI.C.text) .. cd.name .. "|r (" .. cd.role .. ", " .. cd.cd .. "): " .. cd.note, y, 11, UI.C.dim)
    end
    return y
end

local function renderGear()
    local y = -14
    _, y = addLine("Warrior Stat Priorities & Weapon Guide", y, 15, UI.Accent())
    for _, sp in ipairs(ns.SPEC_ORDER) do
        local s = ns.Specs[sp]
        y = addSectionHeader(sp .. " — " .. s.role, y)
        _, y = addLine(s.statPriority, y, 12)
        _, y = addLine(s.blurb, y, 11, UI.C.dim)
    end

    y = addSectionHeader("Weapon Stones (Consumables Bar)", y)
    _, y = addLine("• Swords, Axes, Daggers, Polearms, Fists → Sharpening Stones (Rough → Elemental).", y, 12)
    _, y = addLine("• Maces & Staves → Weightstones (Rough → Dense).", y, 12)
    _, y = addLine("• Left-click the Stone button applies to Main Hand (slot 16); right-click applies to Off Hand (slot 17).", y, 12, UI.C.dim)
    return y
end

local function renderLeveling()
    local lvl = UnitLevel and UnitLevel("player") or 1
    local y = -14
    _, y = addLine("Warrior Leveling Milestones (Current level: " .. lvl .. ")", y, 15, UI.Accent())
    for _, m in ipairs(ns.Warrior.MILESTONES) do
        local done = lvl >= m.level
        local tag = done and (UI.Hex(UI.C.good) .. "[Done] ") or (UI.Hex(UI.C.info) .. "[Lv " .. m.level .. "] ")
        _, y = addLine(tag .. m.title .. "|r — " .. m.note, y, 12)
    end
    return y
end

local function renderReminders()
    local y = -14
    _, y = addLine("Active Reminders", y, 15, UI.Accent())
    local rems = ns.Reminders.Check()
    if #rems == 0 then
        _, y = addLine(UI.Hex(UI.C.good) .. "Nothing flagged right now.|r", y, 12)
    else
        for _, r in ipairs(rems) do
            local col = r.level == "warn" and UI.C.warn or UI.C.info
            _, y = addLine("• " .. UI.Hex(col) .. r.text .. "|r", y, 12)
        end
    end
    return y
end

local function renderTwoColChecks(items, y)
    local colW = 270
    for i, c in ipairs(items) do
        local col = ((i - 1) % 2)
        local x = 16 + col * colW
        addCheckbox(c[1], x, y, c[2], c[3], colW - 34)
        if col == 1 or i == #items then y = y - 24 end
    end
    return y
end

local function renderOptions()
    local y = -14
    _, y = addLine("Settings", y, 16, UI.Accent())
    _, y = addLine("All changes save automatically. Bars and secure buttons update out of combat.", y, 11, UI.C.dim)

    y = addSectionHeader("General", y)
    y = renderTwoColChecks({
        { "Auto-switch profile on Dual Spec", function() return ns.db.char.autoSwitch end, function(v) ns.db.char.autoSwitch = v end },
        { "Hide minimap button", function() return ns.db.global.minimap.hide end, function(v) ns.db.global.minimap.hide = v UI.MinimapButton() end },
        { "Debug logging", function() return ns.db.global.debug end, function(v) ns.db.global.debug = v end },
    }, y)

    y = addSectionHeader("Warrior Bar", y)
    y = renderTwoColChecks({
        { "Battle Shout button (live status)", function() return ns.db.char.shout.enabled end, function(v) ns.db.char.shout.enabled = v ns.WarriorBar.Refresh() end },
        { "Smart Strike / Dance button", function() return ns.db.char.strike.enabled end, function(v) ns.db.char.strike.enabled = v ns.WarriorBar.Refresh() end },
        { "Interrupt / Defensive button", function() return ns.db.char.interrupt.enabled end, function(v) ns.db.char.interrupt.enabled = v ns.WarriorBar.Refresh() end },
        { "Stance & Rage hint", function() return ns.db.char.stanceHint.enabled end, function(v) ns.db.char.stanceHint.enabled = v ns.WarriorBar.Refresh() end },
        { "Stoneform hint (Dwarf)", function() return ns.db.char.stoneformHint.enabled end, function(v) ns.db.char.stoneformHint.enabled = v ns.WarriorBar.Refresh() end },
        { "Lock Warrior Bar position", function() return ns.db.char.warriorBar.locked end, function(v) ns.db.char.warriorBar.locked = v end },
    }, y)
    y = y - 4
    y = addModRow("Strike modifier (Execute):", "strike", y)
    y = addModRow("Interrupt modifier (Block/Taunt):", "interrupt", y)
    _, y = addLine("Tip: bind keys with /gruff shout <key>, /gruff strike <key>, or /gruff interrupt <key>. Super/Meta combos are refused.", y, 10, UI.C.dim)

    y = addSectionHeader("Rage & Procs HUD", y)
    y = renderTwoColChecks({
        { "Enable HUD", function() return ns.db.char.hud.enabled end, function(v) ns.db.char.hud.enabled = v ns.Hud.Refresh() end },
        { "Lock HUD position", function() return ns.db.char.hud.locked end, function(v) ns.db.char.hud.locked = v end },
        { "Show in combat only", function() return ns.db.char.hud.showInCombatOnly end, function(v) ns.db.char.hud.showInCombatOnly = v ns.Hud.Refresh() end },
        { "Show Reactive Procs", function() return ns.db.char.hud.showProcs end, function(v) ns.db.char.hud.showProcs = v end },
        { "Show Next-Step hint", function() return ns.db.char.hud.showNextStep end, function(v) ns.db.char.hud.showNextStep = v end },
    }, y)

    y = addSectionHeader("Consumables Bar", y)
    y = renderTwoColChecks({
        { "Enable Consumables Bar", function() return ns.db.char.consumables.enabled end, function(v) ns.ConsumablesBar.SetEnabled(v) end },
        { "Lock position", function() return ns.db.char.consumables.locked end, function(v) ns.db.char.consumables.locked = v end },
        { "Vertical layout", function() return ns.db.char.consumables.vertical end, function(v) ns.db.char.consumables.vertical = v ns.ConsumablesBar.Refresh() end },
        { "Keep empty slots visible", function() return ns.db.char.consumables.keepEmpty end, function(v) ns.db.char.consumables.keepEmpty = v ns.ConsumablesBar.Refresh() end },
        { "Use smallest stack first", function() return ns.db.char.consumables.smallFirst end, function(v) ns.db.char.consumables.smallFirst = v ns.ConsumablesBar.Refresh() end },
    }, y)
    _, y = addLine("Buttons shown on the Consumables Bar:", y - 2, 11, UI.C.dim)
    local kindChecks = {}
    for _, k in ipairs(ns.Consumables.KINDS) do
        local kind = k
        table.insert(kindChecks, {
            ns.Consumables.LABELS[kind],
            function() return ns.db.char.consumables.show[kind] end,
            function(v) ns.db.char.consumables.show[kind] = v ns.ConsumablesBar.Refresh() end,
        })
    end
    y = renderTwoColChecks(kindChecks, y)

    y = addSectionHeader("Reset Positions", y)
    local r1 = UI.Button(content, "Reset Warrior Bar", 150, 26, function() ns.WarriorBar.ResetPosition() ns.Print("Warrior bar reset.") end)
    r1:SetPoint("TOPLEFT", content, "TOPLEFT", 16, y)
    local r2 = UI.Button(content, "Reset HUD", 120, 26, function() ns.Hud.ResetPosition() ns.Print("HUD reset.") end)
    r2:SetPoint("TOPLEFT", content, "TOPLEFT", 174, y)
    local r3 = UI.Button(content, "Reset Consumables", 150, 26, function() ns.ConsumablesBar.ResetPosition() ns.Print("Consumables bar reset.") end)
    r3:SetPoint("TOPLEFT", content, "TOPLEFT", 302, y)
    table.insert(content.children, r1)
    table.insert(content.children, r2)
    table.insert(content.children, r3)
    return y - 38
end

local RENDERERS = {
    home = renderHome,
    rotation = renderRotation,
    gear = renderGear,
    leveling = renderLeveling,
    reminders = renderReminders,
    options = renderOptions,
}

function UI.BuildWindow()
    if win then return win end
    win = CreateFrame("Frame", "GruffsAddonWindow", UIParent, "BackdropTemplate")
    win:SetSize(640, 520)
    win:SetPoint("CENTER")
    win:SetClampedToScreen(true)
    win:SetMovable(true)
    win:EnableMouse(true)
    win:RegisterForDrag("LeftButton")
    win:SetScript("OnDragStart", function(self) self:StartMoving() end)
    win:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)
    UI.Backdrop(win, UI.C.bg, UI.C.border)
    win:Hide()

    if UISpecialFrames then
        local found = false
        for _, n in ipairs(UISpecialFrames) do if n == "GruffsAddonWindow" then found = true break end end
        if not found then table.insert(UISpecialFrames, "GruffsAddonWindow") end
    end

    local title = UI.Text(win, 15, UI.C.text)
    title:SetPoint("TOPLEFT", win, "TOPLEFT", 14, -12)
    title:SetText(ns.TITLE .. "  " .. UI.Hex(UI.C.dim) .. "v" .. ns.VERSION .. "|r")

    local close = UI.Button(win, "X", 26, 22, function() win:Hide() end)
    close:SetPoint("TOPRIGHT", win, "TOPRIGHT", -10, -10)
    close.tip = "Close window (Esc)."

    profBtn = UI.Button(win, "Profile A", 84, 22, function()
        local nxt = (ns.DB.ActiveId() == "A") and "B" or "A"
        ns.DB.SwitchProfile(nxt)
        UI.Render()
    end)
    profBtn:SetPoint("RIGHT", close, "LEFT", -6, 0)
    profBtn.tip = "Switch between Dual Spec profiles A and B."

    specPill = UI.Button(win, "Pick spec", 98, 22, function()
        local cur = ns.DB.ActiveSpec()
        local idx = 1
        for i, s in ipairs(ns.SPEC_ORDER) do if s == cur then idx = (i % #ns.SPEC_ORDER) + 1 end end
        ns.DB.SetSpec(ns.SPEC_ORDER[idx])
        UI.Render()
    end)
    specPill:SetPoint("RIGHT", profBtn, "LEFT", -6, 0)
    specPill.tip = "Click to cycle spec: Arms, Fury, Protection."

    for i, t in ipairs(TABS) do
        local b = UI.Button(win, t.label, 98, 26, function()
            activeTab = t.key
            ns.db.char.window.tab = t.key
            UI.Render()
        end)
        b:SetPoint("TOPLEFT", win, "TOPLEFT", 12 + (i - 1) * 103, -40)
        tabButtons[t.key] = b
    end

    local panel = CreateFrame("Frame", nil, win, "BackdropTemplate")
    panel:SetPoint("TOPLEFT", win, "TOPLEFT", 12, -72)
    panel:SetPoint("BOTTOMRIGHT", win, "BOTTOMRIGHT", -12, 12)
    UI.Backdrop(panel, UI.C.card, UI.C.softBorder)

    scroll = CreateFrame("ScrollFrame", "GruffsAddonScrollFrame", panel, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", panel, "TOPLEFT", 2, -2)
    scroll:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", -24, 2)

    content = CreateFrame("Frame", nil, scroll)
    content:SetSize(CONTENT_W, 420)
    if scroll.SetScrollChild then scroll:SetScrollChild(content) end
    content.children = {}

    return win
end

function UI.Render()
    if not win then return end
    clearContent()
    local spec = ns.DB.ActiveSpec()
    specPill.label:SetText(spec or "Pick spec")
    specPill:SetActive(spec ~= nil)
    profBtn.label:SetText("Profile " .. ns.DB.ActiveId())
    for k, b in pairs(tabButtons) do b:SetActive(k == activeTab) end
    local fn = RENDERERS[activeTab] or renderHome
    local bottomY = fn() or -420
    local h = math.max(420, math.abs(bottomY) + 20)
    if content.SetHeight then content:SetHeight(h) end
    UI.UpdateMinimap()
end

function UI.Open(tab)
    UI.BuildWindow()
    if tab and RENDERERS[tab] then activeTab = tab ns.db.char.window.tab = tab end
    win:Show()
    UI.Render()
end

function UI.Toggle()
    UI.BuildWindow()
    if win:IsShown() then win:Hide() else UI.Open(ns.db.char.window.tab or "home") end
end

ns.On("SPEC_CHANGED", function() if win and win:IsShown() then UI.Render() end end)
