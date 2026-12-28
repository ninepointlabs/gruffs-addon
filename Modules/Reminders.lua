-- Warrior reminders for Home > Needs attention and /gruff remind.
local _, ns = ...

local Rem = {}
ns.Reminders = Rem

function Rem.Check()
    local out = {}
    local r = ns.db and ns.db.char.reminders
    if not r or not r.enabled then return out end

    if r.shout then
        local s = ns.Warrior.ShoutStatus()
        if s.any == false then
            table.insert(out, { key = "shout", level = "warn", text = "Battle Shout is missing." })
        end
    end

    if r.stone then
        local ench = ns.Auras.WeaponEnchants()
        if ench and not ench.mhHas then
            local hasStones = ns.Consumables.Count("stone") > 0
            table.insert(out, {
                key = "stone",
                level = hasStones and "warn" or "info",
                text = hasStones and "Main-hand has no sharpening stone / weightstone applied." or "No weapon stone on main-hand (and none in bags).",
            })
        end
    end

    if r.potions and ns.Consumables.Enabled() then
        if ns.Consumables.Count("health") == 0 then
            table.insert(out, { key = "hp_pot", level = "info", text = "No Healing Potions in your bags." })
        end
        if ns.Consumables.Count("rage") == 0 then
            table.insert(out, { key = "rage_pot", level = "info", text = "No Rage Potions in your bags." })
        end
    end

    if r.bandages and ns.Consumables.Enabled() and ns.Consumables.Count("bandage") == 0 then
        table.insert(out, { key = "bandage", level = "info", text = "No Bandages in your bags." })
    end

    if r.classQuests then
        local lvl = UnitLevel and UnitLevel("player") or 1
        if lvl >= 10 and lvl < 20 and not ns.Auras.Knows("Defensive Stance") then
            table.insert(out, { key = "def_stance", level = "warn", text = "Level 10+ and Defensive Stance not learned yet — do your class quest." })
        elseif lvl >= 30 and not ns.Auras.Knows("Berserker Stance") then
            table.insert(out, { key = "zerk_stance", level = "warn", text = "Level 30+ and Berserker Stance not learned yet — do your class quest." })
        end
    end

    return out
end
