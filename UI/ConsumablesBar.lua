-- Standard consumables bar (Warrior edition): compact, collapsible, movable.
--   Food · Buff Food · Healing Potion · Rage Potion · Healthstone · Bandage · Elixir · Sharpening/Weightstone
--   Stone button: left-click applies to main hand (slot 16), right-click off hand (slot 17).
--
-- Secure "/use <bag> <slot>" buttons: one press = one use.
-- What each button uses and layout only change out of combat; counts update in combat.
local _, ns = ...
local UI = ns.UI

local CB = {}
ns.ConsumablesBar = CB
CB.SIZE, CB.GAP = 34, 4
CB.NAME = "GruffsConsumablesBar"

local frame, toggle
local buttons = {}
local picks = {}
local pending

local function cfg() return ns.db.char.consumables end

function CB.Actions(kind, entry)
    if not entry then return nil end
    if kind == "stone" then
        return {
            macrotext1 = ns.Consumables.StoneMacro(entry.mh, 16),
            macrotext2 = ns.Consumables.StoneMacro(entry.oh, 17),
        }
    end
    local line = ns.Consumables.UseLine(entry)
    return { macrotext1 = line, macrotext2 = line }
end

local function itemIcon(e, fallback)
    local icon = e and C_Item and C_Item.GetItemIconByID and C_Item.GetItemIconByID(e.itemID)
    return icon or fallback
end

local function tooltip(b)
    local kind = b.kind
    GameTooltip:SetOwner(b, "ANCHOR_TOP")
    local p = picks[kind]
    if kind == "stone" then
        GameTooltip:SetText(ns.Consumables.LABELS[kind], 1, 0.82, 0)
        if p and (p.mh or p.oh) then
            GameTooltip:AddDoubleLine("Left-click (MH):", p.mh and (p.mh.name or ("Item " .. p.mh.itemID)) or "none fits", 0.7, 0.85, 1, 1, 1, 1)
            GameTooltip:AddDoubleLine("Right-click (OH):", p.oh and (p.oh.name or ("Item " .. p.oh.itemID)) or "none fits", 0.7, 0.85, 1, 1, 1, 1)
        else
            GameTooltip:AddLine("No matching sharpening stone or weightstone in your bags.", 0.7, 0.7, 0.7, true)
        end
    elseif p and p.link then
        GameTooltip:SetHyperlink(p.link)
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine("Click to use this stack.", 0.6, 0.6, 0.6, true)
    else
        GameTooltip:SetText(ns.Consumables.LABELS[kind], 1, 0.82, 0)
        GameTooltip:AddLine("None in your bags.", 0.7, 0.7, 0.7)
    end
    if InCombatLockdown() then
        GameTooltip:AddLine("In combat the button keeps its item until combat ends.", 1, 0.5, 0.3, true)
    end
    GameTooltip:Show()
end

local function makeButton(kind)
    local b = CreateFrame("Button", CB.NAME .. "_" .. kind, frame, "SecureActionButtonTemplate, BackdropTemplate")
    b:SetSize(CB.SIZE, CB.SIZE)
    UI.Backdrop(b, { 0, 0, 0, 0.7 }, UI.C.border)
    b.icon = b:CreateTexture(nil, "ARTWORK")
    b.icon:SetPoint("TOPLEFT", 1, -1)
    b.icon:SetPoint("BOTTOMRIGHT", -1, 1)
    b.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    b.icon:SetTexture(ns.Consumables.ICONS[kind])
    b:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
    b.count = UI.Text(b, 11)
    UI.Font(b.count, 11, "OUTLINE")
    b.count:SetPoint("BOTTOMRIGHT", -2, 2)
    b.count:SetJustifyH("RIGHT")
    b.cd = CreateFrame("Cooldown", nil, b, "CooldownFrameTemplate")
    b.cd:SetAllPoints()
    b:RegisterForClicks("AnyUp", "AnyDown")
    b:SetAttribute("useOnKeyDown", false)
    b.kind = kind
    b:SetScript("OnEnter", tooltip)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    b:HookScript("PostClick", function(_, _, down) if not down then ns.Consumables.QueueScan() end end)
    return b
end

function CB.Build()
    if frame then return frame end
    frame = CreateFrame("Frame", CB.NAME, UIParent, "BackdropTemplate")
    frame:SetClampedToScreen(true)
    frame:SetMovable(true)
    frame:EnableMouse(true)
    frame:RegisterForDrag("LeftButton")
    UI.Backdrop(frame, { 0.05, 0.05, 0.08, 0.85 }, UI.C.softBorder)
    local function startDrag()
        if not InCombatLockdown() and not cfg().locked then frame:StartMoving() end
    end
    local function stopDrag()
        frame:StopMovingOrSizing()
        local point, _, rel, x, y = frame:GetPoint()
        cfg().point = { point, rel, x, y }
    end
    frame:SetScript("OnDragStart", startDrag)
    frame:SetScript("OnDragStop", stopDrag)
    for _, kind in ipairs(ns.Consumables.KINDS) do buttons[kind] = makeButton(kind) end
    toggle = CreateFrame("Button", nil, frame, "BackdropTemplate")
    UI.Backdrop(toggle, { 0.15, 0.15, 0.2, 0.9 }, { 0, 0, 0, 0 })
    toggle.text = UI.Text(toggle, 11, UI.C.dim)
    toggle.text:SetPoint("CENTER")
    toggle:RegisterForDrag("LeftButton")
    toggle:SetScript("OnDragStart", startDrag)
    toggle:SetScript("OnDragStop", stopDrag)
    toggle:SetScript("OnClick", function()
        if InCombatLockdown() then ns.Print("The consumables bar can't change in combat.") return end
        cfg().collapsed = not cfg().collapsed
        CB.Refresh()
    end)
    toggle:SetScript("OnEnter", function(s)
        GameTooltip:SetOwner(s, "ANCHOR_TOP")
        GameTooltip:SetText("Consumables bar", 1, 0.82, 0)
        GameTooltip:AddLine((cfg().collapsed and "Click to expand." or "Click to collapse."), 1, 1, 1)
        GameTooltip:AddLine(cfg().locked and "Locked. Unlock in /gruff > Options to drag." or "Drag this tab to move.", 0.7, 0.7, 0.7, true)
        GameTooltip:Show()
    end)
    toggle:SetScript("OnLeave", function() GameTooltip:Hide() end)
    CB.Place()
    frame:Hide()
    return frame
