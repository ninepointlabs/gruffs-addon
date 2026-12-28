-- Warrior mechanics: stances, rage thresholds, reactive procs, shouts,
-- debuffs, tank/DPS cooldowns, leveling milestones and stance-dance macros.
--
-- WoW Forever note: there is no COMBAT_LOG_EVENT_UNFILTERED for addons.
-- Reactive abilities (Overpower, Revenge, Execute, Victory Rush) are detected
-- via spell usability (C_Spell.IsSpellUsable) and target health percentage
-- when the client allows reading it; otherwise the addon says "hidden".
local _, ns = ...

local W = {}
ns.Warrior = W

W.STANCES = {
    [0] = { name = "None", short = "--", color = { 0.65, 0.65, 0.72 } },
    [1] = { name = "Battle Stance", short = "BAT", color = { 0.855, 0.565, 0.345 } },
    [2] = { name = "Defensive Stance", short = "DEF", color = { 0.510, 0.651, 0.816 } },
    [3] = { name = "Berserker Stance", short = "ZER", color = { 0.843, 0.329, 0.278 } },
}

-- Rage cost markers for the HUD rage bar.
W.RAGE_TICKS = {
    { rage = 10, label = "Shout/Rend/Demo", color = { 0.8, 0.8, 0.8 } },
    { rage = 15, label = "OP/Exec/HS", color = { 1.0, 0.76, 0.30 } },
    { rage = 25, label = "WW/Slam", color = { 0.96, 0.55, 0.37 } },
    { rage = 30, label = "MS/BT", color = { 0.90, 0.28, 0.30 } },
}

-- Major Warrior cooldowns tracked in the Rotation > Cooldowns panel.
W.COOLDOWNS = {
    { name = "Bloodrage", role = "All", cd = "60s", note = "Instant rage burst; costs health." },
    { name = "Berserker Rage", role = "All", cd = "30s", note = "Breaks Fear/Sap/Incapacitate and boosts rage from hits." },
    { name = "Retaliation", role = "DPS", cd = "30m", note = "Battle Stance; shares cooldown with Shield Wall and Recklessness." },
    { name = "Recklessness", role = "DPS", cd = "30m", note = "Berserker Stance; guaranteed crits on next attacks, take +20% damage." },
    { name = "Shield Wall", role = "Tank", cd = "30m", note = "Defensive Stance with shield; 75% damage reduction." },
    { name = "Last Stand", role = "Tank", cd = "10m", note = "Protection talent; temporarily increases max HP by 30%." },
    { name = "Death Wish", role = "DPS", cd = "3m", note = "Fury talent; +20% physical damage and Fear immunity." },
    { name = "Sweeping Strikes", role = "DPS", cd = "30s", note = "Arms talent; next 5 melee attacks hit a second nearby target." },
    { name = "Challenging Shout", role = "Tank", cd = "10m", note = "AoE taunt; pair with Shield Wall if pulling big." },
    { name = "Taunt", role = "Tank", cd = "10s", note = "Defensive Stance; forces target to attack you." },
    { name = "Disarm", role = "Tank/PvP", cd = "60s", note = "Defensive Stance; massive mitigation against melee mobs/players." },
    { name = "Intimidating Shout", role = "All", cd = "3m", note = "AoE fear peel for emergencies." },
}

-- Classic/Forever Warrior leveling milestones.
W.MILESTONES = {
    { level = 10, title = "Defensive Stance Quest", note = "Unlocks Defensive Stance, Taunt and Sunder Armor (at trainer)." },
    { level = 12, title = "Overpower & Shield Bash", note = "Core reactive strike and interrupt." },
    { level = 20, title = "Cleave & Retaliation", note = "Two-target cleave and big solo/AoE pull cooldown." },
    { level = 24, title = "Execute", note = "Sub-20% finisher — huge DPS spike while leveling." },
    { level = 30, title = "Berserker Stance & Whirlwind Axe", note = "Stance quest unlocks Berserker Stance + Intercept. Do the Cyclonian quest for a huge 2H weapon jump." },
    { level = 36, title = "Whirlwind", note = "Core AoE and Berserker Stance filler." },
    { level = 40, title = "Mortal Strike / Bloodthirst + Mount + Plate", note = "Huge power spike: 31-pt capstone, Plate armor, riding, and Dual Spec." },
    { level = 50, title = "Diamond Flask / Class Quest", note = "Strong class quest trinket option for raiding/solo." },
    { level = 60, title = "Max Level Prep", note = "Hit cap, slow 2H/DW weapons, Shield/Defense set for tanking, Mighty Rage Potions." },
}

-- Popular copy-pasteable stance-dance macros for Warriors.
W.MACROS = {
    {
        title = "Overpower (auto Battle Stance)",
        code = "#showtooltip Overpower\n/cast [stance:1] Overpower; Battle Stance",
        note = "Press once to swap to Battle Stance if needed, again to Overpower.",
    },
    {
        title = "Interrupt (Pummel / Shield Bash)",
        code = "#showtooltip [stance:3] Pummel; Shield Bash\n/cast [stance:3] Pummel; Shield Bash",
        note = "Pummel in Berserker Stance, Shield Bash in Battle/Defensive.",
    },
    {
        title = "Intercept (auto Berserker Stance)",
        code = "#showtooltip Intercept\n/cast [stance:3] Intercept; Berserker Stance",
        note = "In-combat gap closer and stun.",
    },
    {
        title = "Charge / Intercept",
        code = "#showtooltip [combat] Intercept; Charge\n/cast [nocombat,stance:1] Charge; [nocombat] Battle Stance\n/cast [combat,stance:3] Intercept; [combat] Berserker Stance",
        note = "One button opener out of combat, Intercept in combat.",
    },
    {
        title = "Whirlwind (auto Berserker Stance)",
        code = "#showtooltip Whirlwind\n/cast [stance:3] Whirlwind; Berserker Stance",
        note = "Quickly swap to Berserker Stance for Whirlwind.",
    },
    {
        title = "Taunt (auto Defensive Stance)",
        code = "#showtooltip Taunt\n/cast [stance:2] Taunt; Defensive Stance",
        note = "Emergency pickup macro for DPS or off-tanks.",
    },
}

