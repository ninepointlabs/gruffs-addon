-- The Warrior bar: one small draggable strip with secure buttons (Smart Shout,
-- Smart Strike/Dance, Smart Interrupt/Def) and plain hint cells (Stance & Rage,
-- Shout status, optional Dwarf Stoneform).
--
-- Secure buttons only update attributes, layout, and show/hide out of combat.
-- Keybindings are override click bindings (unbound by default), refusing Super/Meta.
local _, ns = ...
local UI = ns.UI

local Bar = {}
ns.WarriorBar = Bar
Bar.CELL_W, Bar.CELL_H, Bar.HANDLE_H = 68, 76, 10

local holder
local cells = {}
local buttons = {}
local pending

local function isSuper(key)
    if not key then return false end
    local u = tostring(key):upper()
    return u:find("SUPER", 1, true) ~= nil or u:find("META", 1, true) ~= nil
        or u:find("LMETA", 1, true) ~= nil or u:find("RMETA", 1, true) ~= nil
end
Bar.IsForbiddenKey = isSuper

function Bar.SetKey(which, key)
    if InCombatLockdown() then
        ns.Print("Keybinds can only change out of combat.")
        return false
    end
    if key and isSuper(key) then
        ns.Print("Super/Meta keys are reserved by the desktop and refused.")
        return false
    end
    if not ns.db.char[which] then return false end
    ns.db.char[which].key = (key and key ~= "") and tostring(key):upper() or nil
    Bar.ApplyKeys()
    return true
end

function Bar.ApplyKeys()
    if not holder or InCombatLockdown() or not ClearOverrideBindings then return end
    ClearOverrideBindings(holder)
    if not SetOverrideBindingClick then return end
    for _, k in ipairs({ "shout", "strike", "interrupt" }) do
        local key = ns.db.char[k] and ns.db.char[k].key
        local btn = buttons[k]
        if key and btn and btn:GetName() then
            SetOverrideBindingClick(holder, true, key, btn:GetName(), "LeftButton")
        end
    end
end

local function makeCell(key, order)
    local cell = CreateFrame("Frame", nil, holder)
    cell:SetSize(Bar.CELL_W, Bar.CELL_H)
    cell.order, cell.key, cell.want = order, key, false
    cell:Hide()
    cells[key] = cell
    return cell
end

local function decorate(btn, cell, icon, label, isSecure)
    btn:SetSize(40, 40)
    btn:SetPoint("TOP", cell, "TOP", 0, 0)
    UI.Backdrop(btn, { 0, 0, 0, 0.78 }, UI.C.border)
    btn.icon = btn:CreateTexture(nil, "ARTWORK")
    btn.icon:SetPoint("TOPLEFT", 1, -1)
    btn.icon:SetPoint("BOTTOMRIGHT", -1, 1)
    btn.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    btn.icon:SetTexture(icon)
    if isSecure and btn.SetHighlightTexture then
        btn:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
    end
    btn.hk = UI.Text(btn, 10, { 1, 1, 1 })
    UI.Font(btn.hk, 10, "OUTLINE")
    btn.hk:SetPoint("TOPRIGHT", -2, -2)
    btn.line1 = UI.Text(cell, 10, UI.C.text)
    btn.line1:SetPoint("TOP", btn, "BOTTOM", 0, -3)
    btn.line1:SetJustifyH("CENTER")
    btn.line1:SetWordWrap(false)
    btn.line1:SetText(label)
    btn.line2 = UI.Text(cell, 9, UI.C.dim)
    btn.line2:SetPoint("TOP", btn.line1, "BOTTOM", 0, -1)
    btn.line2:SetJustifyH("CENTER")
    btn.line2:SetWordWrap(false)
end

local function cap(s)
    s = tostring(s or "shift")
    return s:sub(1, 1):upper() .. s:sub(2)
end

local function strikeTip(spec, mod)
    mod = cap(mod)
    if spec == "Protection" then
        return "Revenge in Defensive Stance (else swap to Defensive).", mod .. ": Execute."
    elseif spec == "Fury" then
        return "Whirlwind in Berserker Stance (else swap to Berserker).", mod .. ": Execute."
    end
    return "Overpower in Battle Stance (else swap to Battle).", mod .. ": Execute."
end

local function interruptTip(spec, mod)
    mod = cap(mod)
    if spec == "Protection" then
        return "Pummel in Berserker Stance; Shield Bash otherwise.", mod .. ": Taunt."
    end
    return "Pummel in Berserker Stance; Shield Bash otherwise.", mod .. ": Shield Block."
end

