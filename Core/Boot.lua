-- Event frame, login init, and slash commands (/gruff, /warrior).
local _, ns = ...

local f = CreateFrame("Frame")
local EVENTS = {
    "ADDON_LOADED",
    "PLAYER_LOGIN",
    "PLAYER_ENTERING_WORLD",
    "PLAYER_REGEN_ENABLED",
    "PLAYER_REGEN_DISABLED",
    "UNIT_POWER_UPDATE",
    "UNIT_AURA",
    "UPDATE_SHAPESHIFT_FORM",
    "PLAYER_TARGET_CHANGED",
    "BAG_UPDATE_DELAYED",
    "UNIT_INVENTORY_CHANGED",
    "PLAYER_LEVEL_UP",
}
for _, e in ipairs(EVENTS) do pcall(f.RegisterEvent, f, e) end

f:SetScript("OnEvent", function(_, event, arg1, arg2)
    if event == "ADDON_LOADED" and arg1 == ns.ADDON then
        if ns.disabled then
            ns.Print("Disabled — this addon is for WoW Forever only.")
            return
        end
        GruffsAddonDB = GruffsAddonDB or {}
        GruffsAddonCharDB = GruffsAddonCharDB or {}
        ns.DB.Init(GruffsAddonDB, GruffsAddonCharDB)
        ns.DualSpec.Register(f)
        return
    end
    if ns.disabled or not ns.db then return end

    if event == "PLAYER_LOGIN" or event == "PLAYER_ENTERING_WORLD" then
        ns.Consumables.Scan()
        ns.WarriorBar.Refresh()
        ns.ConsumablesBar.Refresh()
        ns.Hud.Refresh()
        ns.UI.MinimapButton()
        ns.UI.RegisterSettings()
        if event == "PLAYER_LOGIN" then
            ns.Print("Loaded v" .. ns.VERSION .. ". Type /gruff (or /warrior).")
        end
    elseif event == "BAG_UPDATE_DELAYED" or event == "UNIT_INVENTORY_CHANGED" then
        if event == "UNIT_INVENTORY_CHANGED" and arg1 ~= "player" then return end
        ns.Consumables.QueueScan()
    elseif event == "PLAYER_REGEN_ENABLED" then
        ns.Fire("WOW_PLAYER_REGEN_ENABLED")
    elseif event == "PLAYER_REGEN_DISABLED" then
        ns.Fire("WOW_PLAYER_REGEN_DISABLED")
    elseif event == "ACTIVE_TALENT_GROUP_CHANGED" then
        ns.Fire("WOW_ACTIVE_TALENT_GROUP_CHANGED", arg1, arg2)
    elseif event == "UNIT_POWER_UPDATE" and arg1 == "player" then
        ns.WarriorBar.Update()
    elseif event == "UNIT_AURA" and (arg1 == "player" or arg1 == "target") then
        ns.WarriorBar.Update()
    elseif event == "UPDATE_SHAPESHIFT_FORM" or event == "PLAYER_TARGET_CHANGED" then
        ns.WarriorBar.Update()
    elseif event == "PLAYER_LEVEL_UP" then
        ns.Consumables.QueueScan()
        ns.WarriorBar.Refresh()
    end
end)

local function handleSlash(msg)
    if ns.disabled then
        ns.Print("Disabled — this addon is for WoW Forever only.")
        return
    end
    local raw = tostring(msg or ""):match("^%s*(.-)%s*$")
    local cmd, rest = raw:match("^(%S+)%s*(.*)$")
    cmd = cmd and cmd:lower() or ""
    rest = rest and rest:match("^%s*(.-)%s*$") or ""

    if cmd == "" then
        ns.UI.Toggle()
    elseif cmd == "spec" then
        local map = { arms = "Arms", fury = "Fury", prot = "Protection", protection = "Protection" }
        local sp = map[rest:lower()]
        if sp then
            ns.DB.SetSpec(sp)
            ns.Print("Spec set to " .. sp .. " (profile " .. ns.DB.ActiveId() .. ").")
        else
            ns.Print("Usage: /gruff spec arms|fury|prot")
        end
    elseif cmd == "profile" then
        local p = rest:upper()
        if p == "A" or p == "B" then
            ns.DB.SwitchProfile(p)
            ns.Print("Switched to profile " .. p .. " (" .. (ns.DB.ActiveSpec() or "no spec") .. ").")
        else
            local nxt = (ns.DB.ActiveId() == "A") and "B" or "A"
            ns.DB.SwitchProfile(nxt)
            ns.Print("Switched to profile " .. nxt .. " (" .. (ns.DB.ActiveSpec() or "no spec") .. ").")
        end
    elseif cmd == "rotation" or cmd == "macros" then
        ns.UI.Open("rotation")
    elseif cmd == "gear" then
        ns.UI.Open("gear")
    elseif cmd == "leveling" then
        ns.UI.Open("leveling")
    elseif cmd == "reminders" or cmd == "remind" then
        ns.UI.Open("reminders")
    elseif cmd == "options" or cmd == "settings" then
        ns.UI.Open("options")
    elseif cmd == "bar" then
        ns.WarriorBar.ResetPosition()
        ns.Print("Warrior bar reset to default position.")
    elseif cmd == "hud" then
        ns.db.char.hud.enabled = not ns.db.char.hud.enabled
        ns.Hud.Refresh()
        ns.Print("HUD " .. (ns.db.char.hud.enabled and "shown" or "hidden") .. ".")
    elseif cmd == "reset-hud" then
        ns.Hud.ResetPosition()
        ns.Print("HUD reset to default position.")
    elseif cmd == "shout" or cmd == "strike" or cmd == "interrupt" then
        if rest == "" then
            ns.db.char[cmd].enabled = not ns.db.char[cmd].enabled
            ns.WarriorBar.Refresh()
        elseif rest:lower() == "shift" or rest:lower() == "ctrl" or rest:lower() == "alt" then
            ns.db.char[cmd].mod = rest:lower()
            ns.WarriorBar.Refresh()
            ns.Print(cmd .. " modifier set to " .. rest:lower() .. ".")
        else
            ns.WarriorBar.SetKey(cmd, rest)
        end
    elseif cmd == "consumables" then
        if rest == "reset" then
            ns.ConsumablesBar.ResetPosition()
            ns.Print("Consumables bar reset.")
        elseif rest == "debug" then
            for _, line in ipairs(ns.Consumables.DebugLines()) do ns.Print(line) end
        else
            ns.ConsumablesBar.SetEnabled(not ns.Consumables.Enabled())
            ns.Print("Consumables bar " .. (ns.Consumables.Enabled() and "on" or "off") .. ".")
        end
    else
        ns.Print("Commands: /gruff · spec arms|fury|prot · profile [A|B] · rotation · gear · leveling · reminders · options · bar · hud · reset-hud · shout|strike|interrupt [key|shift|ctrl|alt] · consumables [reset|debug]")
    end
end

SLASH_GRUFFSADDON1 = "/gruff"
SLASH_GRUFFSADDON2 = "/warrior"
SlashCmdList.GRUFFSADDON = handleSlash
