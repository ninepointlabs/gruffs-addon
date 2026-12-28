-- Spec definitions: names, roles, palette, icons for Warrior.
local _, ns = ...

ns.SPEC_ORDER = { "Arms", "Fury", "Protection" }

ns.Specs = {
    Arms = {
        key = "Arms", role = "Damage",
        icon = "Interface\\Icons\\Ability_Warrior_SavageBlow",
        accent = { 0.855, 0.565, 0.345 }, accent2 = { 0.945, 0.725, 0.455 },
        tree = "Arms", weights = "Arms",
        blurb = "Slow two-handers, Mortal Strike, Overpower on dodges, Sweeping Strikes and Execute. The recommended leveling spec.",
        statPriority = "Weapon DPS > Hit (to cap) > Strength > Crit > Attack Power > Agility > Stamina",
        consumableOrder = { "Strength", "ap", "crit", "Agility", "Stamina", "Spirit" },
    },
    Fury = {
        key = "Fury", role = "Damage",
        icon = "Interface\\Icons\\Ability_Warrior_InnerRage",
        accent = { 0.843, 0.329, 0.278 }, accent2 = { 0.957, 0.545, 0.369 },
        tree = "Fury", weights = "Fury",
        blurb = "Dual-wield speed and rage generation, Bloodthirst, Whirlwind, Death Wish and Heroic Strike / Cleave queueing.",
        statPriority = "Hit (to cap) > Crit > Strength > Attack Power > Agility > Stamina",
        consumableOrder = { "Strength", "ap", "crit", "Agility", "Stamina", "Spirit" },
    },
    Protection = {
        key = "Protection", role = "Tank",
        icon = "Interface\\Icons\\Ability_Warrior_DefensiveStance",
        accent = { 0.510, 0.651, 0.816 }, accent2 = { 0.706, 0.796, 0.898 },
        tree = "Protection", weights = "Protection",
        blurb = "Sword and board in Defensive Stance: Shield Block, Revenge, Sunder Armor, Taunt, Last Stand and Shield Wall for dungeons and raids.",
        statPriority = "Stamina > Defense / Armor > Hit > Block / Dodge / Parry > Strength > Agility",
        consumableOrder = { "Stamina", "Strength", "Agility", "ap", "crit", "Spirit" },
    },
}

ns.RECOMMENDED_LEVELING_SPEC = "Arms"
ns.RECOMMENDED_DUAL_SPEC = { A = "Arms", B = "Protection" }

-- Neutral Warrior tan (#C69B6D)
ns.NeutralAccent = { 0.776, 0.608, 0.427 }
ns.NEUTRAL_ICON = "Interface\\Icons\\Ability_Warrior_SavageBlow"

function ns.SpecAccent(spec)
    local s = ns.Specs[spec or (ns.DB and ns.DB.char and ns.DB.ActiveSpec())]
    return s and s.accent or ns.NeutralAccent
end

function ns.IsTank(spec)
    spec = spec or (ns.DB and ns.DB.char and ns.DB.ActiveSpec())
    return spec == "Protection"
end