function Bar.Build()
    if holder then return holder end
    holder = CreateFrame("Frame", "GruffsWarriorBar", UIParent)
    holder:SetSize(Bar.CELL_W, Bar.CELL_H + Bar.HANDLE_H + 4)
    holder:SetMovable(true)
    holder:SetClampedToScreen(true)
    holder.handle = CreateFrame("Frame", nil, holder, "BackdropTemplate")
    holder.handle:SetHeight(Bar.HANDLE_H)
    holder.handle:SetPoint("TOPLEFT", 8, 0)
    holder.handle:SetPoint("TOPRIGHT", -8, 0)
    UI.Backdrop(holder.handle, { 0.25, 0.20, 0.16, 0.9 }, UI.C.softBorder)
    holder.handle:EnableMouse(true)
    holder.handle:RegisterForDrag("LeftButton")
    holder.handle:SetScript("OnDragStart", function()
        if not InCombatLockdown() and not ns.db.char.warriorBar.locked then holder:StartMoving() end
    end)
    holder.handle:SetScript("OnDragStop", function()
        holder:StopMovingOrSizing()
        local point, _, rel, x, y = holder:GetPoint()
        ns.db.char.warriorBar.point = { point, rel, x, y }
    end)
    holder.handle:SetScript("OnEnter", function(s)
        GameTooltip:SetOwner(s, "ANCHOR_TOP")
        GameTooltip:SetText("Warrior Bar", 1, 0.82, 0)
        local locked = ns.db.char.warriorBar.locked
        GameTooltip:AddLine(locked and "Locked. Unlock in /gruff > Options to drag." or "Drag this handle to move (out of combat).", 0.8, 0.8, 0.8, true)
        GameTooltip:Show()
    end)
    holder.handle:SetScript("OnLeave", function() GameTooltip:Hide() end)

    -- Secure button 1: Battle Shout (combined cast + live status)
    local cShout = makeCell("shout", 1)
    local bShout = CreateFrame("Button", "GruffsWarriorBar_Shout", cShout, "SecureActionButtonTemplate, BackdropTemplate")
    decorate(bShout, cShout, "Interface\\Icons\\Ability_Warrior_BattleShout", "Shout", true)
    bShout:RegisterForClicks("AnyUp", "AnyDown")
    bShout:SetAttribute("useOnKeyDown", false)
    bShout:SetScript("OnEnter", function(s)
        local sh = ns.Warrior.ShoutStatus()
        local rage = ns.Auras.Rage()
        local st = ns.Warrior.ShoutButtonState(sh.any, rage, 10)
        GameTooltip:SetOwner(s, "ANCHOR_TOP")
        GameTooltip:SetText("Battle Shout", 1, 0.82, 0)
        GameTooltip:AddLine("Click: cast Battle Shout (10 rage).", 1, 1, 1)
        if st == "active" then
            GameTooltip:AddLine("Status: Active", 0.65, 0.65, 0.72)
        elseif st == "ready" then
            GameTooltip:AddLine("Status: Missing — ready to cast!", 0.30, 0.90, 0.50)
        elseif st == "lowrage" then
            GameTooltip:AddLine("Status: Missing — need 10 rage.", 0.65, 0.65, 0.72)
        else
            GameTooltip:AddLine("Status: hidden in combat.", 0.65, 0.65, 0.72)
        end
        GameTooltip:Show()
    end)
    bShout:SetScript("OnLeave", function() GameTooltip:Hide() end)
    buttons.shout = bShout

    -- Secure button 2: Smart Strike / Stance Dance
    local cStrike = makeCell("strike", 2)
    local bStrike = CreateFrame("Button", "GruffsWarriorBar_Strike", cStrike, "SecureActionButtonTemplate, BackdropTemplate")
    decorate(bStrike, cStrike, "Interface\\Icons\\Ability_MeleeDamage", "Strike", true)
    bStrike:RegisterForClicks("AnyUp", "AnyDown")
    bStrike:SetAttribute("useOnKeyDown", false)
    bStrike:SetScript("OnEnter", function(s)
        local l1, l2 = strikeTip(ns.DB.ActiveSpec(), ns.db.char.strike.mod)
        GameTooltip:SetOwner(s, "ANCHOR_TOP")
        GameTooltip:SetText("Smart Strike / Dance", 1, 0.82, 0)
        GameTooltip:AddLine(l1, 1, 1, 1, true)
        GameTooltip:AddLine(l2, 0.7, 0.85, 1, true)
        GameTooltip:AddLine("One press = one action.", 0.6, 0.6, 0.6)
        GameTooltip:Show()
    end)
    bStrike:SetScript("OnLeave", function() GameTooltip:Hide() end)
    buttons.strike = bStrike

    -- Secure button 3: Smart Interrupt / Defensive
    local cInt = makeCell("interrupt", 3)
    local bInt = CreateFrame("Button", "GruffsWarriorBar_Interrupt", cInt, "SecureActionButtonTemplate, BackdropTemplate")
    decorate(bInt, cInt, "Interface\\Icons\\INV_Gauntlets_04", "Int / Def", true)
    bInt:RegisterForClicks("AnyUp", "AnyDown")
    bInt:SetAttribute("useOnKeyDown", false)
    bInt:SetScript("OnEnter", function(s)
        local l1, l2 = interruptTip(ns.DB.ActiveSpec(), ns.db.char.interrupt.mod)
        GameTooltip:SetOwner(s, "ANCHOR_TOP")
        GameTooltip:SetText("Smart Interrupt / Def", 1, 0.82, 0)
        GameTooltip:AddLine(l1, 1, 1, 1, true)
        GameTooltip:AddLine(l2, 0.7, 0.85, 1, true)
        GameTooltip:AddLine("One press = one action.", 0.6, 0.6, 0.6)
        GameTooltip:Show()
    end)
    bInt:SetScript("OnLeave", function() GameTooltip:Hide() end)
    buttons.interrupt = bInt

    -- Plain hint cell 4: Stance & Rage (with dark scrim for crisp readability)
    local cStance = makeCell("stanceHint", 4)
    local fStance = CreateFrame("Frame", nil, cStance, "BackdropTemplate")
    decorate(fStance, cStance, "Interface\\Icons\\Ability_Warrior_OffensiveStance", "Stance", false)
    fStance.scrim = fStance:CreateTexture(nil, "OVERLAY")
    fStance.scrim:SetPoint("TOPLEFT", 1, -1)
    fStance.scrim:SetPoint("BOTTOMRIGHT", -1, 1)
    fStance.scrim:SetColorTexture(0, 0, 0, 0.52)
    fStance.val = UI.Text(fStance, 12, { 1, 1, 1 }, "OVERLAY")
    UI.Font(fStance.val, 12, "OUTLINE")
    fStance.val:SetPoint("CENTER")
    fStance.val:SetJustifyH("CENTER")
    fStance:EnableMouse(true)
    fStance:SetScript("OnEnter", function(s)
        local st = ns.Warrior.StanceInfo()
        GameTooltip:SetOwner(s, "ANCHOR_TOP")
        GameTooltip:SetText("Stance & Rage Hint", 1, 0.82, 0)
        GameTooltip:AddLine("Current stance: " .. st.name, 1, 1, 1)
        GameTooltip:AddLine("Warns (!) when rage exceeds 25 so you don't waste rage while stance dancing.", 0.7, 0.7, 0.7, true)
        GameTooltip:Show()
    end)
    fStance:SetScript("OnLeave", function() GameTooltip:Hide() end)
    buttons.stanceHint = fStance

    -- Plain hint cell 5: Dwarf Stoneform
    local cStone = makeCell("stoneformHint", 5)
    local fStone = CreateFrame("Frame", nil, cStone, "BackdropTemplate")
    decorate(fStone, cStone, "Interface\\Icons\\Spell_Shadow_UnholyStrength", "Stoneform", false)
    fStone:EnableMouse(true)
    fStone:SetScript("OnEnter", function(s)
        GameTooltip:SetOwner(s, "ANCHOR_TOP")
        GameTooltip:SetText("Stoneform (Dwarf)", 1, 0.82, 0)
        GameTooltip:AddLine("Lights up when a readable Poison, Disease, or Bleed debuff is on you.", 0.7, 0.7, 0.7, true)
        GameTooltip:Show()
    end)
    fStone:SetScript("OnLeave", function() GameTooltip:Hide() end)
    buttons.stoneformHint = fStone

    Bar.Place()
    holder:Hide()
    return holder