-- Current stance table { index, name, short, color } or unknown.
function W.StanceInfo()
    local idx = ns.Auras.Stance()
    if idx == nil then
        return { index = nil, name = "Hidden", short = "?", color = { 0.65, 0.65, 0.72 } }
    end
    local s = W.STANCES[idx] or W.STANCES[0]
    return { index = idx, name = s.name, short = s.short, color = s.color }
end

-- Warn when current rage exceeds Tactical Mastery retention (default 0 without talents;
-- typical safe threshold 25 when maxed in classic-era models).
function W.DanceWarning(rage, keepLimit)
    keepLimit = keepLimit or 25
    if rage == nil then return false end
    return rage > keepLimit
end

-- Check Battle Shout / Commanding Shout aura status.
-- Returns { battle = data|false|nil, commanding = data|false|nil, any = bool|nil }.
function W.ShoutStatus()
    local b = ns.Auras.PlayerHas("Battle Shout")
    local c = ns.Auras.PlayerHas("Commanding Shout")
    local any
    if b or c then any = true
    elseif b == false and c == false then any = false
    else any = nil end
    return { battle = b, commanding = c, any = any }
end

-- Check target Sunder Armor stacks / Demoralizing Shout / Thunder Clap when readable.
function W.TargetDebuffs()
    if not UnitExists("target") then return nil end
    local sunder = ns.Auras.TargetHas("Sunder Armor")
    local demo = ns.Auras.TargetHas("Demoralizing Shout")
    local tc = ns.Auras.TargetHas("Thunder Clap")
    local rend = ns.Auras.TargetHasMine("Rend")
    return {
        sunder = sunder,
        sunderApps = (type(sunder) == "table" and not ns.Auras.IsSecret(sunder.applications)) and sunder.applications or nil,
        demo = demo,
        tc = tc,
        rend = rend,
    }
end

-- Reactive proc detection: Overpower, Revenge, Execute, Victory Rush.
-- Uses IsSpellUsable and target HP% (never guesses when secret).
function W.Procs()
    local out = {}
    local targetExists = UnitExists("target")
    local hpPct = targetExists and ns.Auras.HealthPct("target") or nil

    local opUsable = ns.Auras.SpellUsable("Overpower")
    if opUsable == true then table.insert(out, { key = "overpower", label = "OVERPOWER!", spell = "Overpower", color = { 1.0, 0.76, 0.30 } }) end

    local revUsable = ns.Auras.SpellUsable("Revenge")
    if revUsable == true then table.insert(out, { key = "revenge", label = "REVENGE!", spell = "Revenge", color = { 0.51, 0.65, 0.82 } }) end

    local exUsable = ns.Auras.SpellUsable("Execute")
    if (hpPct ~= nil and hpPct <= 20) or exUsable == true then
        table.insert(out, { key = "execute", label = "EXECUTE!", spell = "Execute", color = { 0.90, 0.28, 0.30 } })
    end

    local vrUsable = ns.Auras.SpellUsable("Victory Rush")
    if vrUsable == true then table.insert(out, { key = "victory", label = "VICTORY RUSH!", spell = "Victory Rush", color = { 0.43, 0.91, 0.63 } }) end

    return out
end

-- Clean macro text builders for the Warrior Bar secure buttons (pure, tested).
function W.ShoutMacro()
    return "/cast Battle Shout"
end

-- Visual state for the single Battle Shout button:
--   "ready"   -> missing & enough rage (>= 10): green highlight
--   "lowrage" -> missing & < 10 rage: grey/desaturated
--   "active"  -> shout active: calm/muted
--   "hidden"  -> aura state hidden in combat
function W.ShoutButtonState(shoutData, rage, cost)
    cost = cost or 10
    if shoutData == nil then return "hidden" end
    if shoutData ~= false then return "active" end
    if rage ~= nil and rage >= cost then return "ready" end
    return "lowrage"
end

function W.StrikeMacro(spec, mod)
    mod = mod or "shift"
    if spec == "Protection" then
        return ("/cast [mod:%s] Execute; [stance:2] Revenge; Defensive Stance"):format(mod)
    elseif spec == "Fury" then
        return ("/cast [mod:%s] Execute; [stance:3] Whirlwind; Berserker Stance"):format(mod)
    end
    return ("/cast [mod:%s] Execute; [stance:1] Overpower; Battle Stance"):format(mod)
end

function W.InterruptMacro(spec, mod)
    mod = mod or "shift"
    if spec == "Protection" then
        return ("/cast [mod:%s] Taunt; [stance:3] Pummel; Shield Bash"):format(mod)
    end
    return ("/cast [mod:%s] Shield Block; [stance:3] Pummel; Shield Bash"):format(mod)
end