end

function CB.Place()
    if not frame then return end
    frame:ClearAllPoints()
    local p = cfg().point
    if p then frame:SetPoint(p[1], UIParent, p[2], p[3], p[4]) else frame:SetPoint("CENTER", UIParent, "CENTER", 0, -275) end
end

function CB.ResetPosition()
    cfg().point = nil
    CB.Place()
end

function CB.Visible()
    local c, out = cfg(), {}
    if c.collapsed then return out end
    for _, kind in ipairs(ns.Consumables.KINDS) do
        if c.show[kind] then
            local entry = ns.Consumables.BestFor(kind)
            if entry or c.keepEmpty then table.insert(out, { kind = kind, entry = entry }) end
        end
    end
    return out
end

function CB.Update()
    if not frame or not frame:IsShown() then return end
    for kind, b in pairs(buttons) do
        local p = picks[kind]
        local e = (kind == "stone") and (p and p.entry) or p
        if e then
            local n = (kind == "stone") and ns.Consumables.Count("stone") or ns.Consumables.ItemCount(e.itemID)
            b.count:SetText(n > 1 and tostring(n) or (n == 1 and "" or (UI.Hex(UI.C.bad) .. "0|r")))
            if C_Container and C_Container.GetContainerItemCooldown and b.cd and b.cd.SetCooldown then
                local ok, start, dur, enable = pcall(C_Container.GetContainerItemCooldown, e.bag, e.slot)
                if ok and type(start) == "number" and not ns.Auras.IsSecret(start) and enable ~= 0 then
                    b.cd:SetCooldown(start, dur or 0)
                end
            end
        else
            b.count:SetText("")
        end
    end
end

local function arm(b, suffix, text)
    b:SetAttribute("type" .. suffix, text and "macro" or nil)
    b:SetAttribute("macrotext" .. suffix, text)
end

function CB.Refresh()
    if not ns.db then return end
    if InCombatLockdown() then pending = true CB.Update() return end
    pending = false
    local c = cfg()
    if not c.enabled then
        if frame then frame:Hide() end
        return
    end
    CB.Build()
    frame:SetScale(math.max(0.6, math.min(2, c.scale or 1)))
    local list = CB.Visible()
    for _, b in pairs(buttons) do b:Hide() end
    picks = {}
    -- Hide completely when empty and not collapsed (avoid an orphaned "-" stub).
    if #list == 0 and not c.collapsed then
        frame:Hide()
        return list
    end
    local step = CB.SIZE + CB.GAP
    local cells = {}
    for _, v in ipairs(list) do
        local b = buttons[v.kind]
        picks[v.kind] = v.entry
        local act = CB.Actions(v.kind, v.entry)
        if v.kind == "stone" then
            arm(b, "", nil)
            arm(b, "1", act and act.macrotext1 or nil)
            arm(b, "2", act and act.macrotext2 or nil)
            b.icon:SetTexture(itemIcon(v.entry and v.entry.entry, ns.Consumables.ICONS.stone))
        else
            arm(b, "", act and act.macrotext1 or nil)
            arm(b, "1", nil)
            arm(b, "2", nil)
            b.icon:SetTexture(itemIcon(v.entry, ns.Consumables.ICONS[v.kind]))
        end
        b.icon:SetDesaturated(v.entry == nil)
        table.insert(cells, b)
    end
    for i, b in ipairs(cells) do
        b:ClearAllPoints()
        if c.vertical then b:SetPoint("TOPLEFT", frame, "TOPLEFT", 4, -4 - (i - 1) * step)
        else b:SetPoint("TOPLEFT", frame, "TOPLEFT", 4 + (i - 1) * step, -4) end
        b:Show()
    end
    local n = #cells
    toggle:ClearAllPoints()
    toggle.text:SetText(c.collapsed and "+" or "-")
    if c.vertical then
        toggle:SetSize(CB.SIZE, 12)
        toggle:SetPoint("TOPLEFT", frame, "TOPLEFT", 4, -4 - n * step)
        frame:SetSize(CB.SIZE + 8, n * step + 12 + 8)
    else
        toggle:SetSize(12, CB.SIZE)
        toggle:SetPoint("TOPLEFT", frame, "TOPLEFT", 4 + n * step, -4)
        frame:SetSize(n * step + 12 + 8, CB.SIZE + 8)
    end
    frame:Show()
    CB.Update()
    return list
end

function CB.SetEnabled(on)
    if InCombatLockdown() then ns.Print("The consumables bar can only be turned on or off out of combat.") return false end
    cfg().enabled = on and true or false
    if on then ns.Consumables.Scan() end
    CB.Refresh()
    return true
end

function CB.Frame() return frame end
function CB.Pick(kind) return picks[kind] end

ns.On("CONSUMABLES_SCANNED", function() if ns.db and cfg().enabled then CB.Refresh() end end)
ns.On("WOW_PLAYER_REGEN_ENABLED", function() if pending and cfg().enabled then CB.Refresh() end end)