end

function Bar.Place()
    if not holder then return end
    holder:ClearAllPoints()
    local p = ns.db.char.warriorBar.point
    if p then holder:SetPoint(p[1], UIParent, p[2], p[3], p[4])
    else holder:SetPoint("CENTER", UIParent, "CENTER", 0, -185) end
end

function Bar.ResetPosition()
    ns.db.char.warriorBar.point = nil
    Bar.Place()
end

function Bar.IsDwarf()
    if not UnitRace then return false end
    local ok, _, race = pcall(UnitRace, "player")
    return ok and race == "Dwarf"
end

function Bar.Refresh()
    if not ns.db then return false end
    if InCombatLockdown() then pending = true Bar.Update() return false end
    pending = false
    Bar.Build()
    local spec = ns.DB.ActiveSpec() or "Arms"
    buttons.shout:SetAttribute("type", "macro")
    buttons.shout:SetAttribute("macrotext", ns.Warrior.ShoutMacro())
    buttons.strike:SetAttribute("type", "macro")
    buttons.strike:SetAttribute("macrotext", ns.Warrior.StrikeMacro(spec, ns.db.char.strike.mod))
    buttons.interrupt:SetAttribute("type", "macro")
    buttons.interrupt:SetAttribute("macrotext", ns.Warrior.InterruptMacro(spec, ns.db.char.interrupt.mod))

    cells.shout.want = ns.db.char.shout.enabled and true or false
    cells.strike.want = ns.db.char.strike.enabled and true or false
    cells.interrupt.want = ns.db.char.interrupt.enabled and true or false
    cells.stanceHint.want = ns.db.char.stanceHint.enabled and true or false
    cells.stoneformHint.want = (ns.db.char.stoneformHint.enabled and Bar.IsDwarf()) and true or false

    local list = {}
    for _, c in pairs(cells) do
        if c.want then table.insert(list, c) else c:Hide() end
    end
    table.sort(list, function(a, b) return a.order < b.order end)
    for i, c in ipairs(list) do
        c:ClearAllPoints()
        c:SetPoint("TOPLEFT", holder, "TOPLEFT", (i - 1) * Bar.CELL_W, -(Bar.HANDLE_H + 4))
        c:Show()
    end
    holder:SetWidth(math.max(1, #list) * Bar.CELL_W)
    holder:SetShown(#list > 0)
    Bar.ApplyKeys()
    Bar.Update()
    return true
end

function Bar.Update()
    if not holder or not holder:IsShown() then return end
    for _, k in ipairs({ "shout", "strike", "interrupt" }) do
        local b = buttons[k]
        if b and b.hk then b.hk:SetText(ns.db.char[k].key or "") end
    end
    local st = ns.Warrior.StanceInfo()
    local rage = ns.Auras.Rage()
    local fs = buttons.stanceHint
    if fs then
        fs.val:SetText(st.short)
        fs.val:SetTextColor(unpack(st.color))
        local warn = ns.Warrior.DanceWarning(rage, 25)
        if rage ~= nil then
            fs.line2:SetText((warn and UI.Hex(UI.C.warn) or "") .. rage .. " rage" .. (warn and "!|r" or ""))
        else
            fs.line2:SetText("hidden")
        end
    end
    local sh = ns.Warrior.ShoutStatus()
    local bs = buttons.shout
    if bs then
        local state = ns.Warrior.ShoutButtonState(sh.any, rage, 10)
        if state == "ready" then
            bs.icon:SetDesaturated(false)
            if bs.SetBackdropBorderColor then bs:SetBackdropBorderColor(0.25, 0.90, 0.45, 1) end
            bs.line2:SetText(UI.Hex(UI.C.good) .. "CAST!|r")
        elseif state == "lowrage" then
            bs.icon:SetDesaturated(true)
            if bs.SetBackdropBorderColor then bs:SetBackdropBorderColor(unpack(UI.C.border)) end
            bs.line2:SetText(UI.Hex(UI.C.dim) .. "Need rage|r")
        elseif state == "active" then
            bs.icon:SetDesaturated(true)
            if bs.SetBackdropBorderColor then bs:SetBackdropBorderColor(unpack(UI.C.softBorder)) end
            local left = ns.Auras.TimeLeft(sh.battle or sh.commanding)
            if left and left > 0 then
                local m, s = math.floor(left / 60), math.floor(left % 60)
                bs.line2:SetText(UI.Hex(UI.C.dim) .. (m > 0 and (m .. "m " .. s .. "s") or (s .. "s")) .. "|r")
            else
                bs.line2:SetText(UI.Hex(UI.C.dim) .. "Active|r")
            end
        else
            bs.icon:SetDesaturated(false)
            if bs.SetBackdropBorderColor then bs:SetBackdropBorderColor(unpack(UI.C.border)) end
            bs.line2:SetText("hidden")
        end
    end
    local sf = buttons.stoneformHint
    if sf and cells.stoneformHint.want then
        local types = ns.Auras.PlayerDebuffTypes()
        if types and (types.Poison or types.Disease or types.Bleed) then
            sf.line2:SetText(UI.Hex(UI.C.warn) .. "USE NOW|r")
            sf.icon:SetDesaturated(false)
        elseif types then
            sf.line2:SetText("clean")
            sf.icon:SetDesaturated(true)
        else
            sf.line2:SetText("hidden")
        end
    end
end

function Bar.Frame() return holder end

ns.On("SPEC_CHANGED", function() Bar.Refresh() end)
ns.On("WOW_PLAYER_REGEN_ENABLED", function() if pending then Bar.Refresh() end end)
