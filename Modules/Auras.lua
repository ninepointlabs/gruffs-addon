-- Safe aura, cooldown, rage, stance, health and spell-usability readers.
-- Forever applies Midnight-era addon restrictions: no combat log for addons,
-- and values may be secret in combat. Every read is pcall-wrapped and secret
-- values return nil so the addon degrades honestly instead of erroring.
local _, ns = ...

local Auras = {}
ns.Auras = Auras

local function secret(v)
    return issecretvalue ~= nil and v ~= nil and issecretvalue(v)
end
Auras.IsSecret = secret

function Auras.SpellName(id)
    if not id then return nil end
    if C_Spell and C_Spell.GetSpellName then
        local ok, n = pcall(C_Spell.GetSpellName, id)
        if ok and n and not secret(n) then return n end
    end
    if GetSpellInfo then
        local ok, n = pcall(GetSpellInfo, id)
        if ok and n and not secret(n) then return n end
    end
    return nil
end

function Auras.Knows(spellName)
    if not spellName then return false end
    if C_SpellBook and C_SpellBook.IsSpellKnown then
        local ok, known = pcall(C_SpellBook.IsSpellKnown, spellName)
        if ok and not secret(known) and known then return true end
    end
    if IsSpellKnown then
        local ok, known = pcall(IsSpellKnown, spellName)
        if ok and not secret(known) and known then return true end
    end
    if GetSpellInfo then
        local ok, name = pcall(GetSpellInfo, spellName)
        if ok and name and not secret(name) then return true end
    end
    return false
end

-- Returns aura data table, false (absent), or nil (unknown/secret).
function Auras.Find(unit, name, filter)
    if not name or not UnitExists(unit) then return false end
    if C_UnitAuras and C_UnitAuras.GetAuraDataBySpellName then
        local ok, data = pcall(C_UnitAuras.GetAuraDataBySpellName, unit, name, filter)
        if not ok or secret(data) then return nil end
        return data or false
    end
    if AuraUtil and AuraUtil.FindAuraByName then
        local ok, n = pcall(AuraUtil.FindAuraByName, name, unit, filter)
        if not ok then return nil end
        return n and { name = n } or false
    end
    return nil
end

function Auras.PlayerHas(name)
    return Auras.Find("player", name, "HELPFUL")
end

function Auras.PlayerDebuffTypes()
    local found = {}
    if not (C_UnitAuras and C_UnitAuras.GetAuraDataByIndex) then return nil end
    for i = 1, 40 do
        local ok, data = pcall(C_UnitAuras.GetAuraDataByIndex, "player", i, "HARMFUL")
        if not ok then return nil end
        if secret(data) then return nil end
        if not data then break end
        if data.dispelName and not secret(data.dispelName) then
            found[data.dispelName] = true
        end
    end
    return found
end

function Auras.TargetHasMine(name)
    return Auras.Find("target", name, "HARMFUL|PLAYER")
end

function Auras.TargetHas(name)
    return Auras.Find("target", name, "HARMFUL")
end

function Auras.TimeLeft(data, now)
    if type(data) ~= "table" then return nil end
    local exp = data.expirationTime
    if exp == nil or secret(exp) or exp == 0 then return nil end
    return math.max(0, exp - (now or GetTime()))
end

-- Seconds of cooldown left (0 = ready), or nil if unknown/secret.
function Auras.CooldownLeft(nameOrId)
    if C_Spell and C_Spell.GetSpellCooldown then
        local ok, cd = pcall(C_Spell.GetSpellCooldown, nameOrId)
        if not ok or not cd or secret(cd.startTime) or secret(cd.duration) then return nil end
        if (cd.duration or 0) <= 1.5 then return 0 end
        return math.max(0, cd.startTime + cd.duration - GetTime())
    end
    if GetSpellCooldown then
        local ok, start, dur = pcall(GetSpellCooldown, nameOrId)
        if not ok or secret(start) or secret(dur) or not start or not dur then return nil end
        if dur <= 1.5 then return 0 end
        return math.max(0, start + dur - GetTime())
    end
    return nil
end

-- Current Warrior Rage (power type 1) and max Rage. Returns (cur, max) or (nil, nil).
function Auras.Rage()
    local ok, cur = pcall(UnitPower, "player", 1)
    local ok2, max = pcall(UnitPowerMax, "player", 1)
    if not ok or not ok2 or secret(cur) or secret(max) or type(cur) ~= "number" or type(max) ~= "number" or max == 0 then
        return nil, nil
    end
    return cur, max
end

-- Current stance index (1 = Battle, 2 = Defensive, 3 = Berserker, 0 = none), or nil if secret.
function Auras.Stance()
    if not GetShapeshiftForm then return nil end
    local ok, idx = pcall(GetShapeshiftForm)
    if not ok or secret(idx) or type(idx) ~= "number" then return nil end
    return idx
end

-- Spell usability: returns (usable, noPower) or (nil, nil) when unknown/secret.
function Auras.SpellUsable(nameOrId)
    if C_Spell and C_Spell.IsSpellUsable then
        local ok, usable, noPower = pcall(C_Spell.IsSpellUsable, nameOrId)
        if not ok or secret(usable) or secret(noPower) then return nil, nil end
        return usable and true or false, noPower and true or false
    end
    if IsUsableSpell then
        local ok, usable, noPower = pcall(IsUsableSpell, nameOrId)
        if not ok or secret(usable) or secret(noPower) then return nil, nil end
        return usable and true or false, noPower and true or false
    end
    return nil, nil
end

function Auras.HealthPct(unit)
    if not UnitExists(unit) then return nil end
    local ok, cur = pcall(UnitHealth, unit)
    local ok2, max = pcall(UnitHealthMax, unit)
    if not ok or not ok2 or secret(cur) or secret(max) or type(cur) ~= "number" or type(max) ~= "number" or max == 0 then
        return nil
    end
    return cur / max * 100
end

-- Tooltip text lines for an item link (used by Consumables scanner).
function Auras.TooltipLines(link)
    if not link then return nil end
    if C_TooltipInfo and C_TooltipInfo.GetHyperlink then
        local ok, info = pcall(C_TooltipInfo.GetHyperlink, link)
        if not ok or not info or not info.lines then return nil end
        local out = {}
        for _, line in ipairs(info.lines) do
            if line.leftText and not secret(line.leftText) then
                table.insert(out, line.leftText)
            end
        end
        return out
    end
    return nil
end

-- Weapon temp enchant status for main hand (16) and off hand (17).
-- Returns { mhHas, mhLeft, ohHas, ohLeft } or nil when secret/unavailable.
function Auras.WeaponEnchants()
    if not GetWeaponEnchantInfo then return nil end
    local ok, mhHas, mhExp, _, _, ohHas, ohExp = pcall(GetWeaponEnchantInfo)
    if not ok or secret(mhHas) or secret(ohHas) then return nil end
    return {
        mhHas = mhHas and true or false,
        mhLeft = (mhHas and type(mhExp) == "number" and not secret(mhExp)) and (mhExp / 1000) or nil,
        ohHas = ohHas and true or false,
        ohLeft = (ohHas and type(ohExp) == "number" and not secret(ohExp)) and (ohExp / 1000) or nil,
    }
end
