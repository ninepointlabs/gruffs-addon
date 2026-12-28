-- Movable Warrior HUD:
--   * Rage bar (0-100) with ability threshold ticks (Shout/OP/WW/MS)
--   * Reactive proc banner (OVERPOWER! / REVENGE! / EXECUTE! / VICTORY RUSH!)
--   * Spec-aware next-step hint
local _, ns = ...
local UI = ns.UI

local Hud = {}
ns.Hud = Hud

local frame, rageBar, rageText, procText, nextText

local function cfg() return ns.db.char.hud end

function Hud.Build()
    if frame then return frame end
    frame = CreateFrame("Frame", "GruffsWarriorHUD", UIParent, "BackdropTemplate")
    frame:SetSize(212, 58)
    frame:SetClampedToScreen(true)
    frame:SetMovable(true)
    frame:EnableMouse(true)
    frame:RegisterForDrag("LeftButton")
    UI.Backdrop(frame, { 0.05, 0.05, 0.08, 0.85 }, UI.C.softBorder)
    frame:SetScript("OnDragStart", function() if not cfg().locked then frame:StartMoving() end end)
    frame:SetScript("OnDragStop", function()
        frame:StopMovingOrSizing()
        local point, _, rel, x, y = frame:GetPoint()
        cfg().point = { point, rel, x, y }
    end)
    frame:SetScript("OnEnter", function(s)
        GameTooltip:SetOwner(s, "ANCHOR_TOP")
        GameTooltip:SetText("Warrior Rage & Procs HUD", 1, 0.82, 0)
        GameTooltip:AddLine("Ticks: 10 Shout/Rend/Demo · 15 OP/Exec/HS · 25 WW/Slam · 30 MS/BT", 0.9, 0.9, 0.9, true)
        GameTooltip:AddLine(cfg().locked and "Locked. Unlock in /gruff > Options to drag." or "Drag to move.", 0.6, 0.6, 0.6, true)
        GameTooltip:Show()
    end)
    frame:SetScript("OnLeave", function() GameTooltip:Hide() end)

    procText = UI.Text(frame, 12, UI.C.warn)
    UI.Font(procText, 12, "OUTLINE")
    procText:SetPoint("TOP", frame, "TOP", 0, -4)
    procText:SetJustifyH("CENTER")
    procText:SetText("")

    rageBar = CreateFrame("StatusBar", nil, frame)
    rageBar:SetSize(200, 16)
    rageBar:SetPoint("TOP", frame, "TOP", 0, -20)
    rageBar:SetStatusBarTexture(UI.WHITE)
    rageBar:SetMinMaxValues(0, 100)
    rageBar:SetValue(0)
    rageBar:SetStatusBarColor(0.84, 0.25, 0.22, 1)

    rageBar.bg = rageBar:CreateTexture(nil, "BACKGROUND")
    rageBar.bg:SetAllPoints()
    rageBar.bg:SetColorTexture(0.12, 0.06, 0.06, 0.9)

    for _, t in ipairs(ns.Warrior.RAGE_TICKS) do
        local tick = rageBar:CreateTexture(nil, "OVERLAY")
        tick:SetWidth(1)
        tick:SetPoint("TOP", rageBar, "LEFT", 200 * (t.rage / 100), 0)
        tick:SetPoint("BOTTOM", rageBar, "LEFT", 200 * (t.rage / 100), 0)
        tick:SetColorTexture(t.color[1], t.color[2], t.color[3], 0.85)
    end

    rageText = UI.Text(rageBar, 11, { 1, 1, 1 })
    UI.Font(rageText, 11, "OUTLINE")
    rageText:SetPoint("CENTER")
    rageText:SetText("0 / 100")

    nextText = UI.Text(frame, 10, UI.C.dim)
    nextText:SetPoint("BOTTOM", frame, "BOTTOM", 0, 5)
    nextText:SetJustifyH("CENTER")
    nextText:SetText("")

    frame:SetScript("OnUpdate", function(_, elapsed) Hud.OnUpdate(elapsed) end)
    Hud.Place()
    return frame
end

function Hud.Place()
    if not frame then return end
    frame:ClearAllPoints()
    local p = cfg().point
    if p then frame:SetPoint(p[1], UIParent, p[2], p[3], p[4])
    else frame:SetPoint("CENTER", UIParent, "CENTER", 0, -110) end
end

function Hud.ResetPosition()
    cfg().point = nil
    Hud.Place()
end

local accum = 0
function Hud.OnUpdate(elapsed)
    if not frame or not frame:IsShown() then return end
    accum = accum + (elapsed or 0)
    if accum < 0.05 then return end
    accum = 0

    local rage, maxRage = ns.Auras.Rage()
    if rage ~= nil and maxRage ~= nil then
        rageBar:SetMinMaxValues(0, maxRage)
        rageBar:SetValue(rage)
        rageText:SetText(rage .. " / " .. maxRage)
        if rage >= 60 then
            rageBar:SetStatusBarColor(1.0, 0.45, 0.20, 1)
        elseif rage >= 30 then
            rageBar:SetStatusBarColor(0.90, 0.28, 0.25, 1)
        else
            rageBar:SetStatusBarColor(0.70, 0.22, 0.20, 1)
        end
    else
        rageBar:SetValue(0)
        rageText:SetText("hidden")
    end

    if cfg().showProcs then
        local procs = ns.Warrior.Procs()
        if #procs > 0 then
            procText:SetText(procs[1].label)
            procText:SetTextColor(unpack(procs[1].color))
        else
            procText:SetText("")
        end
    else
        procText:SetText("")
    end

    if cfg().showNextStep then
        local nxt = ns.Rotation.NextStep()
        nextText:SetText(nxt.text)
        nextText:SetTextColor(unpack(nxt.color))
    else
        nextText:SetText("")
    end
end

function Hud.Refresh()
    if not ns.db then return end
    if not cfg().enabled then
        if frame then frame:Hide() end
        return
    end
    Hud.Build()
    frame:SetScale(math.max(0.6, math.min(2, cfg().scale or 1)))
    local show = not cfg().showInCombatOnly or (InCombatLockdown() and true or false)
    frame:SetShown(show)
end

function Hud.Frame() return frame end

ns.On("WOW_PLAYER_REGEN_DISABLED", function() Hud.Refresh() end)
ns.On("WOW_PLAYER_REGEN_ENABLED", function() Hud.Refresh() end)
